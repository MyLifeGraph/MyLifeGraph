package com.mylifegraph.app

import java.net.IDN
import java.net.URI

/** Address paths are transient. Only an explicitly chosen rule may store a path. */
object BlockingDomains {
    private val label = Regex("[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?")
    private val escaped = Regex("%([0-9a-fA-F]{2})")
    private val scheme = Regex("^[a-zA-Z][a-zA-Z0-9+.-]*://")
    fun host(value: String): String? = address(value)?.substringBefore('/')

    fun address(value: String): String? = runCatching {
        val input = value.trim().substringBefore('#').substringBefore('?')
        val uri = URI(if (scheme.containsMatchIn(input)) input else "https://$input")
        require(uri.scheme.lowercase() in setOf("https", "http") && uri.userInfo == null)
        val authority = uri.rawAuthority ?: error("Missing host")
        require(!authority.contains('@') && !authority.contains('%') && !authority.contains('['))
        if (authority.contains(':')) require(authority.substringAfter(':').toIntOrNull() in 1..65535)
        val name = uri.host ?: authority.substringBefore(':')
        val host = IDN.toASCII(name, IDN.USE_STD3_ASCII_RULES).lowercase().trimEnd('.')
        require(host.length in 3..253 && host.contains('.') && host.split('.').all(label::matches))
        val raw = uri.rawPath.orEmpty()
        if (raw.isEmpty() || raw == "/") return@runCatching host
        val path = escaped.replace(if (raw.any { it.code > 127 }) URI(uri.toASCIIString()).rawPath else raw) {
            val ch = it.groupValues[1].toInt(16).toChar()
            if (ch in 'a'..'z' || ch in 'A'..'Z' || ch in '0'..'9' || ch in "-._~") ch.toString()
            else it.value.uppercase()
        }
        // Keep encoded slashes distinct and resolve dot segments.
        val parts = mutableListOf<String>()
        for (part in path.drop(1).split('/')) when (part) {
            "." -> Unit
            ".." -> if (parts.isNotEmpty()) parts.removeAt(parts.lastIndex)
            else -> parts.add(part)
        }
        host + ("/" + parts.joinToString("/")).trimEnd('/')
    }.getOrNull()

    fun validRule(rule: String): Boolean {
        val path = rule.substringAfter('/', "")
        return path.length < 1024 && !rule.contains("//") &&
            !rule.contains("%00") && !rule.contains("%0D") && !rule.contains("%0A") &&
            address(rule) == rule
    }

    fun matches(address: String, rule: String): Boolean {
        val host = address.substringBefore('/')
        val domain = rule.substringBefore('/')
        if (host != domain && !host.endsWith(".$domain")) return false
        if (domain.length == rule.length) return true
        val path = rule.substring(domain.length)
        val end = host.length + path.length
        return address.startsWith(path, host.length) && (address.length == end || address.getOrNull(end) == '/')
    }

    // Discard any unconfigured suffix (e.g. a video id) before observation,
    // metering, or a redirect can retain the current target.
    fun selectedTarget(address: String, rules: Sequence<String>): String? {
        var path: String? = null
        for (rule in rules) {
            if (!matches(address, rule)) continue
            val prefix = rule.substringAfter('/', "")
            if (path == null || prefix.length > path.length) path = prefix
        }
        val host = address.substringBefore('/')
        return when (path) {
            null -> null
            "" -> host
            else -> "$host/$path"
        }
    }
}

/** Close the preceding interval before changing target, including same-browser tab changes. */
class WebsiteMeter {
    private var since = 0L

    fun advance(previous: String?, now: Long, record: (String, Long) -> Unit) {
        val elapsed = now - since
        since = now
        if (previous != null && elapsed in 1..5000) record(previous, elapsed)
    }
}

/** A time slice is recorded once per browser, even with overlapping rules.
 * Legacy host-only buckets never count as evidence for a specific path. */
object WebsiteBudget {
    private fun pathId(rule: String): String {
        val bytes = java.security.MessageDigest.getInstance("SHA-256")
            .digest(rule.substringAfter('/').toByteArray(Charsets.UTF_8))
        return java.math.BigInteger(1, bytes).toString(16)
    }

