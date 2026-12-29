package dev.roy.vtuber

import android.app.Activity
import android.app.Instrumentation
import android.content.Intent
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.espresso.IdlingPolicies
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.TimeUnit
import org.junit.AfterClass
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.BeforeClass
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** Goes through the APK launcher, the actual Rust library and Compose. No seeded values required. */
@RunWith(AndroidJUnit4::class)
class AppEntryTest {
    companion object {
        private val master = IdlingPolicies.getMasterIdlingPolicy()
        private val resource = IdlingPolicies.getDynamicIdlingResourceErrorPolicy()

        // A software-only emulator can take more than Espresso's default
        // idle timeout to compose and animate the first full ranking.
        @BeforeClass @JvmStatic fun allowSoftwareRendering() {
            IdlingPolicies.setMasterPolicyTimeout(180, TimeUnit.SECONDS)
            IdlingPolicies.setIdlingResourceTimeout(120, TimeUnit.SECONDS)
        }

        @AfterClass @JvmStatic fun restoreTimeouts() {
            IdlingPolicies.setMasterPolicyTimeout(master.idleTimeout, master.idleTimeoutUnit)
            IdlingPolicies.setIdlingResourceTimeout(resource.idleTimeout, resource.idleTimeoutUnit)
        }
    }

    @get:Rule val rule = createAndroidComposeRule<MainActivity>()

    private fun awaitTag(tag: String) {
        rule.waitUntil(120_000) { rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty() }
    }

