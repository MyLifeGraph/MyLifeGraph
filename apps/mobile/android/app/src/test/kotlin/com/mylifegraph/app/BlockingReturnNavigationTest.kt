package com.mylifegraph.app

import org.junit.Assert.*
import org.junit.Test

class BlockingReturnNavigationTest {
    @Test fun directReturnRequiresElapsedDelayAndNeverVisitsHomeOnSuccess() {
        val delay = BlockReturnDelay()
        val steps = mutableListOf<String>()
        delay.begin("denied.app", 3, 0)
        assertFalse(delay.requestReturn(2999, { steps.add("app") }, { steps.add("home") }, { steps.add("return") }))
        assertTrue(steps.isEmpty())
        assertFalse(delay.requestReturn(3000, { steps.add("failed-app"); false },
            { steps.add("failed-home"); false }, { steps.add("return") }))
        assertEquals("denied.app", delay.target)
        assertTrue(delay.requestReturn(3000, {
            assertEquals("denied.app", delay.target); steps.add("app")
        }, { steps.add("home") }, { assertNull(delay.target); steps.add("return") }))
        assertEquals(listOf("failed-app", "failed-home", "app", "return"), steps)
        assertFalse(delay.requestReturn(3001, { fail("No repeated navigation"); true }, { true }, {}))
    }

    @Test fun homeRemainsAvailableIfDirectLaunchFails() {
        val delay = BlockReturnDelay()
        delay.begin("denied.app", 0, 0)
        assertTrue(delay.requestReturn(0, { false }, { true }, {}))
        assertNull(delay.target)
    }

    @Test fun reenteringDeniedAppStartsFreshEntryWithoutChangingBlockingRules() {
        val delay = BlockReturnDelay()
        repeat(1000) { visit ->
            val now = visit * 10L
            assertTrue(delay.begin("denied.app", 0, now))
            assertTrue(delay.requestReturn(now, { true }, { fail("Unexpected Home"); false }, {}))
            assertNull(delay.target)
        }
    }
    @Test fun queuedOriginEventsCannotResurrectARequestedReturn() {
        val navigation = BlockingReturnNavigation()
        repeat(1000) {
            navigation.begin("denied.app")
            repeat(20) { assertEquals(BlockingReturnNavigation.Destination.WAIT,
                navigation.destination("denied.app", "own.app", setOf("home.app"))) }
            assertEquals(BlockingReturnNavigation.Destination.WAIT,
                navigation.destination("com.android.systemui", "own.app", setOf("home.app")))
            assertEquals(BlockingReturnNavigation.Destination.HOME,
                navigation.destination("home.app", "own.app", setOf("home.app")))
            assertEquals(BlockingReturnNavigation.Destination.OWN,
                navigation.destination("own.app", "own.app", setOf("home.app")))
            assertEquals(BlockingReturnNavigation.Destination.OTHER,
                navigation.destination("safe.app", "own.app", setOf("home.app")))
            assertEquals(BlockingReturnNavigation.Destination.OTHER,
                navigation.destination("denied.app", "own.app", setOf("home.app"), false))
            navigation.clear(); assertNull(navigation.source)
        }
    }
}