    fun bucket(address: String, rules: Sequence<String>): String? {
        val host = address.substringBefore('/')
        var matched = false
        val paths = sortedSetOf<String>()
        for (rule in rules) {
            if (!BlockingDomains.matches(address, rule)) continue
            matched = true
            if ('/' in rule) paths.add(pathId(rule))
        }
        if (!matched) return null
        return if (paths.isEmpty()) host else host + ":" + paths.joinToString(",")
    }

    fun includes(bucket: String, rule: String): Boolean {
        if (!BlockingDomains.matches(bucket.substringBefore(':'), rule.substringBefore('/'))) return false
        return '/' !in rule || (':' in bucket && pathId(rule) in bucket.substringAfter(':').split(','))
    }
}

/** Only called for the known browser address-bar nodes, never page content. */
object BlockingBrowserAddress {
    private fun address(packageName: String, value: String): String {
        // Chrome's unfocused URL bar can expose the accessibility security
        // annotation as part of its text. Do not loosen saved-domain parsing or
        // guess hosts from arbitrary whitespace, search terms or page content.
        val text = value.trim()
        if (packageName != "com.android.chrome") return text
        return text.removeSuffix(". Connection is not secure")
    }

    fun host(packageName: String, value: String): String? =
        BlockingDomains.host(address(packageName, value))

    fun target(packageName: String, value: String): String? =
        BlockingDomains.address(address(packageName, value))

    fun isNeutral(packageName: String, value: String): Boolean =
        address(packageName, value) == "about:blank"
}

/** Shared rule logic is pure so native tests exercise the same enforcement decision. */
object BlockingRulePolicy {
    fun hasEffectiveTargets(apps: Int, sites: Int, websiteConsent: Boolean): Boolean =
        apps > 0 || (sites > 0 && websiteConsent)

    fun active(enabled: Boolean, pausedUntil: Long, now: Long, always: Boolean,
        until: Long, focusSelected: Boolean, focusActive: Boolean, windowActive: Boolean,
        budgetMinutes: Int, usageAvailable: Boolean, usedMs: Long): Boolean =
        enabled && pausedUntil <= now && (always || until > now ||
            (focusSelected && focusActive) || windowActive ||
            (budgetMinutes > 0 && usageAvailable && usedMs >= budgetMinutes * 60000L))
}

/** Revocation stops observation, but must not trap users with retained plan definitions. */
object BlockingConsentPolicy {
    fun siteUsageAllowed(websiteConsent: Boolean, usageGranted: Boolean): Boolean =
        websiteConsent && usageGranted

    fun sitesAllowed(sites: Set<String>, previousSites: Set<String>, consent: Boolean): Boolean =
        consent || previousSites.containsAll(sites)

    fun budgetAllowed(budget: Int, previousBudget: Int, apps: Set<String>, previousApps: Set<String>,
        sites: Set<String>, previousSites: Set<String>, usageGranted: Boolean): Boolean =
        budget == 0 || usageGranted || (previousBudget > 0 && budget <= previousBudget &&
            previousApps.containsAll(apps) && previousSites.containsAll(sites))
}

/** V1 selections were not subject to V2 editor bounds. Retain them without
 * truncating labels/identities or silently discarding protected packages. */
object BlockingMigrationPolicy {
    fun countAllowed(ids: List<String>, previousIds: Set<String>): Boolean =
        ids.size <= 100 || (ids.size <= previousIds.size && previousIds.containsAll(ids))

    fun idAllowed(id: String, previousId: String?): Boolean =
        id.isNotEmpty() && (id.length <= 100 || id == previousId)

    fun nameAllowed(name: String, previousName: String?): Boolean =
        name.trim().isNotEmpty() && (name.trim().length <= 60 || name == previousName)

    fun appAllowed(app: String, previousApps: Set<String>): Boolean =
        app.isNotEmpty() && (app.length <= 200 || app in previousApps)
}

object BlockingEditPolicy {
    fun stayOnScreen(configured: Boolean?, strictEnabled: Boolean): Boolean =
        configured ?: strictEnabled

    fun requireStayPolicyEditable(strictEnabled: Boolean) {
        check(!strictEnabled) { "Turn off Discipline to change this setting." }
    }

    // A temporary editing window is not permission to release protection.
    fun requireEmergencyAllowed(strictEnabled: Boolean, phoneLocked: Boolean = false) {
        check(!strictEnabled) { "Turn off Discipline mode first." }
        check(!phoneLocked) { "Phone lock is active." }
    }

