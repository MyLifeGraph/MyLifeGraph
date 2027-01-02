package com.mylifegraph.app

import org.junit.Assert.*
import org.junit.Test

class BlockingSitePathTest {
    private val rule = "youtube.com/shorts"

    @Test fun rapidTabSwitchesChargeOnlyObservedIntervalsAndNeverDoubleCount() {
        val meter = WebsiteMeter()
        val rules = listOf("youtube.com", rule)
        var current: String? = null
        var site = 0L
        var shorts = 0L
        fun observe(address: String, at: Long) {
            meter.advance(current, at) { previous, ms ->
                val bucket = WebsiteBudget.bucket(previous, rules.asSequence())!!
                if (WebsiteBudget.includes(bucket, rules[0])) site += ms
                if (WebsiteBudget.includes(bucket, rule)) shorts += ms
            }
            current = BlockingDomains.selectedTarget(address, rules.asSequence())
        }
        observe("youtube.com/watch", 100)
        observe("youtube.com/shorts/input", 725)
        observe("youtube.com/watch", 925)
        observe("other.com", 1100)
        assertEquals(1000L, site)
        assertEquals(200L, shorts)
        observe("youtube.com/shorts", 1600)
        observe("youtube.com/shorts", 6601) // no credit for a long observation gap
        observe("other.com", 6701)
        assertEquals(1100L, site)
        assertEquals(300L, shorts)
    }

    @Test fun wholeWebsiteStillCoversEveryPathButSectionsRespectBoundaries() {
        for (text in listOf("https://www.YouTube.com/shorts/abc?q=123#secret", "m.youtube.com/shorts/",
            "youtube.com/shorts", "https://youtube.com/a/../%73horts/id", "youtube.com/shorts/abc. Connection is not secure")) {
            val address = BlockingBrowserAddress.target("com.android.chrome", text)!!
            assertTrue(text, BlockingDomains.matches(address, rule))
            assertTrue(BlockingDomains.matches(address, "youtube.com"))
            assertFalse(address.contains('?') || address.contains('#'))
        }
        for (text in listOf("youtube.com", "youtube.com/watch?v=/shorts", "youtube.com/shortsfeed",
            "youtube.com/SHORTS", "youtube.com/shorts/../watch", "youtube.com/not/shorts",
            "fakeyoutube.com/shorts", "youtube.com.evil.test/shorts", "youtube.com/shorts%2F123")) {
            assertFalse(text, BlockingDomains.matches(BlockingDomains.address(text)!!,rule))
        }
    }

    @Test fun onlyNormalizedRulesCanBeSaved() {
        for (text in listOf("youtube.com", rule, "news.example/News/Top", "example.com/abc%20xyz",
            "example.com/" + "x".repeat(1023))) assertTrue(text, BlockingDomains.validRule(text))
        for (text in listOf("YouTube.com", "https://youtube.com", "youtube.com/", "youtube.com/a/../b",
            "youtube.com//shorts", "youtube.com:8080/a", "user@example.com", "example.com/a%00",
            "example.com/" + "x".repeat(1024), "example.com/a?q=1", "example.com/a#x",
            "https://youtube.com@evil.test/", "youtube.com/shorts|bad", "bad text")) {
            assertFalse(text, BlockingDomains.validRule(text))
        }
    }

    @Test fun bucketIsSingleAndNeverStoresTheVisitedOrChosenPath() {
        val rules = listOf("youtube.com", rule, "youtube.com/shorts/music")
        val current = BlockingDomains.selectedTarget("m.youtube.com/shorts/music/private-id", rules.asSequence())!!
        assertEquals("m.youtube.com/shorts/music", current)
        assertNull(BlockingDomains.selectedTarget("example.com/anything", rules.asSequence()))
        assertNull(WebsiteBudget.bucket("youtube.com/watch",sequenceOf(rule)))
        val bucket = WebsiteBudget.bucket(current,rules.asSequence())!!
        assertFalse(bucket.contains("shorts") || bucket.contains("music") || bucket.contains("private-id"))
        assertTrue(rules.all { WebsiteBudget.includes(bucket,it) })
        assertFalse(WebsiteBudget.includes(bucket, "youtube.com/shorts/other"))
        assertFalse(WebsiteBudget.includes(bucket, "example.com/shorts"))
        assertTrue(WebsiteBudget.includes("m.youtube.com", "youtube.com"))
        assertFalse(WebsiteBudget.includes("m.youtube.com", rule))
        assertEquals("m.youtube.com", WebsiteBudget.bucket(current,sequenceOf("youtube.com")))
        assertEquals(bucket, WebsiteBudget.bucket(current,(rules.reversed()+rule).asSequence()))
    }

    @Test fun redirectNeverReplacesANewPageOnTheSameHost() {
        val p=BrowserNeutralization("browser", "www.youtube.com/shorts",1,100)
        fun next(url:String?, focused:Boolean=false) = p.next(101,"browser",1,true,true,focused,focused,url,false,true,url==null)
        assertEquals(BrowserNeutralization.Action.FOCUS,next("www.youtube.com/shorts/a"))
        p.performed(BrowserNeutralization.Action.FOCUS,true)
        assertEquals(BrowserNeutralization.Action.OTHER_SITE,next("www.youtube.com/watch"))
        assertEquals(BrowserNeutralization.Action.OTHER_SITE,next("www.youtube.com/watch",true))
        assertEquals(BrowserNeutralization.Action.ABORT,next(null,true))
        assertEquals(BrowserNeutralization.Action.REPLACE,next("www.youtube.com/shorts/a",true))
        assertEquals("www.youtube.com",p.host)
    }
}