    @Test fun contentHomeAndOfficialHandoff() {
        // A fresh ActivityScenario can reuse the process-wide Rust session.
        // A separate coldEntry run checks the launcher before any navigation.
        val cold = InstrumentationRegistry.getArguments().getString("coldEntry") == "true"
        if (!cold) {
            awaitTag("nav-now")
            rule.onNodeWithTag("nav-now").performClick()
        }
        awaitTag("program-list")
        rule.onNodeWithTag("rank-list").assertDoesNotExist()
        if (cold) rule.onNodeWithTag("section-home").assertIsSelected()
        rule.onNodeWithTag("section-clip").performScrollTo().performClick()
        awaitTag("section-clip")
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("section-clip") and isSelected()).fetchSemanticsNodes().isNotEmpty()
        }
        val programs = rule.onAllNodes(SemanticsMatcher("program") { n ->
            n.config.contains(SemanticsProperties.TestTag) && n.config[SemanticsProperties.TestTag].startsWith("program-") &&
                n.config.contains(androidx.compose.ui.semantics.SemanticsActions.OnClick)
        })
        rule.waitUntil(60_000) { programs.fetchSemanticsNodes().isNotEmpty() }
        val key = programs.fetchSemanticsNodes().first().config[SemanticsProperties.TestTag].removePrefix("program-")
        programs.onFirst().performClick()
        awaitTag("program-info")
        val taps = CopyOnWriteArrayList<Intent>()
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val capture = object : Instrumentation.ActivityMonitor() {
            override fun onStartActivity(intent: Intent): Instrumentation.ActivityResult {
                taps.add(intent)
                return Instrumentation.ActivityResult(Activity.RESULT_CANCELED, null)
            }
        }
        instrumentation.addMonitor(capture)
        try {
            rule.onNodeWithTag("program-link").performScrollTo().performClick()
            rule.onNodeWithTag("clip-article").performScrollTo().performClick()
            rule.waitUntil(60_000) { taps.size == 2 }
            assertEquals(youtube(key), taps[0].dataString)
            assertEquals("holo-clips.com", taps[1].data?.host)
            assertTrue(taps.all { it.action == Intent.ACTION_VIEW && it.data?.scheme == "https" })
            if (key == "yCXDwSNGUjU") {
                // This dated clip has four named guests, an article and a distinct source.
                // A refreshed feed may lead with a different clip.
                rule.onNodeWithTag("clip-origin").performScrollTo().performClick()
                rule.waitUntil(60_000) { taps.size == 3 }
                assertEquals(youtube("WzIIgU45u-M"), taps[2].dataString)
                assertEquals(Intent.ACTION_VIEW, taps[2].action)
                rule.onNodeWithTag("creator-UCSjQDxud2HkAO2DVD3lwxmw")
                    .performScrollTo().assertIsDisplayed().assert(hasText("百灯キョーコ"))
                rule.onNodeWithTag("creator-UCy9mgxB8pn2C4aNK_MPthDQ").performScrollTo().assertIsDisplayed()
            }
        } finally {
            instrumentation.removeMonitor(capture)
        }
        if (rule.onAllNodesWithText("收藏到稍后看").fetchSemanticsNodes().isNotEmpty()) {
            rule.onNodeWithTag("save-program").performScrollTo().performClick()
        }
        rule.waitUntil(60_000) { rule.onAllNodesWithText("从稍后看移除").fetchSemanticsNodes().isNotEmpty() }
        rule.onNodeWithContentDescription("关闭节目详情").performScrollTo().performClick()
        rule.onNodeWithTag("nav-following").performClick()
        awaitTag("section-saved")
        rule.onNodeWithTag("section-saved").performClick()
        awaitTag("program-" + key)
        rule.onNodeWithTag("nav-music").performClick()
        awaitTag("section-karaoke")
        rule.onNodeWithTag("section-karaoke").performScrollTo().performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("section-karaoke") and isSelected()).fetchSemanticsNodes().isNotEmpty()
        }
        programs.onFirst().performClick()
        awaitTag("select-song")
        rule.onNodeWithTag("select-song").performScrollTo().performClick()
        awaitTag("mini-player")
        rule.onNodeWithTag("mini-player").performClick()
        awaitTag("play-options")
        rule.onNodeWithContentDescription("收起播放选项").performScrollTo().performClick()
        rule.onNodeWithContentDescription("关闭所选曲目").performClick()
        rule.onNodeWithTag("nav-now").performClick()
        awaitTag("section-clip")
        rule.onNodeWithTag("section-clip").assertIsSelected()
    }

    @Test fun recreateWhileSwitchingMetrics() {
        awaitTag("nav-now")
        rule.onNodeWithTag("nav-now").performClick()
        awaitTag("show-ranking")
        rule.onNodeWithTag("show-ranking").performClick()
        awaitTag("choice-views")
        rule.onNodeWithTag("choice-views").performClick()
        rule.activityRule.scenario.recreate()
        awaitTag("rank-list")
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("choice-views") and isSelected()).fetchSemanticsNodes().isNotEmpty()
        }
        rule.onNodeWithTag("choice-subs").performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("choice-subs") and isSelected()).fetchSemanticsNodes().isNotEmpty()
        }
    }

    @Test fun navigateAcrossNativeScreens() {
        awaitTag("nav-now")
        rule.onNodeWithTag("nav-now").performClick()
        awaitTag("show-ranking")
        rule.onNodeWithTag("show-ranking").performClick()
        awaitTag("choice-subs")
        rule.onNodeWithTag("choice-views").performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("choice-views") and isSelected()).fetchSemanticsNodes().isNotEmpty()
        }
        rule.onNodeWithTag("nav-music").performClick()
        awaitTag("show-ranking")
        rule.onNodeWithTag("show-ranking").performClick()
        awaitTag("choice-listeners")
        rule.onNodeWithTag("choice-listeners").assertIsSelected()
        rule.onNodeWithTag("nav-library").performClick()
        awaitTag("artist-list")
        rule.onAllNodesWithText("ときのそら").onFirst().performClick()
        awaitTag("choice-songs")
        rule.onNodeWithTag("choice-songs").assertIsSelected()
        awaitTag("choice-karaoke")
        rule.onNodeWithTag("choice-karaoke").performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("choice-karaoke") and isSelected()).fetchSemanticsNodes().isNotEmpty()
        }
        rule.onNodeWithContentDescription("返回").performClick()
        awaitTag("artist-list")
        rule.onNodeWithTag("nav-now").performClick()
        awaitTag("show-ranking")
        rule.onNodeWithTag("show-ranking").performClick()
        awaitTag("rank-list")
    }

    /** Opt-in verification on a test device with a populated public cache. */
    @Test fun cachedRankTrendsAndCategories() {
        assumeTrue(InstrumentationRegistry.getArguments().getString("publicCache") == "true")
        awaitTag("nav-now")
        rule.onNodeWithTag("nav-now").performClick()
        awaitTag("show-ranking")
        rule.onNodeWithTag("show-ranking").performClick()
        awaitTag("choice-views")
        rule.onNodeWithTag("choice-views").performClick()
        awaitTag("rank-1")
        rule.onNodeWithContentDescription("上一期").performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasContentDescription("下一期") and isEnabled()).fetchSemanticsNodes().isNotEmpty()
        }
        rule.onNodeWithContentDescription("下一期").performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasContentDescription("下一期") and isNotEnabled()).fetchSemanticsNodes().isNotEmpty()
        }
        rule.onNodeWithTag("rank-1").performScrollTo().performClick()
        awaitTag("trend-plot")
        rule.onNodeWithTag("chart-value").assertIsDisplayed()
        rule.onNodeWithContentDescription("上一条观测").performScrollTo().performClick()
        rule.onNodeWithTag("nav-music").performClick()
        awaitTag("show-ranking")
        rule.onNodeWithTag("show-ranking").performClick()
        awaitTag("choice-listeners")
        awaitTag("rank-1")
        rule.onNodeWithTag("rank-1").performScrollTo().performClick()
        awaitTag("trend-plot")
        rule.onNodeWithTag("trend-listeners").assertIsSelected()
        rule.onNodeWithTag("choice-songs").performClick()
        awaitTag("choice-original")
        for (kind in listOf("cover", "karaoke", "all")) {
            rule.onNodeWithTag("choice-$kind").performClick()
            rule.waitUntil(60_000) {
                rule.onAllNodes(hasTestTag("choice-$kind") and isSelected()).fetchSemanticsNodes().isNotEmpty()
            }
        }
        checkPlaybackHandoff()
        rule.onNodeWithTag("nav-now").performClick()
        awaitTag("show-ranking")
        rule.onNodeWithTag("show-ranking").performClick()
        awaitTag("rank-list")
    }

    /** Uses actual same-day metadata. Never assumes a particular artist is #1. */
    @Test fun followFilterAndCompareTwoArtists() {
        assumeTrue(InstrumentationRegistry.getArguments().getString("publicCache") == "true")
        awaitTag("nav-now")
        rule.onNodeWithTag("nav-now").performClick()
        awaitTag("show-ranking")
        rule.onNodeWithTag("show-ranking").performClick()
        awaitTag("choice-views")
        rule.onNodeWithTag("choice-views").performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("choice-views") and isSelected()).fetchSemanticsNodes().isNotEmpty()
        }
        awaitTag("following")
        rule.onNodeWithTag("following").assertIsOff().performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("following") and isOn()).fetchSemanticsNodes().isNotEmpty()
        }
        rule.onNodeWithTag("following").performClick()
        awaitTag("rank-1")
        rule.onNodeWithTag("rank-1").performScrollTo().performClick()
        awaitTag("compare-open")
        rule.onNodeWithTag("compare-open").performClick()
        awaitTag("compare-list")
        val valid = hasText("共同记录 ", substring = true) and hasClickAction()
        rule.waitUntil(60_000) { rule.onAllNodes(valid).fetchSemanticsNodes().isNotEmpty() }
        rule.onAllNodes(valid).onFirst().performScrollTo().performClick()
        awaitTag("chart-difference")
        rule.onNodeWithTag("trend-plot").performScrollTo().assert(hasContentDescription("同日对比", substring = true))
        rule.onNodeWithTag("choice-delta").performScrollTo().performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasText("增减差", substring = true)).fetchSemanticsNodes().isNotEmpty()
        }
        val chartDay = rule.onNodeWithTag("chart-day").performScrollTo()
        fun selectedDate() = chartDay.fetchSemanticsNode().config[SemanticsProperties.Text].single().text
        val latest = selectedDate()
        rule.onNodeWithContentDescription("上一条观测").performClick()
        rule.waitUntil(60_000) { selectedDate() != latest }
        val previous = selectedDate()
        rule.onNodeWithTag("board-at").performScrollTo().performClick()
        awaitTag("board-spotlight")
        rule.onNode(hasText(previous, substring = true) and hasAnyAncestor(hasTestTag("board-spotlight")))
            .assertIsDisplayed()
        rule.onNode(hasText("回到最新") and hasAnyAncestor(hasTestTag("board-spotlight"))).performClick()
        // The calendar is visible on both boards. Wait for the Rust response to
        // reach Compose before reading the date of the latest board.
        rule.waitUntil(60_000) {
            rule.onAllNodesWithTag("board-spotlight").fetchSemanticsNodes().isEmpty() &&
                rule.onAllNodes(hasContentDescription("下一期") and isNotEnabled()).fetchSemanticsNodes().isNotEmpty()
        }
        awaitTag("calendar-open")
        val date = rule.onNodeWithTag("board-day", useUnmergedTree = true).fetchSemanticsNode()
            .config[SemanticsProperties.Text].single().text.replace('.', '-')
        rule.onNodeWithTag("calendar-open").performClick()
        awaitTag("calendar-$date")
        rule.onNodeWithTag("calendar-$date").assertIsSelected().performClick()
        rule.waitUntil(60_000) { rule.onAllNodesWithTag("calendar-sheet").fetchSemanticsNodes().isEmpty() }
        rule.onNodeWithTag("choice-subs").performClick()
        rule.waitUntil(60_000) {
            rule.onAllNodes(hasTestTag("choice-subs") and isSelected()).fetchSemanticsNodes().isNotEmpty()
        }
    }

    // Capture ACTION_VIEW at the system boundary. Do not load external media.
    private fun checkPlaybackHandoff() {
        val taps = CopyOnWriteArrayList<Intent>()
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val capture = object : Instrumentation.ActivityMonitor() {
            override fun onStartActivity(intent: Intent): Instrumentation.ActivityResult {
                taps.add(intent)
                return Instrumentation.ActivityResult(Activity.RESULT_CANCELED, null)
            }
        }
        instrumentation.addMonitor(capture)
        try {
            val rows = rule.onAllNodes(hasContentDescription("查看播放选项"))
            rule.waitUntil(60_000) { rows.fetchSemanticsNodes().size >= 2 }
            val second = rows.fetchSemanticsNodes()[1].config[SemanticsProperties.TestTag]
            val expectedVideo = second.removePrefix("track-").substringBeforeLast("-")
            rows.onFirst().performClick()
            awaitTag("play-options")
            rule.onNodeWithContentDescription("选择下一首").performScrollTo().performClick()
            rule.waitUntil(60_000) {
                rule.onAllNodes(hasContentDescription("选择上一首") and isEnabled()).fetchSemanticsNodes().isNotEmpty()
            }
            assertTrue(taps.isEmpty())
            rule.onNodeWithTag("open-youtube").performScrollTo().performClick()
            rule.onNodeWithText("在 YouTube Music 打开").performScrollTo().performClick()
            rule.waitUntil(60_000) { taps.size == 2 }
            assertEquals(listOf("www.youtube.com", "music.youtube.com"), taps.map { it.data?.host })
            for (intent in taps) {
                val link = requireNotNull(intent.data)
                assertEquals(Intent.ACTION_VIEW, intent.action)
                assertTrue(intent.hasCategory(Intent.CATEGORY_BROWSABLE))
                assertEquals("https", link.scheme)
                assertEquals("/watch", link.path)
                assertTrue(link.getQueryParameter("v").orEmpty().matches(Regex("[a-zA-Z0-9_-]{11}")))
                assertEquals(expectedVideo, link.getQueryParameter("v"))
            }
            assertEquals(taps[0].data?.query, taps[1].data?.query)
            rule.onNodeWithContentDescription("收起播放选项").performScrollTo().performClick()
            awaitTag("mini-player")
            rule.onNodeWithContentDescription("在 YouTube 打开所选歌曲").performClick()
            rule.waitUntil(60_000) { taps.size == 3 }
            assertEquals(taps[0].data, taps[2].data)
            rule.onNodeWithContentDescription("关闭所选曲目").performClick()
            rule.waitUntil(60_000) { rule.onAllNodesWithTag("mini-player").fetchSemanticsNodes().isEmpty() }
        } finally {
            instrumentation.removeMonitor(capture)
        }
    }
}
