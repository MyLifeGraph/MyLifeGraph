package com.mylifegraph.app

import org.junit.Assert.*
import org.junit.Test

class BlockingMediaExitTest {
    private val exit = BlockingMediaExit()
    private val app = "com.instagram.android"
    private val homes = setOf("launcher")
    private val results = mutableListOf<String>()

    private fun begin(pkg: String = app, window: Int = 42): BlockingMediaExit.Request {
        exit.observe(pkg, window)
        return checkNotNull(exit.next(pkg, homes))
    }

    private fun deliver(request: BlockingMediaExit.Request, current: String? = app,
        allowedToExit: Boolean = true, top: Int? = 42, failPause: Boolean = false) {
        exit.runIfCurrent(request, current, { allowedToExit }, { top }, {
            if (failPause) throw SecurityException()
            results.add("pause $it")
        }, { results.add("home") })
    }

    @Test fun onlyConfirmedBlockedWindowCanLeaveTheForeground() {
        assertNull(exit.next(app, homes))
        exit.observe(app) // usage recovery has no verified window
        assertNull(exit.next(app, homes))
        exit.observe("launcher", 12)
        assertNull(exit.next("launcher", homes))
        exit.observe(app, 42)
        assertNull(exit.next(null, homes))
        assertNull(exit.next("other.app", homes))
        val denied = begin()
        repeat(100) { assertNull(exit.next(app, homes)) }
        deliver(denied)
        repeat(100) {
            deliver(denied)
            exit.observe(app, 42)
            assertNull(exit.next(app, homes))
        }
        assertEquals(listOf("pause $app", "home"), results)
    }

    @Test fun staleDrawAfterCallSwitchUnlockOrDismissalNeverNavigates() {
        for (next in listOf("phone", "settings", "com.android.systemui", "other.app", null)) {
            val old = begin()
            exit.observe(next, 44)
            deliver(old)
        }
        val old = begin()
        exit.cancel()
        val fresh = begin()
        deliver(old)
        deliver(fresh, allowedToExit = false)
        deliver(begin(), current = "phone")
        deliver(begin(), top = null)
        deliver(begin(), top = 43)
        assertTrue(results.isEmpty())
    }

    @Test fun replacementWindowAndRapidReentryInvalidatePendingWork() {
        val old = begin()
        val replacement = begin(window = 80)
        deliver(old)
        exit.observe("launcher", 12)
        val newEntry = begin(window = 80)
        deliver(replacement, top = 80)
        assertTrue(results.isEmpty())
        deliver(newEntry, top = 80)
        val secondApp = begin("video.app", 25)
        deliver(secondApp, "video.app", top = 25)
        assertEquals(listOf("pause $app", "home", "pause video.app", "home"), results)
    }

    @Test fun deniedMediaBroadcastDoesNotPreventExitOrRestartReturnDelay() {
        val delay = BlockReturnDelay()
        assertTrue(delay.begin(app, 5, 0))
        deliver(begin(), failPause = true)
        exit.observe("launcher", 12)
        assertTrue(delay.retain(sourceStillBlocked = true, foregroundBlocked = false, homeOrOwn = true))
        assertEquals(3200L, delay.remaining(1800))
        assertFalse(delay.requestReturn(4999, { true }, { true }, {}))
        assertTrue(delay.requestReturn(5000, { true }, { error("Repeated Home") }, {}))
        assertEquals(listOf("home"), results)
    }

    @Test fun reblockingAfterRuleExpiryInSameForegroundCanExitAgain() {
        deliver(begin())
        exit.cancel()
        deliver(begin())
        assertEquals(listOf("pause $app", "home", "pause $app", "home"), results)
    }
}
