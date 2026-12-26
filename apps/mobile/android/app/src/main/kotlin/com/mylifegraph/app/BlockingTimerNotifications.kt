package com.mylifegraph.app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import android.accessibilityservice.AccessibilityServiceInfo

/** Display-only rule: never starts, finishes or weakens a blocking plan. */
object BlockingTimerPolicy {
    // Opt-out also works if Android has locked a manually enabled exception.
    inline fun displayAllowed(showInDnd: Boolean, filter: () -> Int): Boolean =
        showInDnd || filter() == NotificationManager.INTERRUPTION_FILTER_ALL

    fun mayRequestException(
        hasPolicyAccess: Boolean, channelEnabled: Boolean, silent: Boolean,
        requested: Boolean, current: Boolean,
    ): Boolean = hasPolicyAccess && channelEnabled && current != requested && (!requested || silent)

    fun visible(enabled: Boolean, pausedUntil: Long, end: Long, now: Long,
                master: Boolean, accessibility: Boolean, targets: Boolean): Boolean =
        master && accessibility && targets && enabled && pausedUntil <= now && end > now
}

object BlockingBudgetTimerPolicy {
    fun remaining(enabled: Boolean, pausedUntil: Long, now: Long, budgetMinutes: Int,
                  usedMs: Long, matching: Boolean, available: Boolean): Long? {
        if (!enabled || pausedUntil > now || budgetMinutes <= 0 || !matching || !available) return null
        return (budgetMinutes * 60000L - usedMs.coerceAtLeast(0)).takeIf { it > 0 }
    }
}

/** A user dismissal belongs only to the current foreground app/plan visit. */
class BlockingBudgetNotificationSession {
    private val instance = java.util.UUID.randomUUID().toString()
    private var current: String? = null
    private var dismissed: String? = null
    private var visit = 0L
    fun dismissalToken(): String? = current?.let { "$instance:$visit:$it" }
    fun select(key: String?, displayAllowed: Boolean = true): Boolean {
        if (current != key) { current = key; dismissed = null; visit++ }
        return displayAllowed && key != null && dismissed != key
    }
    fun dismiss(token: String) { if (dismissalToken() == token) dismissed = current }
}

/** Android renders the ticking clock; only lifecycle changes issue a notification. */
object BlockingTimerNotifications {
    private const val CHANNEL = "mylifegraph-blocking-timers-v1"
    private const val PREFIX = "mylifegraph-blocking-timer:"
    private data class Timer(val id: String, val name: String, val end: Long)
    private var published = emptyList<Timer>()
    private var alarmAt = 0L
    private var lastWall = 0L
    private var lastElapsed = 0L
    private var lastInputs = ""
    private var nextDecisionAt = 0L
    // Never recreate a user-controlled channel. Remember unsuccessful requests
    // so the service's one-second reconciliation cannot keep writing settings.
    private var attemptedBypass: Boolean? = null
    private const val BUDGET_TAG = "mylifegraph-budget-foreground"
    private var budgetPublished: Timer? = null
    private val budgetSession = BlockingBudgetNotificationSession()
    const val DISMISS_BUDGET = "com.mylifegraph.app.DISMISS_BUDGET_TIMER"

    fun dismissBudget(key: String) { budgetSession.dismiss(key) }

    private fun notificationsAllowed(context: Context, manager: NotificationManager): Boolean =
        manager.areNotificationsEnabled() &&
            (Build.VERSION.SDK_INT < 33 || context.checkSelfPermission(
                android.Manifest.permission.POST_NOTIFICATIONS,
            ) == android.content.pm.PackageManager.PERMISSION_GRANTED) &&
            (Build.VERSION.SDK_INT < 26 ||
                manager.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE)

    private fun showDuringCurrentMode(manager: NotificationManager, config: LocalFocusConfiguration): Boolean =
        BlockingTimerPolicy.displayAllowed(config.showBlockingTimersInDnd) { manager.currentInterruptionFilter }

