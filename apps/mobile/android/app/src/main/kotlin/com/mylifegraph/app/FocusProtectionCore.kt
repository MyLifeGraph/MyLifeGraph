package com.mylifegraph.app

import java.util.Calendar
import java.util.TimeZone

/** Device-local wall-clock policy; Monday=1. Overnight windows belong to their start day. */
data class AppBlockingSchedule(
    val mode: String = "focus",
    val weekdays: Set<Int> = setOf(1, 2, 3, 4, 5),
    val startMinute: Int = 540,
    val endMinute: Int = 1020,
) {
    init {
        require(mode in setOf("focus", "weekly", "always"))
        require(weekdays.isNotEmpty() && weekdays.all { it in 1..7 })
        require(startMinute in 0..1439 && endMinute in 0..1439 && startMinute != endMinute)
    }

    fun active(now: Long, focusActive: Boolean, zone: TimeZone = TimeZone.getDefault()): Boolean {
        if (mode == "focus") return focusActive
        if (mode == "always") return true
        val clock = Calendar.getInstance(zone).apply { timeInMillis = now }
        val day = (clock.get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1
        val minute = clock.get(Calendar.HOUR_OF_DAY) * 60 + clock.get(Calendar.MINUTE)
        return if (startMinute < endMinute) {
            day in weekdays && minute >= startMinute && minute < endMinute
        } else {
            (day in weekdays && minute >= startMinute) ||
                ((if (day == 1) 7 else day - 1) in weekdays && minute < endMinute)
        }
    }
}

data class AppBlockingRule(
    val focus: Boolean,
    val weekly: Boolean,
    val always: Boolean,
    val schedule: AppBlockingSchedule,
    val untilEpochMs: Long = 0,
) {
    init { require(untilEpochMs >= 0) }
    fun active(now: Long, focusActive: Boolean, zone: TimeZone = TimeZone.getDefault()): Boolean =
        always || (focus && focusActive) || now < untilEpochMs ||
            (weekly && schedule.copy(mode = "weekly").active(now, false, zone))

    fun toMap(): Map<String, Any> = mapOf("focus" to focus, "weekly" to weekly,
        "always" to always, "weekdays" to schedule.weekdays.sorted(),
        "startMinute" to schedule.startMinute, "endMinute" to schedule.endMinute,
        "untilEpochMs" to untilEpochMs)

    companion object {
        fun fromMap(map: Map<*, *>): AppBlockingRule {
            require(map["focus"] is Boolean && map["weekly"] is Boolean && map["always"] is Boolean)
            val days = map["weekdays"] as? List<*> ?: throw IllegalArgumentException("Missing days")
            require(days.all { it is Int })
            val until = map["untilEpochMs"]
            require(until is Int || until is Long)
            return AppBlockingRule(map["focus"] as Boolean, map["weekly"] as Boolean, map["always"] as Boolean,
                AppBlockingSchedule("weekly", days.map { it as Int }.toSet(),
                    map["startMinute"] as Int, map["endMinute"] as Int), (until as Number).toLong())
        }
    }
}

data class LocalFocusLease(
    val sessionId: String,
    val startedAtEpochMs: Long,
    val endsAtEpochMs: Long,
    val state: String = STATE_ACTIVE,
    val openEnded: Boolean = false,
) {
    fun isActive(nowEpochMs: Long): Boolean =
        state == STATE_ACTIVE && (openEnded || endsAtEpochMs > nowEpochMs)

    companion object {
        const val STATE_ACTIVE = "active"
        const val STATE_EXPIRED = "expired"
        const val STATE_EMERGENCY_RELEASED = "emergency_released"
    }
}

enum class BlockingWindowKind { APPLICATION, TRANSIENT, UNKNOWN }

/** Window IDs/types only, bounded and process-local; never stores app content. */
class BlockingTransientWindows {
    private val ids = linkedSetOf<Int>()
    fun observe(id: Int, kind: BlockingWindowKind): Boolean {
        if (id < 0) return false
        when (kind) {
            BlockingWindowKind.APPLICATION -> ids.remove(id)
            BlockingWindowKind.TRANSIENT -> {
                ids.add(id)
                if (ids.size > 32) ids.remove(ids.first())
            }
            BlockingWindowKind.UNKNOWN -> Unit
        }
        return id in ids
    }
}

object FocusProtectionDecision {
    /** Recovered transitions need enforcement even in the legacy Focus-only mode. */
    fun refreshAfterForegroundCheck(blockingMode: String, foregroundRecovered: Boolean): Boolean =
        foregroundRecovered || blockingMode != "focus"

    /** Overlay/keyboard windows do not mean the underlying activity was left.
     * System UI still follows the existing safety/shade path. Unknown window
     * metadata never suppresses a genuine app transition. */
    fun ignoreOverlayWindow(eventPackage: String?, overlayWindow: Boolean): Boolean =
        overlayWindow && eventPackage != "com.android.systemui"

    // Capture helpers can report application windows before Android publishes
    // their window type. Only preserve an existing app-blocking attempt.
    fun keepBlockDuringCapture(blockVisible: Boolean, pkg: String?, windowClass: CharSequence?): Boolean =
        blockVisible && (pkg == "com.samsung.android.app.smartcapture" ||
            (pkg == "com.android.systemui" &&
                windowClass?.contains("screenshot", ignoreCase = true) == true))

    /** Recover only newer resumed-activity evidence; transient/own windows stay safe. */
    fun recoverForeground(current: String?, observedAt: Long, candidate: String?,
                          candidateAt: Long, ownPackage: String): String? =
        if (candidateAt > observedAt && candidateAt > 0 &&
            !ignoreForegroundEvent(candidate, ownPackage) && candidate != "com.android.systemui")
            candidate else current

    fun budgetForeground(eventPackage: String?, current: String?, ownPackage: String): String? =
        // Notifications/overlays also emit our package. Actual app entry is
        // authoritative through MainActivity.onResume, not a window event.
        if (eventPackage == "com.android.systemui" || eventPackage == ownPackage ||
            eventPackage.isNullOrBlank()) current else eventPackage

    fun budgetHost(eventPackage: String?, observedHost: String?, current: String?, ownPackage: String): String? =
        if (eventPackage == "com.android.systemui" || eventPackage == ownPackage ||
            eventPackage.isNullOrBlank()) current else observedHost

    fun ignoreForegroundEvent(
        eventPackage: String?,
        ownPackage: String,
    ): Boolean = eventPackage.isNullOrBlank() ||
        eventPackage == ownPackage

    fun reconcileActivation(
        currentLease: LocalFocusLease?,
        suppressedSessionId: String?,
        candidate: LocalFocusLease,
        nowEpochMs: Long,
    ): LocalFocusLease? {
        if (!candidate.isActive(nowEpochMs)) {
            return currentLease?.takeIf { it.isActive(nowEpochMs) }
        }
        if (currentLease?.isActive(nowEpochMs) == true) {
            if (currentLease.sessionId == candidate.sessionId) {
                return currentLease
            }
            if (currentLease.startedAtEpochMs >= candidate.startedAtEpochMs) {
                return currentLease
            }
        }
        if (suppressedSessionId == candidate.sessionId) {
            return candidate.copy(state = LocalFocusLease.STATE_EMERGENCY_RELEASED)
        }
        return candidate
    }

    fun shouldRequestZen(
        protectionEnabled: Boolean,
        silenceNotifications: Boolean,
        lease: LocalFocusLease?,
        nowEpochMs: Long,
    ): Boolean = protectionEnabled &&
        silenceNotifications &&
        lease?.isActive(nowEpochMs) == true

    fun shouldBlockPackage(
        protectionEnabled: Boolean,
        blockingEnabled: Boolean,
        accessibilityEnabled: Boolean,
        selectedPackages: Set<String>,
        essentialPackages: Set<String>,
        foregroundPackage: String?,
        lease: LocalFocusLease?,
        nowEpochMs: Long,
        schedule: AppBlockingSchedule = AppBlockingSchedule(),
    ): Boolean {
        val packageName = foregroundPackage?.trim().orEmpty()
        return protectionEnabled &&
            blockingEnabled &&
            accessibilityEnabled &&
            packageName.isNotEmpty() &&
            schedule.active(nowEpochMs, lease?.isActive(nowEpochMs) == true) &&
            packageName in selectedPackages &&
            packageName !in essentialPackages
    }

    fun selectablePackages(
        launchablePackages: Set<String>,
        essentialPackages: Set<String>,
    ): Set<String> = launchablePackages - essentialPackages
}

object FocusZenRuleDecision {
    fun canPublish(
        ruleExists: Boolean,
        ruleEnabled: Boolean,
        exactDefinition: Boolean,
    ): Boolean = ruleExists && ruleEnabled && exactDefinition
}

class EmergencyReleaseGate(
    private val holdDurationMs: Long,
) {
    private var startedAtElapsedMs: Long? = null
    var isArmed: Boolean = false
        private set

    fun start(nowElapsedMs: Long): Boolean {
        if (startedAtElapsedMs != null || isArmed) return false
        startedAtElapsedMs = nowElapsedMs
        return true
    }

    fun cancel() {
        if (!isArmed) startedAtElapsedMs = null
    }

    fun tryArm(nowElapsedMs: Long): Boolean {
        val startedAt = startedAtElapsedMs ?: return false
        if (nowElapsedMs - startedAt < holdDurationMs) return false
        isArmed = true
        return true
    }

    fun confirm(): Boolean {
        if (!isArmed) return false
        isArmed = false
        startedAtElapsedMs = null
        return true
    }
}

data class FocusZenPolicySpec(
    val allowAlarms: Boolean = true,
    val allowFavoriteCalls: Boolean = true,
    val allowRepeatCallers: Boolean = true,
    val allowMedia: Boolean = true,
    val allowMessages: Boolean = false,
    val allowConversations: Boolean = false,
    val allowEvents: Boolean = false,
    val allowReminders: Boolean = false,
    val showPeeking: Boolean = false,
    val showBadges: Boolean = false,
    val showStatusBarIcons: Boolean = false,
    val showLockscreen: Boolean = false,
    val showAmbientDisplay: Boolean = false,
    val showNotificationList: Boolean = false,
)
