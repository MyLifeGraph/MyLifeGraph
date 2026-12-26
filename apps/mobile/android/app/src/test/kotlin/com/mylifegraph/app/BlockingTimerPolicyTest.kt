package com.mylifegraph.app

import android.app.NotificationManager
import org.junit.Assert.*
import org.junit.Test

class BlockingTimerPolicyTest {
    @Test fun onlyOptOutHidesCountdownWhileDndIsActive() {
        for (filter in listOf(
            NotificationManager.INTERRUPTION_FILTER_PRIORITY,
            NotificationManager.INTERRUPTION_FILTER_ALARMS,
            NotificationManager.INTERRUPTION_FILTER_NONE,
            NotificationManager.INTERRUPTION_FILTER_UNKNOWN,
        )) {
            assertFalse(BlockingTimerPolicy.displayAllowed(false) { filter })
            assertTrue(BlockingTimerPolicy.displayAllowed(true) { filter })
        }
        assertTrue(BlockingTimerPolicy.displayAllowed(false) { NotificationManager.INTERRUPTION_FILTER_ALL })
        assertTrue(BlockingTimerPolicy.displayAllowed(true) { error("No filter query needed") })
    }

    @Test fun onlySilentEnabledChannelsWithAccessMayGetAnException() {
        fun change(access: Boolean = true, enabled: Boolean = true, silent: Boolean = true,
                   requested: Boolean = true, current: Boolean = false) =
            BlockingTimerPolicy.mayRequestException(access, enabled, silent, requested, current)
        assertTrue(change())
        assertFalse(change(access = false))
        assertFalse(change(enabled = false))
        assertFalse(change(silent = false))
        assertFalse(change(current = true))
        assertFalse(change(requested = false))
        assertTrue(change(silent = false, requested = false, current = true))
    }

    @Test fun hidingAndRestoringTheShadeTimerDoesNotResetDismissal() {
        val session = BlockingBudgetNotificationSession()
        assertTrue(session.select("games:app"))
        assertFalse(session.select("games:app", displayAllowed = false))
        assertTrue(session.select("games:app"))
        session.dismiss(session.dismissalToken()!!)
        assertFalse(session.select("games:app", displayAllowed = false))
        assertFalse(session.select("games:app"))
        assertFalse(session.select("games:different", displayAllowed = false))
        assertTrue(session.select("games:different"))
    }

    private fun visible(enabled: Boolean = true, pause: Long = 0, end: Long = 2000,
                        now: Long = 1000, master: Boolean = true,
                        accessibility: Boolean = true, targets: Boolean = true) =
        BlockingTimerPolicy.visible(enabled, pause, end, now, master, accessibility, targets)

    @Test fun onlyFutureTimerHasCountdown() {
        assertTrue(visible()); assertFalse(visible(end = 0))
        assertFalse(visible(end = 1000)); assertFalse(visible(end = 999))
    }
    @Test fun disabledProtectionNeverClaimsRunningTimer() {
        assertFalse(visible(enabled = false)); assertFalse(visible(master = false))
        assertFalse(visible(accessibility = false)); assertFalse(visible(targets = false))
    }
    @Test fun pauseSuppressesUntilItsExclusiveEnd() {
        assertFalse(visible(pause = 1001)); assertTrue(visible(pause = 1000))
    }
    @Test fun overlappingPlansExpireIndependently() {
        assertFalse(visible(end = 1000)); assertTrue(visible(end = 2000))
        assertFalse(visible(end = 2000, now = 2000))
    }
    @Test fun absoluteTimeControlsExpiryAfterClockMoves() {
        assertTrue(visible(now = 500)); assertFalse(visible(now = 3000))
    }
}