    @androidx.annotation.RequiresApi(26)
    private fun configureChannel(manager: NotificationManager, config: LocalFocusConfiguration) {
        val existing = manager.getNotificationChannel(CHANNEL)
        val requested = config.showBlockingTimersInDnd && config.enabled && config.blockSelectedApps
        val channel = existing ?: NotificationChannel(
            CHANNEL, "Blocking timers", NotificationManager.IMPORTANCE_LOW,
        ).apply {
            setSound(null, null)
            enableVibration(false)
            setShowBadge(false)
        }
        if (existing != null && (channel.canBypassDnd() == requested ||
                channel.importance == NotificationManager.IMPORTANCE_NONE)) {
            attemptedBypass = null
            return
        }
        val access = runCatching { manager.isNotificationPolicyAccessGranted }.getOrDefault(false)
        if (!access) attemptedBypass = null
        val update = BlockingTimerPolicy.mayRequestException(
            access, channel.importance != NotificationManager.IMPORTANCE_NONE,
            channel.sound == null && !channel.shouldVibrate(), requested, channel.canBypassDnd(),
        )
        if (existing != null && (!update || attemptedBypass == requested)) return
        if (update) channel.setBypassDnd(requested)
        // Android ignores changes to user-edited channels. Read actual status
        // separately; a successful create call does not prove a grant.
        try {
            manager.createNotificationChannel(channel)
            if (update) attemptedBypass = requested
        } catch (_: SecurityException) {
            // Access could have been revoked between checking and registering.
            if (existing == null) {
                channel.setBypassDnd(false)
                manager.createNotificationChannel(channel)
            }
        }
    }

    fun channelStatus(context: Context, focusSilencing: Boolean): String = runCatching {
        val manager = context.getSystemService(NotificationManager::class.java)
        when {
            !manager.areNotificationsEnabled() -> "app_off"
            Build.VERSION.SDK_INT < 26 -> "system"
            !notificationsAllowed(context, manager) -> "channel_off"
            Build.VERSION.SDK_INT >= 35 && focusSilencing -> "focus_restricted"
            manager.getNotificationChannel(CHANNEL)?.canBypassDnd() != true -> "needs_exception"
            manager.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_NONE ||
                manager.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_ALARMS -> "system"
            else -> "allowed"
        }
    }.getOrDefault("unknown")

