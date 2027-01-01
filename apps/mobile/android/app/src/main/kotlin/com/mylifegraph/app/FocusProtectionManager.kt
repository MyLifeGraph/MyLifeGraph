package com.mylifegraph.app

import android.accessibilityservice.AccessibilityServiceInfo
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.AlarmClock
import android.provider.Settings
import android.telecom.TelecomManager
import android.view.accessibility.AccessibilityManager

class FocusProtectionManager(private val context: Context) {
    private val store = FocusProtectionStore(context)
    private val blockingPlans by lazy { BlockingPlans(context) }
    private val zenController = FocusZenController(context, store)
    private val packageManager = context.packageManager
    private val handler = Handler(Looper.getMainLooper())
    private val handlerExpiry = Runnable { expireIfNeeded() }

    fun readStatus(): Map<String, Any?> {
        expireIfNeeded()
        val configuration = store.readConfiguration()
        val lease = store.readLease()
        val accessibilityEnabled = isAccessibilityEnabled()
        val policyGranted = zenController.isPolicyAccessGranted()
        val warnings = linkedSetOf<String>()
        val activeMechanisms = linkedSetOf<String>()
        val activeLease = lease?.isActive(System.currentTimeMillis()) == true
        val essential = if (configuration.blockSelectedApps) essentialPackages() else emptySet()
        val selectedPackages = if (blockingPlans.migrated()) {
            val values = blockingPlans.plans()
            (0 until values.length()).flatMap { BlockingPlans.strings(values.getJSONObject(it).getJSONArray("apps")) }.toSet()
        } else configuration.selectedPackages
        val hasWebsiteTargets = blockingPlans.hasWebsiteTargets()
        val hasSelectableConfiguredApp = selectedPackages.any { packageName ->
            packageName !in essential &&
                runCatching { packageManager.getLaunchIntentForPackage(packageName) != null }
                    .getOrDefault(false)
        }

        if (configuration.enabled && configuration.blockSelectedApps) {
            if (!accessibilityEnabled) warnings += "accessibility_disabled"
            if (!hasSelectableConfiguredApp && !hasWebsiteTargets) warnings += "no_apps_selected"
            if ((appBlockingActive() || blockingPlans.activeWebsitePlan()) &&
                accessibilityEnabled && (hasSelectableConfiguredApp || hasWebsiteTargets)
            ) {
                activeMechanisms += "app_blocking"
            }
        }
        if (configuration.enabled && configuration.silenceNotifications) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                warnings += "dnd_unsupported"
            } else if (!policyGranted) {
                warnings += "notification_policy_missing"
            } else if (activeLease) {
                val ruleUsable = zenController.isRuleConfiguredAndUsable()
                if (!ruleUsable) {
                    // A user-edited policy may be stricter than the disclosed
                    // alarm/caller boundary. Stop our condition; never repair it.
                    zenController.deactivate()
                    warnings += "zen_rule_missing_or_overridden"
                } else if (zenController.isRuleEffectivelyActive()) {
                    activeMechanisms += "silence_notifications"
                } else {
                    warnings += "zen_rule_missing_or_overridden"
                }
            } else if (store.zenRuleId() != null &&
                !zenController.isRuleConfiguredAndUsable()
            ) {
                warnings += "zen_rule_missing_or_overridden"
            }
        }
        if (store.hasNativeFailure()) warnings += "native_failure"

        return mapOf(
            "platformSupported" to true,
            "nativeEmergency" to true,
            "emergencyAllowed" to (!blockingPlans.strict().optBoolean("enabled") && !PhoneLockStore(context).active()),
            "accessibilityEnabled" to accessibilityEnabled,
            "notificationPolicyGranted" to policyGranted,
            "blockingTimerChannel" to BlockingTimerNotifications.channelStatus(
                context, "silence_notifications" in activeMechanisms,
            ),
            "configuration" to configuration.toChannelMap(),
            "lease" to lease?.toChannelMap(),
            "activeMechanisms" to activeMechanisms.toList(),
            "warnings" to warnings.toList(),
        )
    }

    fun listLaunchableApps(): List<Map<String, String>> {
        requireConsent(FocusProtectionStore.CONSENT_APP_CATALOG)
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val essential = essentialPackages()
        return packageManager.queryIntentActivities(intent, PackageManager.MATCH_ALL)
            .asSequence()
            .filter { it.activityInfo.enabled && it.activityInfo.exported }
            .map {
                val packageName = it.activityInfo.packageName
                val label = it.loadLabel(packageManager).toString().trim()
                packageName to label
            }
            .filter { (packageName, label) ->
                packageName.isNotBlank() && label.isNotBlank() && packageName !in essential
            }
            .distinctBy { it.first }
            .sortedWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it.second })
            .map { (packageName, label) ->
                mapOf("packageName" to packageName, "label" to label)
            }
            .toList()
    }

    fun saveConfiguration(arguments: Map<*, *>): Map<String, Any?> {
        if (PhoneLockStore(context).active()) {
            check(arguments["enabled"] == true && arguments["blockSelectedApps"] == true) {
                "Phone lock is active. Protection must stay enabled until it ends."
            }
        }
        check(!BlockingPlans(context).locked()) { "Unlock Discipline mode first." }
        val existingLease = store.readLease()
        check(existingLease?.isActive(System.currentTimeMillis()) != true) {
            "Focus protection configuration is locked during an active lease."
        }
        val selectedPackages = (arguments["selectedPackages"] as? List<*>)
            ?.map {
                (it as? String)?.trim()
                    ?.takeIf(String::isNotEmpty)
                    ?: throw IllegalArgumentException("Invalid selected package.")
            }
            ?.toSet()
            ?: throw IllegalArgumentException("Missing selected packages.")
        val rawConsents = arguments["consentVersions"] as? Map<*, *>
            ?: throw IllegalArgumentException("Missing consent versions.")
        val consentVersions = rawConsents.entries.associate { (rawKey, rawValue) ->
            val key = rawKey as? String
                ?: throw IllegalArgumentException("Invalid consent kind.")
            val value = (rawValue as? Number)?.toInt()
                ?: throw IllegalArgumentException("Invalid consent version.")
            require(value > 0) { "Invalid consent version." }
            key to value
        }
        val previousConfiguration = store.readConfiguration()
        val configuration = LocalFocusConfiguration(
            enabled = arguments["enabled"] as? Boolean
                ?: throw IllegalArgumentException("Missing enabled setting."),
            blockSelectedApps = arguments["blockSelectedApps"] as? Boolean
                ?: throw IllegalArgumentException("Missing app-blocking setting."),
            silenceNotifications = arguments["silenceNotifications"] as? Boolean
                ?: throw IllegalArgumentException("Missing notification setting."),
            showBlockingTimersInDnd = if (arguments.containsKey("showBlockingTimersInDnd")) {
                arguments["showBlockingTimersInDnd"] as? Boolean
                    ?: throw IllegalArgumentException("Invalid timer display setting.")
            } else previousConfiguration.showBlockingTimersInDnd,
            selectedPackages = selectedPackages - essentialPackages(),
            consentVersions = consentVersions,
            blockingSchedule = AppBlockingSchedule(
                mode = arguments["blockingMode"]?.let {
                    require(it is String) { "Invalid app-blocking mode." }
                    it
                } ?: "focus",
                weekdays = (arguments["weekdays"] as? List<*>)?.map {
                    require(it is Int) { "Invalid weekday." }
                    it
                }?.toSet() ?: setOf(1, 2, 3, 4, 5),
                startMinute = arguments["startMinute"]?.let {
                    require(it is Int) { "Invalid start minute." }
                    it
                } ?: 540,
                endMinute = arguments["endMinute"]?.let {
                    require(it is Int) { "Invalid end minute." }
                    it
                } ?: 1020,
            ),
            appRules = (arguments["appRules"] as? Map<*, *> ?: emptyMap<Any, Any>()).entries.associate { (key, value) ->
                require(key is String && key.isNotBlank() && value is Map<*, *>)
                key to AppBlockingRule.fromMap(value)
            }.filterKeys { it in selectedPackages && it !in essentialPackages() },
        )
        check(store.saveConfiguration(configuration)) {
            "Could not persist Focus protection configuration."
        }
        store.setNativeFailure(false)
        if (!previousConfiguration.silenceNotifications &&
            configuration.silenceNotifications
        ) {
            zenController.prepareForExplicitRuleEnable()
        }
        if (!configuration.enabled || !configuration.silenceNotifications) {
            zenController.deactivate()
        }
        FocusBlockAccessibilityService.refreshOverlayIfRunning(context)
        return readStatus()
    }

    fun openAccessibilitySettings() {
        requireConsent(FocusProtectionStore.CONSENT_ACCESSIBILITY)
        context.startActivity(
            Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    fun openNotificationPolicySettings() {
        requireConsent(FocusProtectionStore.CONSENT_NOTIFICATION_POLICY)
        context.startActivity(
            Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    fun activateLease(arguments: Map<*, *>, openEnded: Boolean = false): Map<String, Any?> {
        val sessionId = (arguments["sessionId"] as? String)?.trim().orEmpty()
        val startedAt = (arguments["startedAtEpochMs"] as? Number)?.toLong()
            ?: throw IllegalArgumentException("Missing lease start.")
        val endsAt = if (openEnded) 0L else (arguments["endsAtEpochMs"] as? Number)?.toLong()
            ?: throw IllegalArgumentException("Missing lease end.")
        require(!openEnded || arguments["endsAtEpochMs"] == null) { "Open-end Focus has no deadline." }
        require(sessionId.isNotEmpty() && startedAt > 0L && (openEnded || endsAt > startedAt)) {
            "Invalid Focus protection lease."
        }
        expireIfNeeded()
        val configuration = store.readConfiguration()
        if (!configuration.enabled) return readStatus()
        val now = System.currentTimeMillis()
        store.setNativeFailure(false)
        val current = store.readLease()
        val candidate = LocalFocusLease(sessionId, startedAt, endsAt, openEnded = openEnded)
        val reconciled = FocusProtectionDecision.reconcileActivation(
            currentLease = current,
            suppressedSessionId = store.suppressedSessionId(),
            candidate = candidate,
            nowEpochMs = now,
        ) ?: return readStatus()
        if (reconciled.sessionId != sessionId) return readStatus()
        if (reconciled.state == LocalFocusLease.STATE_EMERGENCY_RELEASED) {
            if (current?.sessionId != sessionId && current?.isActive(now) == true) {
                if (!markLeaseInactive(current)) return readStatus()
            }
            if (!store.saveEmergencyRelease(reconciled)) {
                store.setNativeFailure(true)
                return readStatus()
            }
            zenController.deactivate()
            cancelExpiryAlarm()
            FocusBlockAccessibilityService.refreshOverlayIfRunning(context)
            return readStatus()
        }
        if (reconciled != candidate) {
            store.setNativeFailure(true)
            return readStatus()
        }
        val exactReplay = current == candidate
        if (!exactReplay && current?.isActive(now) == true && !markLeaseInactive(current)) {
            return readStatus()
        }
        if (!exactReplay && !store.saveLease(candidate)) {
            store.setNativeFailure(true)
            return readStatus()
        }
        if (store.suppressedSessionId() != null &&
            store.suppressedSessionId() != sessionId
        ) {
            if (!store.clearSuppressedSession()) store.setNativeFailure(true)
        }
        scheduleExpiryAlarm(candidate)
        if (configuration.silenceNotifications && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            zenController.activate(
                allowRuleCreation = store.zenRuleId() == null,
                freshTrigger = !exactReplay || !store.isZenConditionActive(),
            )
        } else if (zenController.needsCleanup()) {
            zenController.deactivate()
        }
        FocusBlockAccessibilityService.refreshOverlayIfRunning(context)
        return readStatus()
    }

    fun deactivateLease(sessionId: String): Map<String, Any?> {
        val normalized = sessionId.trim()
        require(normalized.isNotEmpty()) { "Missing session id." }
        val lease = store.readLease()
        if (lease?.sessionId == normalized) {
            if (lease.state == LocalFocusLease.STATE_ACTIVE &&
                !store.saveLease(lease.copy(state = LocalFocusLease.STATE_EXPIRED))
            ) {
                store.setNativeFailure(true)
                return readStatus()
            }
            zenController.deactivate()
            cancelExpiryAlarm()
            if (!store.clearLeaseAndSuppression(normalized)) {
                store.setNativeFailure(true)
            }
            FocusBlockAccessibilityService.refreshOverlayIfRunning(context)
        }
        return readStatus()
    }

    private fun emergencyRelease(sessionId: String) {
        val lease = activeLease()
        check(lease != null && lease.sessionId == sessionId) { "Focus changed." }
        if (!store.saveEmergencyRelease(lease)) {
            store.setNativeFailure(true)
            error("Could not release protection.")
        }
        zenController.deactivate()
        cancelExpiryAlarm()
        FocusBlockAccessibilityService.refreshOverlayIfRunning(context)
    }

    fun expireIfNeeded() {
        val now = System.currentTimeMillis()
        val configuration = store.readConfiguration()
        var lease = store.readLease()
        var leaseBecameInactive = false
        if (lease?.state == LocalFocusLease.STATE_ACTIVE && !lease.openEnded && lease.endsAtEpochMs <= now) {
            val expired = lease.copy(state = LocalFocusLease.STATE_EXPIRED)
            if (store.saveLease(expired)) {
                lease = expired
                leaseBecameInactive = true
            } else {
                store.setNativeFailure(true)
            }
        }
        val shouldRequestZen = FocusProtectionDecision.shouldRequestZen(
            protectionEnabled = configuration.enabled,
            silenceNotifications = configuration.silenceNotifications,
            lease = lease,
            nowEpochMs = now,
        )
        if (store.isZenCleanupPending() ||
            !shouldRequestZen && zenController.needsCleanup()
        ) {
            zenController.deactivate()
        }
        if (lease?.state == LocalFocusLease.STATE_EXPIRED) {
            cancelExpiryAlarm()
            if (!store.clearLease()) store.setNativeFailure(true)
        } else if (lease?.state == LocalFocusLease.STATE_EMERGENCY_RELEASED) {
            cancelExpiryAlarm()
        }
        if (leaseBecameInactive) {
            FocusBlockAccessibilityService.refreshOverlayIfRunning(context)
        }
    }

    fun activeLease(): LocalFocusLease? {
        expireIfNeeded()
        return store.readLease()?.takeIf { it.isActive(System.currentTimeMillis()) }
    }

    fun shouldBlock(packageName: String?): Boolean {
        val plans = blockingPlans
        expireIfNeeded()
        if (plans.migrated()) return packageName !in essentialPackages() && plans.blocked(packageName) != null
        val configuration = store.readConfiguration()
        val lease = activeLease()
        val now = System.currentTimeMillis()
        val rule = configuration.appRules[packageName]
        if (rule != null && !rule.active(now, lease?.isActive(now) == true)) return false
        return FocusProtectionDecision.shouldBlockPackage(
            protectionEnabled = configuration.enabled,
            blockingEnabled = configuration.blockSelectedApps,
            accessibilityEnabled = true,
            selectedPackages = configuration.selectedPackages,
            essentialPackages = essentialPackages(),
            foregroundPackage = packageName,
            lease = lease,
            nowEpochMs = now,
            schedule = if (rule != null) AppBlockingSchedule(mode = "always") else configuration.blockingSchedule,
        )
    }

    fun blockingMode(): String = if (BlockingPlans(context).migrated()) "plans" else
        store.readConfiguration().let { if (it.appRules.isEmpty()) it.blockingSchedule.mode else "rules" }

    fun appBlockingActive(packageName: String? = null): Boolean {
        val plans = blockingPlans
        if (plans.migrated()) {
            val all = plans.plans()
            return (0 until all.length()).any { index ->
                BlockingPlans.strings(all.getJSONObject(index).getJSONArray("apps"))
                    .any { (packageName == null || it == packageName) && shouldBlock(it) }
            }
        }
        val configuration = store.readConfiguration()
        val now = System.currentTimeMillis()
        return configuration.enabled && configuration.blockSelectedApps &&
            configuration.selectedPackages.filter { packageName == null || it == packageName }.any { selectedPackage ->
                configuration.appRules[selectedPackage]?.active(now, store.readLease()?.isActive(now) == true)
                    ?: configuration.blockingSchedule.active(now, store.readLease()?.isActive(now) == true)
            }
    }

    fun confirmEmergency(attempt: EmergencyAttempt) {
        BlockingEditPolicy.requireEmergencyAllowed(
            blockingPlans.strict().optBoolean("enabled"), PhoneLockStore(context).active())
        val now = android.os.SystemClock.elapsedRealtime()
        check(attempt.matches(blockingPlans.emergency(), blockingPlans.revision(), activeLease()?.sessionId)) {
            "Protection changed. Try again."
        }
        check(blockingPlans.releaseReady(attempt.method, attempt.remaining(now), attempt.proof(now))) {
            "Check the selected conditions."
        }
        val releaseFocus = attempt.releasesFocus(blockingMode(), attempt.app?.let(::shouldBlock) == true)
        attempt.consume(now)
        if (releaseFocus) {
            emergencyRelease(checkNotNull(attempt.session))
        } else {
            if (!store.disableAppBlocking()) {
                store.setNativeFailure(true)
                error("Could not release protection.")
            }
            FocusBlockAccessibilityService.refreshOverlayIfRunning(context)
        }
    }

    fun blockingSummary(): String = when (blockingMode()) {
        "always" -> "Always blocked"
        "weekly" -> "Scheduled app block"
        "rules" -> "App blocking active"
        "plans" -> "App blocking active"
        else -> "Focus time remaining"
    }

    fun rescheduleAfterBoot() {
        expireIfNeeded()
        val lease = activeLease() ?: return
        scheduleExpiryAlarm(lease)
        val configuration = store.readConfiguration()
        if (configuration.enabled &&
            configuration.silenceNotifications &&
            store.isZenActivationPending()
        ) {
            zenController.activate(
                allowRuleCreation = false,
                freshTrigger = false,
            )
        }
    }

    private fun markLeaseInactive(lease: LocalFocusLease): Boolean {
        if (!store.saveLease(lease.copy(state = LocalFocusLease.STATE_EXPIRED))) {
            store.setNativeFailure(true)
            return false
        }
        zenController.deactivate()
        cancelExpiryAlarm()
        return true
    }

    private fun isAccessibilityEnabled(): Boolean {
        val accessibilityManager =
            context.getSystemService(AccessibilityManager::class.java)
        return accessibilityManager
            .getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
            .any { info ->
                val serviceInfo = info.resolveInfo.serviceInfo
                serviceInfo.packageName == context.packageName &&
                    serviceInfo.name == FocusBlockAccessibilityService::class.java.name
            }
    }

    fun essentialPackages(): Set<String> {
        val packages = linkedSetOf(
            context.packageName,
            "android",
            "com.android.settings",
            "com.android.systemui",
            "com.android.permissioncontroller",
            "com.google.android.permissioncontroller",
            "com.android.packageinstaller",
            "com.google.android.packageinstaller",
        )
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        packageManager.queryIntentActivities(homeIntent, PackageManager.MATCH_ALL)
            .mapTo(packages) { it.activityInfo.packageName }
        listOf(
            Settings.ACTION_SETTINGS,
            Settings.ACTION_ACCESSIBILITY_SETTINGS,
            Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS,
        ).forEach { action ->
            packageManager.resolveActivity(
                Intent(action),
                PackageManager.MATCH_DEFAULT_ONLY,
            )?.activityInfo?.packageName?.let(packages::add)
        }
        runCatching {
            context.getSystemService(TelecomManager::class.java).defaultDialerPackage
        }.getOrNull()?.let(packages::add)
        packageManager.resolveActivity(
            Intent(AlarmClock.ACTION_SHOW_ALARMS),
            PackageManager.MATCH_DEFAULT_ONLY,
        )?.activityInfo?.packageName?.let(packages::add)
        packageManager.resolveActivity(
            Intent(AlarmClock.ACTION_SET_ALARM),
            PackageManager.MATCH_DEFAULT_ONLY,
        )?.activityInfo?.packageName?.let(packages::add)
        packageManager.resolveActivity(
            Intent(Intent.ACTION_INSTALL_PACKAGE).setDataAndType(
                Uri.parse("content://com.mylifegraph.app/package.apk"),
                "application/vnd.android.package-archive",
            ),
            PackageManager.MATCH_DEFAULT_ONLY,
        )?.activityInfo?.packageName?.let(packages::add)
        return packages.filter(String::isNotBlank).toSet()
    }

    private fun scheduleExpiryAlarm(lease: LocalFocusLease) {
        if (lease.openEnded) { cancelExpiryAlarm(); return }
        handler.removeCallbacks(handlerExpiry)
        handler.postDelayed(
            handlerExpiry,
            (lease.endsAtEpochMs - System.currentTimeMillis()).coerceAtLeast(0L),
        )
        val alarmManager = context.getSystemService(AlarmManager::class.java)
        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            lease.endsAtEpochMs,
            expiryPendingIntent(),
        )
    }

    private fun cancelExpiryAlarm() {
        handler.removeCallbacks(handlerExpiry)
        context.getSystemService(AlarmManager::class.java).cancel(expiryPendingIntent())
    }

    private fun expiryPendingIntent(): PendingIntent = PendingIntent.getBroadcast(
        context,
        4107,
        Intent(context, FocusLeaseExpiryReceiver::class.java).setAction(ACTION_EXPIRE),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun requireConsent(kind: String) {
        check(
            (store.readConfiguration().consentVersions[kind] ?: 0) >=
                FocusProtectionStore.CONSENT_VERSION,
        ) { "Required in-app disclosure was not accepted." }
    }

    private fun LocalFocusConfiguration.toChannelMap(): Map<String, Any> = mapOf(
        "enabled" to enabled,
        "blockSelectedApps" to blockSelectedApps,
        "silenceNotifications" to silenceNotifications,
        "showBlockingTimersInDnd" to showBlockingTimersInDnd,
        "selectedPackages" to selectedPackages.sorted(),
        "consentVersions" to consentVersions,
        "blockingMode" to blockingSchedule.mode,
        "weekdays" to blockingSchedule.weekdays.sorted(),
        "startMinute" to blockingSchedule.startMinute,
        "endMinute" to blockingSchedule.endMinute,
        "appRules" to appRules.mapValues { it.value.toMap() },
    )

    private fun LocalFocusLease.toChannelMap(): Map<String, Any?> = mapOf(
        "sessionId" to sessionId,
        "startedAtEpochMs" to startedAtEpochMs,
        "endsAtEpochMs" to (if (openEnded) null else endsAtEpochMs),
        "openEnded" to openEnded,
        "state" to state,
    )

    companion object {
        private const val ACTION_EXPIRE = "com.mylifegraph.app.EXPIRE_FOCUS_PROTECTION"
    }
}