    fun requireEditable(locked: Boolean, focusActive: Boolean) {
        check(!locked) { "Unlock Discipline mode first." }
        check(!focusActive) { "Finish the active Focus session first." }
    }
}

/** Main-thread reply slot. A launch failure clears before it propagates, and
 * completion consumes before replying so cancellation/retry cannot reply twice. */
class BlockingPendingRequest<T : Any> {
    var pending: T? = null
        private set

    fun launch(response: T, operation: () -> Unit) {
        check(pending == null) { "A request is already running." }
        pending = response
        try { operation() }
        catch (error: Exception) { if (pending === response) take(); throw error }
    }

    fun take(): T? = pending.also { pending = null }
}

/** Latest resumed package owns the interval; overlapping classes within it count once. */
class BlockingUsageReducer(private val start: Long, private val end: Long) {
    private var foreground: Pair<String, String>? = null
    private val resumedActivities = linkedSetOf<String>()
    private var since = start
    private val totals = mutableMapOf<String, Long>()
    var foregroundChangedAt: Long = 0
        private set
    val foregroundPackage: String? get() = foreground?.first
    private fun finish(at: Long) {
        val pkg = foreground?.first ?: return
        val amount = (at.coerceAtMost(end) - since.coerceAtLeast(start)).coerceAtLeast(0)
        totals[pkg] = (totals[pkg] ?: 0) + amount
    }
    fun resume(pkg: String, activity: String, at: Long) {
        foregroundChangedAt = at
        if (foreground?.first != pkg) {
            finish(at); resumedActivities.clear(); since = at
        }
        resumedActivities.add(activity)
        foreground = pkg to activity
    }
    fun pause(pkg: String, activity: String, at: Long) {
        if (foreground?.first != pkg || !resumedActivities.remove(activity)) return
        if (resumedActivities.isEmpty()) {
            finish(at); foreground = null; foregroundChangedAt = at
        } else if (foreground?.second == activity) {
            foreground = pkg to resumedActivities.last()
        }
    }
    fun screenOff(at: Long) { finish(at); foreground = null; resumedActivities.clear(); foregroundChangedAt = at }
    fun result(): Map<String, Long> {
        finish(end); foreground = null; resumedActivities.clear()
        return totals.filterValues { it > 0 }.toMap()
    }
}

/** Persist boot identity with monotonic timestamps. A reboot never completes a wait. */
object BlockingUnlockPolicy {
    const val TEMPORARY = "temporary"
    const val OFF = "off"

    fun mode(value: String?): String = (value ?: TEMPORARY).also {
        require(it == TEMPORARY || it == OFF) { "Choose a valid unlock action." }
    }

    fun requireSameIntent(requested: String, pending: String?) {
        check(pending == null || requested == pending) { "Cancel the current unlock request first." }
    }

    fun completionAllowed(mode: String, focusActive: Boolean): Boolean =
        mode != OFF || !focusActive

    fun started(started: Long, startBoot: Int, boot: Int, now: Long): Boolean =
        boot >= 0 && startBoot == boot && started >= 0 && now >= started

    fun remaining(waitSeconds: Int, started: Long, startBoot: Int, boot: Int, now: Long): Long =
        when {
            waitSeconds == 0 -> 0
            !started(started, startBoot, boot, now) -> waitSeconds * 1000L
            else -> (waitSeconds * 1000L - (now - started)).coerceAtLeast(0)
        }

    fun ready(remaining: Long, needsPower: Boolean, powered: Boolean,
        needsWifi: Boolean, wifiMatches: Boolean, needsNfc: Boolean, nfcMatches: Boolean): Boolean =
        remaining == 0L && (!needsPower || powered) && (!needsWifi || wifiMatches) &&
            (!needsNfc || nfcMatches)
}

/** Presentation order can change while rules remain locked, but cannot alter any ID. */
object BlockingOrderPolicy {
    fun <T> reorder(current: List<T>, ids: List<String>, identity: (T) -> String): List<T> {
        val byId = current.associateBy(identity)
        require(byId.size == current.size && ids.size == current.size &&
            ids.toSet().size == ids.size && ids.toSet() == byId.keys) { "Plans changed. Reload and try again." }
        return ids.map { byId.getValue(it) }
    }
}
