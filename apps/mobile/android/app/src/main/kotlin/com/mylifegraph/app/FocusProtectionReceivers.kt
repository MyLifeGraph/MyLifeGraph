package com.mylifegraph.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class FocusLeaseExpiryReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        FocusProtectionManager(context.applicationContext).expireIfNeeded()
    }
}

class FocusProtectionBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_BOOT_COMPLETED &&
            intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        // A package replacement can lose process callbacks and alarms. Reuse
        // the stored deadlines and grants, never seed defaults or ask for access.
        val app = context.applicationContext
        runCatching { PhoneLockExpiryReceiver.reconcile(app) }
        runCatching { FocusTimerNotifications.sync(app) }
        runCatching { FocusProtectionManager(app).rescheduleAfterBoot() }
        runCatching { DisciplineUnlockScheduler.reconcile(app) }
        BlockingTimerNotifications.sync(app)
    }
}
