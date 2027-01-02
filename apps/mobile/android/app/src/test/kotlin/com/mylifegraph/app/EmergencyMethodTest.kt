package com.mylifegraph.app

import org.junit.Assert.*
import org.junit.Test

class EmergencyMethodTest {
    @Test fun openingTheFocusDialogCannotSubstituteForHoldingAndConfirming() {
        for (app in listOf(null, "selected.app")) {
            val attempt = EmergencyAttempt(EmergencyMethod(), 3, "session", app)
            attempt.begin(0)
            assertFalse(attempt.armHold(50_000))
            assertThrows(IllegalStateException::class.java) { attempt.consume(50_000) }
            assertTrue(attempt.startHold(51_000))
            assertFalse(attempt.startHold(52_000))
            assertFalse(attempt.armHold(55_999))
            assertThrows(IllegalStateException::class.java) { attempt.consume(56_000) }
            assertTrue(attempt.armHold(56_000))
            assertTrue(attempt.armed)
            attempt.reset() // pause, cancellation or detachment
            assertThrows(IllegalStateException::class.java) { attempt.consume(56_001) }
            assertTrue(attempt.startHold(60_000))
            assertTrue(attempt.armHold(65_000))
            attempt.consume(65_100)
            assertFalse(attempt.armed)
            assertThrows(IllegalStateException::class.java) { attempt.consume(65_101) }
        }
    }

    @Test fun planReleaseCannotSuppressFocusOrBypassDisciplineAndPhoneLock() {
        val method = EmergencyMethod(10)
        val focus = EmergencyAttempt(method, 5, "session", null)
        val app = EmergencyAttempt(method, 5, "session", "selected.app")
        val independent = EmergencyAttempt(method, 5, null, "selected.app")
        for (mode in listOf("plans", "rules", "weekly", "always")) {
            assertTrue(focus.releasesFocus(mode, false))
            assertFalse(app.releasesFocus(mode, true))
            assertFalse(independent.releasesFocus(mode, true))
            assertThrows(IllegalStateException::class.java) { app.releasesFocus(mode, false) }
        }
        assertTrue(app.releasesFocus("focus", true))
        assertThrows(IllegalStateException::class.java) { independent.releasesFocus("focus", true) }
        for (discipline in listOf(false, true)) for (phone in listOf(false, true)) {
            assertEquals(!discipline && !phone, runCatching {
                BlockingEditPolicy.requireEmergencyAllowed(discipline, phone)
            }.isSuccess)
        }
    }

    @Test fun aCancelledDelayDoesNotCarryTimeIntoAnotherVisit() {
        val a = EmergencyAttempt(EmergencyMethod(10), 3, "session", null)
        assertFalse(a.startHold(100))
        a.begin(100)
        a.begin(200)
        assertEquals(1L, a.remaining(10_099))
        a.reset()
        a.begin(11_000)
        assertThrows(IllegalStateException::class.java) { a.consume(20_999) }
        a.consume(21_000)
        assertThrows(IllegalStateException::class.java) { a.consume(21_001) }
    }

    @Test fun defaultsAndInvalidWaits() {
        assertTrue(EmergencyMethod.from(null).hold)
        assertFalse(EmergencyMethod(10).hold)
        assertFalse(EmergencyMethod(5, power=true).hold)
        for (invalid in listOf(-1, 0, 4, 901)) assertTrue(runCatching { EmergencyMethod(invalid) }.isFailure)
        assertTrue(EmergencyMethod(0, nfc=true).nfc)
    }

    @Test fun visitAndProofAreShortLivedAndBoundToTheSameSession() {
        val method = EmergencyMethod(10, power=true, wifi=true, nfc=true)
        val a = EmergencyAttempt(method, 5, "old", "example")
        a.begin(100)
        assertEquals(1L, a.remaining(10099))
        assertTrue(runCatching { a.scan("tag",10099) }.isFailure)
        assertEquals(0L, a.remaining(10100))
        a.scan("tag",10100)
        assertTrue(a.matches(method, 5, "old"))
        assertFalse(a.matches(method, 6, "old"))
        assertFalse(a.matches(method, 5, "new"))
        assertFalse(a.matches(method.copy(nfc=false), 5, "old"))
        assertEquals("tag", a.proof(70100))
        assertNull(a.proof(70101))
        a.reset()
        assertNull(a.proof(10101))
        assertTrue(a.remaining(10101)>0)
        assertFalse(EmergencyAttempt(method,1,null,null).matches(method,1,null))
    }

    @Test fun everySelectedConditionAndTheWaitAreRequired() {
        for (mask in 0..15) {
            assertEquals(mask == 15, BlockingUnlockPolicy.ready(if (mask and 8 != 0) 0 else 1,
                true,mask and 1 != 0,true,mask and 2 != 0,true,mask and 4 != 0))
        }
        assertTrue(runCatching { BlockingEditPolicy.requireEmergencyAllowed(true) }.isFailure)
    }
}