    fun openSettings(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            val showChannel = manager.areNotificationsEnabled() && manager.getNotificationChannel(CHANNEL) != null
            val action = if (showChannel) Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS
                else Settings.ACTION_APP_NOTIFICATION_SETTINGS
            val settings = Intent(action).putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            if (showChannel) settings.putExtra(Settings.EXTRA_CHANNEL_ID, CHANNEL)
            if (runCatching { context.startActivity(settings) }.isSuccess) return
        }
        context.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            android.net.Uri.fromParts("package", context.packageName, null)))
    }

    /** This is presentation only; persisted usage/rules remain the authority. */
    fun syncForeground(context: Context, plans: BlockingPlans, app: String?, host: String?, unobscured: Boolean) {
        runCatching {
            val manager = context.getSystemService(NotificationManager::class.java)
            val config = FocusProtectionStore(context).readConfiguration()
            val available = unobscured && config.enabled && config.blockSelectedApps && plans.usageGranted() &&
                notificationsAllowed(context, manager) &&
                context.getSystemService(android.os.PowerManager::class.java).isInteractive &&
                !context.getSystemService(android.app.KeyguardManager::class.java).isKeyguardLocked
            val now = System.currentTimeMillis()
            val values = plans.plans()
            var selected: Timer? = null
            if (app != null && app !in FocusProtectionManager(context).essentialPackages()) {
                for (i in 0 until values.length()) {
                    val p = values.getJSONObject(i)
                    val match = app in BlockingPlans.strings(p.getJSONArray("apps")) ||
                        (plans.websiteConsent() && host != null && BlockingPlans.strings(p.getJSONArray("sites")).any { BlockingDomains.matches(host, it) })
                    val remaining = BlockingBudgetTimerPolicy.remaining(p.optBoolean("enabled", true),
                        p.optLong("pausedUntil"), now, p.optInt("budgetMinutes"),
                        if (available && match) plans.used(p) else 0, match, available) ?: continue
                    val timer = Timer(p.getString("id"), p.getString("name"), now + remaining)
                    if (selected == null || timer.end < selected.end) selected = timer
                }
            }
            if (selected == null) {
                budgetSession.select(null)
                manager.cancel(BUDGET_TAG, 1); budgetPublished = null
                return@runCatching
            }
            val timer = selected
            val key = "${timer.id}:$app"
            // Hiding for DND is not an app exit or a new foreground visit.
            val display = showDuringCurrentMode(manager, config)
            if (!budgetSession.select(key, display)) {
                if (!display && budgetPublished != null) {
                    manager.cancel(BUDGET_TAG, 1)
                    budgetPublished = null
                }
                return@runCatching
            }
            val dismissToken = budgetSession.dismissalToken()!!
            val old = budgetPublished
            if (old?.id == "${timer.id}:$app" && old.name == timer.name && kotlin.math.abs(old.end - timer.end) < 5500 &&
                manager.activeNotifications.any { it.tag == BUDGET_TAG }) return@runCatching
            val label = runCatching { context.packageManager.getApplicationLabel(context.packageManager.getApplicationInfo(app!!, 0)).toString() }.getOrDefault(app ?: "App")
            val pending = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val dismiss = PendingIntent.getBroadcast(context, 9106,
                Intent(context, BlockingTimerReceiver::class.java).setAction(DISMISS_BUDGET)
                    // Bind dismissal to this visit, including later visits to the same app.
                    .setData(android.net.Uri.Builder().scheme("mylifegraph-budget").authority("dismiss").appendPath(dismissToken).build())
                    .putExtra("budgetKey", dismissToken), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
            builder.setSmallIcon(R.drawable.app_notification_mark).setContentTitle(label)
                .setContentText("Plan · ${timer.name}").setSubText("Remaining")
                .setWhen(timer.end).setUsesChronometer(true).setChronometerCountDown(true)
                .setContentIntent(pending).setDeleteIntent(dismiss).setOngoing(false)
                .setAutoCancel(false).setOnlyAlertOnce(true).setSound(null)
                .setCategory(Notification.CATEGORY_PROGRESS).setVisibility(Notification.VISIBILITY_PRIVATE)
                .setPublicVersion((if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context))
                    .setSmallIcon(R.drawable.app_notification_mark).setContentTitle("MyLifeGraph").setContentText("Daily limit active").build())
            if (Build.VERSION.SDK_INT >= 26) builder.setTimeoutAfter(timer.end - now)
            manager.notify(BUDGET_TAG, 1, builder.build())
            budgetPublished = timer.copy(id = "${timer.id}:$app")
        }
    }

    // This optional UI must never turn a durable plan save into a failed save.
    fun sync(context: Context) { runCatching { reconcile(context.applicationContext) } }

    @Synchronized private fun reconcile(context: Context) {
        val now = System.currentTimeMillis()
        val elapsed = SystemClock.elapsedRealtime()
        val clockChanged = lastWall != 0L && kotlin.math.abs((now - lastWall) - (elapsed - lastElapsed)) > 2000
        lastWall = now; lastElapsed = elapsed
        val manager = context.getSystemService(NotificationManager::class.java)
        val plans = BlockingPlans(context)
        val config = FocusProtectionStore(context).readConfiguration()
        if (Build.VERSION.SDK_INT >= 26) runCatching { configureChannel(manager, config) }
        val allowed = notificationsAllowed(context, manager) && showDuringCurrentMode(manager, config)
        val accessibility = context.getSystemService(AccessibilityManager::class.java)
            .getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
            .any { it.resolveInfo.serviceInfo.packageName == context.packageName &&
                it.resolveInfo.serviceInfo.name == FocusBlockAccessibilityService::class.java.name }
        val values = plans.plans()
        val inputs = "${config.enabled}|${config.blockSelectedApps}|$accessibility|$allowed|${plans.websiteConsent()}|$values"
        if (!clockChanged && inputs == lastInputs && (nextDecisionAt == 0L || now < nextDecisionAt)) return
        if (!allowed) {
            manager.cancel(BUDGET_TAG, 1)
            budgetPublished = null
        }
        val essential = FocusProtectionManager(context).essentialPackages()
        val timers = mutableListOf<Timer>()
        var nextBoundary = Long.MAX_VALUE
        for (i in 0 until values.length()) {
            val p = values.getJSONObject(i)
            val end = p.optLong("untilEpochMs")
            val pause = p.optLong("pausedUntil")
            val targets = BlockingRulePolicy.hasEffectiveTargets(
                BlockingPlans.strings(p.getJSONArray("apps")).count { it !in essential },
                p.getJSONArray("sites").length(), plans.websiteConsent())
            if (BlockingTimerPolicy.visible(p.optBoolean("enabled", true), pause, end, now,
                    config.enabled && config.blockSelectedApps, accessibility, targets)) {
                timers += Timer(p.getString("id"), p.getString("name"), end)
            }
            if (end > now && p.optBoolean("enabled", true) && config.enabled && config.blockSelectedApps && accessibility && targets) {
                nextBoundary = minOf(nextBoundary, end)
                if (pause in (now + 1) until end) nextBoundary = minOf(nextBoundary, pause)
            }
        }
        nextDecisionAt = if (nextBoundary == Long.MAX_VALUE) 0 else nextBoundary
        schedule(context, if (allowed) nextDecisionAt else 0, clockChanged)
        val wanted = if (allowed) timers else emptyList()
        val active = manager.activeNotifications.filter { it.tag?.startsWith(PREFIX) == true }
        val wantedTags = wanted.map { PREFIX + it.id }.toSet()
        active.filter { it.tag !in wantedTags }.forEach { manager.cancel(it.tag, it.id) }
        for (timer in wanted) {
            if (!clockChanged && timer in published && active.any { it.tag == PREFIX + timer.id }) continue
            val intent = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val pending = PendingIntent.getActivity(context, 0, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
            builder.setSmallIcon(R.drawable.app_notification_mark)
                .setLargeIcon(BitmapFactory.decodeResource(context.resources, R.drawable.app_launcher_art))
                .setContentTitle(timer.name).setContentText("App blocking · remaining")
                .setWhen(timer.end).setUsesChronometer(true).setChronometerCountDown(true)
                .setContentIntent(pending).setOngoing(true).setOnlyAlertOnce(true)
                .setCategory(Notification.CATEGORY_PROGRESS).setVisibility(Notification.VISIBILITY_PRIVATE)
                .setPriority(Notification.PRIORITY_LOW).setSound(null).setVibrate(longArrayOf(0))
                .setPublicVersion((if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context))
                    .setSmallIcon(R.drawable.app_notification_mark).setContentTitle("MyLifeGraph")
                    .setContentText("Blocking timer active").build())
            if (Build.VERSION.SDK_INT >= 26) builder.setTimeoutAfter((timer.end - now).coerceAtLeast(1))
            manager.notify(PREFIX + timer.id, 1, builder.build())
        }
        published = wanted.toList()
        lastInputs = inputs
    }

    private fun schedule(context: Context, at: Long, force: Boolean) {
        if (at == alarmAt && !force) return
        val alarm = context.getSystemService(AlarmManager::class.java)
        val pending = PendingIntent.getBroadcast(context, 9105,
            Intent(context, BlockingTimerReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        alarm.cancel(pending)
        if (at > 0) alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
        alarmAt = at
    }

    @Synchronized fun disconnected(context: Context) {
        runCatching {
            val manager = context.getSystemService(NotificationManager::class.java)
            manager.activeNotifications.filter { it.tag?.startsWith(PREFIX) == true }
                .forEach { manager.cancel(it.tag, it.id) }
            manager.cancel(BUDGET_TAG, 1)
        }
        published = emptyList()
        budgetPublished = null
        budgetSession.select(null)
        lastInputs = ""
    }
}

class BlockingTimerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == BlockingTimerNotifications.DISMISS_BUDGET) {
            intent.getStringExtra("budgetKey")?.let(BlockingTimerNotifications::dismissBudget)
        } else BlockingTimerNotifications.sync(context)
    }
}
