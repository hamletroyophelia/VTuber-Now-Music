package dev.roy.vtuber

import androidx.activity.ComponentActivity
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import org.robolectric.Shadows.shadowOf
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalInspectionMode
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.Density
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

// Deliberately synthetic, isolated UI inputs. No network, cache or production app state.
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w393dp-h852dp-normal-port-xxhdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class ComposeTest {
    @get:Rule val rule = createAndroidComposeRule<ComponentActivity>()
    private val artist = Artist("fixture", "测试频道")
    private val commands = mutableListOf<Pair<String, Any?>>()
    private val send = Send { name, value -> commands.add(name to value) }
    private val board = Ui(groups = listOf("Hololive"), day = "2026-02-10", days = 3, index = 1, playable = true,
        rows = listOf(RankRow(artist, 1, 123456, 123456, -25, false, false, 2, .8f)), ranked = 1, roster = 2)
    private val detail = Detail(artist, "views", "trend", false, false, "original", 0, 0, 0, false, 0,
        Trend(listOf(Dot("2026-02-01", 128, 0, 0f, 0f, false), Dot("2026-02-03", 92, -36, 1f, 1f, true)),
            92, 128, null, 1))
    private fun show(ui: Ui, scale: Float = 1f) {
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(LocalDensity.current.density, scale), LocalInspectionMode provides true) {
                VTuberTheme(ui.tab == "music") { VTuberApp(ui, send) }
            }
        }
    }


    private fun firstScreen(tab: String, mini: Boolean = false, scale: Float = 1f, wrapped: Boolean = false) {
        val music = tab == "music"
        val headline = when {
            wrapped && music -> "【合作翻唱】一起唱到最后的夏日音乐会 · 四人合唱特别篇"
            wrapped -> "【歌回】今夜一起慢慢唱歌吧！周末点歌与聊天的直播特别节目"
            music -> "Evening cover"
            else -> "Tonight's show"
        }
        val credit = if (wrapped && music) "歌手一、歌手二、歌手三、歌手四" else "Test artist"
        val item = Program("abcdefghijk", headline, if (music) "cover" else "live", 1736899200, byline = credit)
        val guide = Guide("home", if (music) listOf("home","mv","original","cover","karaoke","release")
            else listOf("home","live","planned","clip","archive"), 1736899300, false,
            shelves = listOf(Shelf(if (music) "mv" else "live", listOf(item))))
        val selected = if (mini) Selection("fixture", "Singer", Track("ABCDEFGHIJK", "Earlier karaoke", 0, kind = "karaoke")) else null
        show(Ui(tab = tab, guide = guide, groups = listOf("Hololive"), partial = true, selection = selected), scale)
        // Accessibility announcements may include text hidden below a scroll viewport.
        // Measure the actual title before sending any gesture.
        val title = rule.onNodeWithText(item.title, useUnmergedTree = true)
        title.assertIsDisplayed()
        val visible = title.fetchSemanticsNode().boundsInRoot
        val full = title.fetchSemanticsNode().size
        assertTrue("title is clipped: $visible of $full", visible.height >= full.height - 1)
        rule.onNodeWithText(if (music) "翻唱 MV" else "采集时在播", useUnmergedTree = true).assertIsDisplayed()
        rule.onNodeWithTag("section-home").assertIsDisplayed().assertIsSelected()
        rule.onNodeWithTag("rank-list").assertDoesNotExist()
        if (mini) {
            val bar = rule.onNodeWithTag("mini-player").assertIsDisplayed().fetchSemanticsNode().boundsInRoot
            assertTrue("title behind mini player", visible.bottom <= bar.top)
        }
        if (wrapped) {
            // A sleeve can also print the name. Check the byline after the title.
            val artist = rule.onAllNodesWithText(credit, useUnmergedTree = true).onLast().assertIsDisplayed().fetchSemanticsNode()
            assertTrue("credit clipped at the fold", artist.boundsInRoot.height >= artist.size.height - 1)
        }
        rule.onNodeWithTag("program-abcdefghijk").performClick()
        assertEquals("programOpen" to item.id, commands.single())
        // On compact phones the lazy list has not composed the retry row yet.
        rule.onNodeWithTag("program-list").performScrollToNode(hasText("重试"))
        rule.onNodeWithText("重试").assertIsDisplayed().performClick()
        assertEquals("refresh" to null, commands.last())
        rule.onAllNodesWithText(guide.caption(tab), useUnmergedTree = true).assertCountEquals(1)
    }

    @Config(qualifiers = "w800dp-h600dp-large-land-hdpi")
    @Test fun firstScreenTabletLive() = firstScreen("now")

    @Config(qualifiers = "w800dp-h600dp-large-land-night-hdpi")
    @Test fun firstScreenTabletMusicWithSelection() = firstScreen("music", mini = true)

    @Config(qualifiers = "w740dp-h360dp-normal-land-xxhdpi")
    @Test fun firstScreenShortLiveWithSelection() = firstScreen("now", mini = true)

    @Config(qualifiers = "w640dp-h320dp-normal-land-hdpi")
    @Test fun firstScreenShortMusic() = firstScreen("music")

    @Config(qualifiers = "w840dp-h620dp-large-land-hdpi")
    @Test fun firstScreenWideLargeText() = firstScreen("now", scale = 1.6f)

    @Test fun firstScreenPortrait() = firstScreen("now")

    // Account for the smaller usable height after system bars on a 320 × 640 dp phone.
    @Config(qualifiers = "w320dp-h568dp-normal-port-hdpi")
    @Test fun firstScreenCompactLiveWithWrappedTitle() = firstScreen("now", wrapped = true)

    @Config(qualifiers = "w320dp-h568dp-normal-port-hdpi")
    @Test fun firstScreenCompactMusicWithMiniAndCredits() = firstScreen("music", mini = true, wrapped = true)

    @Config(qualifiers = "w360dp-h640dp-normal-port-xxhdpi")
    @Test fun firstScreenCompactLiveWithMiniAndCredits() = firstScreen("now", mini = true, wrapped = true)

    @Config(qualifiers = "w393dp-h730dp-normal-port-xxhdpi")
    @Test fun firstScreenCompactLargeText() = firstScreen("now", scale = 1.45f, wrapped = true)

    @Test fun emptyWatchLaterGoesToProgramsWithoutAChartOrAnAccount() {
        show(Ui(tab = "following", guide = Guide("saved", listOf("home", "saved"), 0, false)))
        rule.onNodeWithText("还没有收藏").assertIsDisplayed()
        rule.onNodeWithTag("rank-list").assertDoesNotExist()
        rule.onNodeWithText("去 Now 找节目").assertIsDisplayed().performClick()
        assertEquals("discover" to "now", commands.single())
    }

    @Config(qualifiers = "w800dp-h600dp-large-land-hdpi")
    @Test fun tabletDetailsShowTitleAndActionWithoutScrolling() {
        val clip = Program("ABCDEFGHIJK", "Clip title from the feed", "clip", 1736899300,
            byline = "Artist", credit = "Translator", origin = "abcdefghijk", article = "123")
        show(Ui(guide = Guide("clip", listOf("home", "clip"), 1736899300, false, opened = clip)))
        rule.onNodeWithText(clip.title).assertIsDisplayed()
        rule.onNodeWithText("翻译剪辑 · Translator").assertIsDisplayed()
        rule.onNodeWithTag("program-link").assertIsDisplayed()
        rule.onNodeWithTag("save-program").assertIsDisplayed().performClick()
        assertEquals("saveProgram" to null, commands.single())
    }

    private fun checkGuideLinks(tab: String, sections: List<String>) {
        val shelves = sections.mapIndexed { index, section ->
            val kind = if (section == "mv") "cover" else section
            val item = Program("ABCDEFGHIJ$index", "Program $index", kind, 1736899200, byline = "Test artist")
            Shelf(section, listOf(item))
        }
        val guide = Guide("home", listOf("home") + sections, 1736899300, false, shelves = shelves)
        show(Ui(tab = tab, guide = guide, groups = listOf("Hololive")))
        val list = rule.onNodeWithTag("program-list")
        for (section in sections.drop(1)) {
            list.performScrollToNode(hasTestTag("all-$section"))
            rule.onNodeWithTag("all-$section").assertIsDisplayed().performClick()
        }
        assertEquals(sections.drop(1).map { "browse" to it }, commands)
        rule.onNodeWithTag("rank-list").assertDoesNotExist()
    }

    @Config(qualifiers = "w320dp-h568dp-normal-port-hdpi")
    @Test fun everyNowShelfOpensItsSection() =
        checkGuideLinks("now", listOf("live", "clip", "planned", "archive"))

    @Config(qualifiers = "w320dp-h568dp-normal-port-hdpi")
    @Test fun everyMusicShelfOpensItsSection() =
        checkGuideLinks("music", listOf("mv", "karaoke", "original", "cover", "release"))

    @Config(qualifiers = "w768dp-h360dp-normal-land-hdpi")
    @Test fun shortGuideKeepsOneTimestampAfterScrolling() {
        val live = Program("abcdefghijk", "Live", "live", 1736899200, byline = "Test artist")
        val clips = (0..1).map { live.copy(key = "ABCDEFGHIJ$it", title = "Clip $it", kind = "clip") }
        val last = live.copy(key = "ABCDEFGHIJ3", title = "Archive", kind = "archive")
        val guide = Guide("home", listOf("home", "live", "clip", "archive"), 1736899300, false,
            shelves = listOf(Shelf("live", listOf(live)), Shelf("clip", clips), Shelf("archive", listOf(last))))
        show(Ui(guide = guide, groups = listOf("Hololive")))
        val list = rule.onNodeWithTag("program-list")
        list.performScrollToNode(hasTestTag("today-schedule"))
        rule.onNodeWithText(guide.caption("now")).assertIsDisplayed()
        list.performScrollToNode(hasTestTag("program-" + last.id))
        rule.onNodeWithTag("today-schedule").assertIsNotDisplayed()
        rule.onNodeWithText(guide.caption("now")).assertIsDisplayed()
        list.performScrollToIndex(0)
        rule.onNodeWithText(guide.caption("now")).assertIsDisplayed()
    }

    @Test fun contentEntryAndCategoryActions() {
        val p = Program("abcdefghijk", "Test stream", "live", 1736899200, byline = "Example")
        val home = Guide("home", listOf("home","live","planned","clip","archive"), 1736899300, false,
            shelves = listOf(Shelf("live", listOf(p))))
        show(Ui(guide = home, groups = listOf("Hololive")))
        rule.onNodeWithTag("rank-list").assertDoesNotExist()
        rule.onNodeWithTag("program-abcdefghijk").performScrollTo().assertIsDisplayed().performClick()
        rule.onNodeWithTag("section-clip").performClick()
        rule.onNodeWithTag("show-ranking").performClick()
        assertEquals(listOf("programOpen" to p.key, "browse" to "clip", "tab" to "now"), commands)
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun accessibleClipAndNoResultLayout() {
        val home = Guide("clip", listOf("home","live","planned","clip","archive"), 1736899300, false)
        show(Ui(guide = home, groups = listOf("Hololive")), 1.65f)
        rule.onNodeWithTag("section-clip").performScrollTo().assertIsDisplayed().assertIsSelected()
        rule.onNodeWithTag("empty").performScrollTo().assertIsDisplayed()
        rule.onNodeWithContentDescription("搜索内容").performClick()
        rule.onNodeWithTag("search").performTextInput("clip")
        rule.mainClock.advanceTimeBy(300)
        assertTrue(commands.contains("query" to "clip"))
    }

    @Test fun clipInformationPreservesTheThreeDestinations() {
        val clip = Program("ABCDEFGHIJK","Translated", "clip", 1736899300, byline="Creator", credit="Translator",
            origin="abcdefghijk", article="123")
        val home = Guide("clip",listOf("home","live","clip"),1736899300,false, opened=clip)
        show(Ui(guide=home))
        rule.onNodeWithTag("program-link").performScrollTo().assertIsDisplayed()
        rule.onNodeWithTag("clip-origin").performScrollTo().assertIsDisplayed()
        rule.onNodeWithTag("clip-article").performScrollTo().assertIsDisplayed()
        rule.onNodeWithTag("save-program").performScrollTo().performClick()
        assertEquals("saveProgram" to null, commands.single())
        rule.onNodeWithTag("select-song").assertDoesNotExist()
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun musicDiscoveryKeepsTitleFiltersAndRefreshAtLargeText() {
        val home = Guide("home",listOf("home","mv","original","cover","karaoke","release"),0,false)
        show(Ui(tab = "music", guide = home, groups = listOf("Hololive")), 1.65f)
        assertIntactLine(rule.onNode(hasText("Music") and SemanticsMatcher.keyIsDefined(SemanticsProperties.Heading)))
        rule.onNodeWithTag("section-release").performScrollTo().assertIsDisplayed().performClick()
        rule.onNodeWithContentDescription("刷新节目和作品").performScrollTo().performClick()
        rule.onNodeWithTag("show-ranking").assertIsDisplayed().performClick()
        assertEquals(listOf("browse" to "release", "refresh" to null, "tab" to "music"), commands)
    }

    @Test fun artistProgramsLeadToDetailAndOtherCatalogues() {
        val item = Program("abcdefghijk", "Fixture programme", "planned", 1736899200, byline = "Test")
        show(board.copy(detail = detail.copy(panel = "shows", shows = listOf(item))))
        rule.onNodeWithTag("choice-shows").assertIsSelected()
        rule.onNodeWithTag("program-abcdefghijk").performScrollTo().performClick()
        rule.onNodeWithTag("choice-songs").performScrollTo().performClick()
        rule.onNodeWithTag("choice-trend").performScrollTo().performClick()
        assertEquals(listOf("programOpen" to item.key, "panel" to "songs", "panel" to "trend"), commands)
    }

    @Test fun rankAccessibilityAndActions() {
        show(board, 1.6f)
        rule.onNodeWithTag("rank-1").performScrollTo().assertIsDisplayed()
            .assert(hasContentDescription("第1名，测试频道，订阅数123,456，7天变化−25，上升2名")).performClick()
        rule.onNodeWithTag("race").performScrollTo().assertIsEnabled().performClick()
        rule.onNodeWithContentDescription("上一期").performClick()
        rule.onNodeWithTag("nav-music").performClick()
        assertEquals(listOf("artist" to "fixture", "toggle" to null, "step" to -1, "discover" to "music"), commands)
    }

    private fun assertIntactLine(node: SemanticsNodeInteraction) {
        val layouts = mutableListOf<TextLayoutResult>()
        node.assertIsDisplayed().performSemanticsAction(SemanticsActions.GetTextLayoutResult) { it(layouts) }
        val text = layouts.single()
        val label = text.layoutInput.text.text
        assertEquals(label, 1, text.lineCount)
        // The semantics paragraph can span the entire constraint (e.g. 172 px)
        // while Text wraps its 135 px line in 137 px. Check the rendered line itself.
        assertFalse(label, text.isLineEllipsized(0) || text.didOverflowHeight)
        assertEquals(label, label.length, text.getLineEnd(0, visibleEnd = true))
        assertTrue(label, text.getLineLeft(0) >= -0.5f && text.getLineRight(0) <= text.size.width + 0.5f)
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun narrowMusicBoardFitsTitlePeriodAndDate() {
        show(board.copy(tab = "music", metric = "listeners", index = 2, period = 30))
        assertIntactLine(rule.onNodeWithText("30 天变化", substring = true, useUnmergedTree = true))
        assertIntactLine(rule.onNodeWithTag("board-day", useUnmergedTree = true))
        assertIntactLine(rule.onNode(SemanticsMatcher.keyIsDefined(SemanticsProperties.Heading)))
        rule.onNodeWithTag("race").performClick()
        assertEquals("toggle", commands.single().first)
        rule.onNodeWithTag("audience-notice").performScrollTo().assertTextEquals(STATS_NOTICE)
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun narrowBoardWithLargeTypeKeepsDateAndPlaybackUsable() {
        show(board.copy(playing = true), 1.6f)
        assertIntactLine(rule.onNodeWithText("7 天变化", substring = true, useUnmergedTree = true))
        assertIntactLine(rule.onNodeWithTag("board-day", useUnmergedTree = true))
        assertIntactLine(rule.onNode(SemanticsMatcher.keyIsDefined(SemanticsProperties.Heading)))
        rule.onNodeWithContentDescription("暂停排行回放").performClick()
        rule.onNodeWithContentDescription("下一期").performClick()
        assertEquals(listOf("toggle" to null, "step" to 1), commands)
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun largeFiltersKeepCoverageAndBothMenusReadable() {
        show(board.copy(tab = "music", metric = "listeners", ranked = 51, roster = 79,
            growth = true, period = 30, all = true), 1.6f)
        assertIntactLine(rule.onNodeWithText("入榜 51 / 79", useUnmergedTree = true).performScrollTo())
        assertIntactLine(rule.onNodeWithText("全部日期").performScrollTo())
        assertIntactLine(rule.onNodeWithText("30 天增量").performScrollTo())
        rule.onNodeWithText("全部日期").performClick()
        rule.onNodeWithText("近 30 天").performClick()
        assertEquals("range", commands.single().first)
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun narrowTrackMovesDateAndViewCountAsWholeFields() {
        val song = Track(video = "fixture", title = "测试作品", start = 83,
            date = "2026-02-10", kind = "cover", views = 3289500)
        show(board.copy(detail = detail.copy(panel = "songs", songs = listOf(song), pages = 1, count = 1)), 1.6f)
        val row = rule.onNodeWithTag("track-fixture-83").performScrollTo()
        row.assert(hasContentDescription("328.95 万 次观看", substring = true))
        for (field in listOf("2026.02.10", "328.95 万次")) {
            assertIntactLine(rule.onNodeWithText(field, useUnmergedTree = true).performScrollTo())
        }
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun calendarSelectsARealDayAndLabelsCarryovers() {
        val feb = RankCalendar("2026-02", "2025-12-31", null, listOf(
            CalendarDay("2026-02-10", 1, 3), CalendarDay("2026-02-08", 4, 0)))
        var state by mutableStateOf(board.copy(tab = "music", metric = "originals"))
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(LocalDensity.current.density, 1.6f)) {
                VTuberTheme(true) { VTuberApp(state, send) }
            }
        }
        rule.onNodeWithTag("calendar-open").performClick()
        rule.runOnIdle { state = state.copy(calendar = feb) }
        rule.onNodeWithTag("calendar-month").assertTextEquals("2026-02")
        rule.onNodeWithTag("calendar-2026-02-10").assertIsSelected()
            .assert(hasText("全榜实测 1 人 · 沿用昨日 3 人")).performScrollTo().assertIsDisplayed()
        rule.onNodeWithTag("calendar-2026-02-09").assertDoesNotExist()
        rule.onNodeWithContentDescription("下一个有记录的月份").assertIsNotEnabled()
        rule.onNodeWithContentDescription("上一个有记录的月份").performClick()
        rule.onNodeWithTag("calendar-2026-02-08").performScrollTo().performClick()
        rule.onNodeWithContentDescription("关闭日期选择").performClick()
        assertEquals(listOf("calendar" to "2026-02-10", "calendar" to "2025-12-31",
            "seekDay" to "2026-02-08", "calendar" to null), commands)
    }

    @Test fun growthAndMetricButtons() {
        show(board.copy(tab = "music", metric = "listeners", period = 30))
        rule.onNodeWithTag("choice-originals").performClick()
        rule.onNodeWithText("总量").performClick()
        rule.onNodeWithText("7 天增量").assertDoesNotExist()
        rule.onNodeWithText("30 天增量").performClick()
        assertEquals(listOf("metric" to "originals", "sort" to "30"), commands)
    }

    @Test fun missingHistoryShowsNoInventedNumbers() {
        show(Ui(tab = "music", metric = "originals", growth = true, period = 30))
        rule.onNodeWithText("暂无 30 天增量").assertIsDisplayed()
        rule.onNodeWithText("首次完整采集", substring = true).assertIsDisplayed()
        rule.onNodeWithText("月报", substring = true).assertDoesNotExist()
        rule.onNodeWithTag("race").assertIsNotEnabled()
        rule.onNodeWithText("查看总量").performClick()
        assertEquals("sort" to "total", commands.single())
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun scrollingPastProfileKeepsArtistContextAndOffersReturn() {
        show(board.copy(detail = detail))
        rule.onNodeWithTag("header-artist", useUnmergedTree = true).assertDoesNotExist()
        rule.onNodeWithTag("detail-list").performScrollToIndex(3)
        rule.onNodeWithTag("header-artist", useUnmergedTree = true).assertTextEquals("测试频道").assertIsDisplayed()
        rule.onNode(hasClickAction() and hasText("测试频道")).performClick()
        rule.waitForIdle()
        rule.onNodeWithTag("compare-open").assertIsDisplayed()
        rule.onNodeWithTag("header-artist", useUnmergedTree = true).assertDoesNotExist()
        assertTrue(commands.isEmpty())
    }

    @Test fun plotOffersKeyboardAndTouchAlternatives() {
        show(board.copy(detail = detail))
        val plot = rule.onNodeWithTag("trend-plot")
        plot.performScrollTo().assertContentDescriptionEquals("视频播放趋势图，共2条记录")
        assertEquals("2026-02-03，总量92", plot.fetchSemanticsNode().config[SemanticsProperties.StateDescription])
        plot.performTouchInput { click(centerLeft) }
        rule.onNodeWithContentDescription("上一条观测").performScrollTo().performClick()
        rule.onNodeWithContentDescription("下一条观测").assertIsNotEnabled()
        rule.onNodeWithTag("choice-delta").performScrollTo().performClick()
        assertEquals(listOf("inspect", "move", "relative"), commands.map { it.first })
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun sparseCoverageNamesTheDateAndReturnsToLatest() {
        val hint = Coverage("2026-02-08", 76, 1)
        var state by mutableStateOf(board.copy(coverage = hint, index = 2, roster = 76))
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(LocalDensity.current.density, 1.6f)) {
                VTuberTheme(false) { VTuberApp(state, send) }
            }
        }
        val link = rule.onNodeWithTag("coverage")
        link.performScrollTo().assert(hasText("最新仅 1 人有记录")).assert(hasText("查看 02.08 · 76 人"))
        assertIntactLine(rule.onNodeWithText("查看 02.08 · 76 人", useUnmergedTree = true))
        link.performClick()
        rule.runOnIdle { state = state.copy(day = hint.day, ranked = hint.count, index = 0) }
        link.performScrollTo().assert(hasText("近月最多 · 76 人")).assert(hasText("回到最新")).performClick()
        assertEquals(listOf("seekDay" to hint.day, "latest" to null), commands)
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun narrowArtistAndAliasStayTogetherBesideComparison() {
        val label = Artist("fixture", "星街すいせい", "Hoshimachi Suisei")
        var scale by mutableStateOf(1f)
        rule.setContent {
            CompositionLocalProvider(LocalDensity provides Density(LocalDensity.current.density, scale), LocalInspectionMode provides true) {
                VTuberTheme(false) { VTuberApp(board.copy(detail = detail.copy(artist = label)), send) }
            }
        }
        for (size in listOf(1f, 1.6f)) {
            rule.runOnIdle { scale = size }
            assertIntactLine(rule.onNodeWithText(label.name))
            assertIntactLine(rule.onNodeWithText(label.alias))
            rule.onNodeWithTag("compare-open").assertIsDisplayed()
        }
        rule.onNodeWithText("选择对比艺人").performClick()
        assertEquals("compareSearch" to "", commands.single())
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun firstFollowIsVisibleWithoutScrolling() {
        show(board.copy(following = true, rows = emptyList(), coverage = Coverage("2026-02-08", 76, 1)))
        rule.onNodeWithTag("coverage").assertDoesNotExist()
        rule.onNodeWithTag("following").assert(hasText("尚未关注"))
        rule.onNodeWithText("去关注艺人").assertIsDisplayed().performClick()
        assertEquals("discover" to "library", commands.single())
    }

    @Test fun followingAndSpotlightKeepGlobalRank() {
        val onList = board.copy(followed = 2, followedRanked = 1, following = true, favorites = setOf(artist.id),
            rows = listOf(board.rows.single().copy(rank = 18)), ranked = 20, roster = 20)
        var state by mutableStateOf(onList)
        rule.setContent { VTuberTheme(false) { VTuberApp(state, send) } }
        rule.onNodeWithTag("following").assertIsOn().assert(hasText("入榜 1 / 2")).performClick()
        rule.onNodeWithTag("rank-18").assert(hasContentDescription("第18名", substring = true))
            .assert(hasContentDescription("已关注", substring = true))
        rule.runOnIdle { state = onList.copy(following = false, spotlight = artist.id) }
        rule.onNodeWithTag("board-spotlight").assertIsDisplayed()
        rule.onNodeWithText("测试频道 · 第18名").assertIsDisplayed()
        rule.onNodeWithText("回到最新").performClick()
        assertEquals(listOf("following", "latest"), commands.map { it.first })
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun spotlightKeepsDateMetricAndRankIntactAtDoubleType() {
        val name = "这是一个很长很长的频道名称"
        val selected = board.rows.single().copy(artist = artist.copy(name = name), rank = 76)
        show(board.copy(tab = "music", metric = "originals", period = 30, spotlight = artist.id,
            rows = listOf(selected), ranked = 76, roster = 76), 2f)
        listOf("spotlight-day" to "2026-02-10", "spotlight-metric" to "原创曲播放",
            "spotlight-rank" to "第76名").forEach { (tag, expected) ->
                assertIntactLine(rule.onNodeWithTag(tag, useUnmergedTree = true).assertTextEquals(expected))
            }
        rule.onNodeWithTag("rank-76").assert(hasContentDescription(name, substring = true))
        assertIntactLine(rule.onNodeWithText("回到最新", useUnmergedTree = true))
        rule.onNodeWithText("回到最新").performClick()
        assertEquals("latest" to null, commands.single())
    }

    @Test fun emptyFollowingOffersLibraryAndSearchRecovery() {
        var state by mutableStateOf(board.copy(following = true, rows = emptyList()))
        rule.setContent { VTuberTheme(false) { VTuberApp(state, send) } }
        rule.onNodeWithText("去关注艺人").performScrollTo().performClick()
        rule.runOnIdle { state = state.copy(followed = 2, followedRanked = 0) }
        rule.onNodeWithText("查看全榜").performScrollTo().performClick()
        rule.runOnIdle { state = state.copy(followedRanked = 1, query = "其他") }
        rule.onNodeWithText("搜索全榜").performScrollTo().performClick()
        assertEquals(listOf("discover" to "library", "following" to null, "following" to null), commands)
    }

    private val other = Artist("peer", "另一频道")
    private val paired = detail.copy(peer = other, relative = true, trend = Trend(listOf(
        Dot("2026-02-01", 128, 0, 0f, .4f, false, PeerDot(100, 0, .4f, 0)),
        Dot("2026-02-03", 92, -36, 1f, 1f, true, PeerDot(124, 24, 0f, -60))
    ), -36, 24, .4f, 1))

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun comparisonPickerHasLocalSearchAndDayCounts() {
        var state by mutableStateOf(detail)
        rule.setContent { VTuberTheme(false) { VTuberApp(board.copy(detail = state), send) } }
        rule.onNodeWithTag("compare-open").assertIsDisplayed().performClick()
        rule.runOnIdle { state = detail.copy(picker = ComparePicker("", listOf(CompareCandidate(other, 2, true)))) }
        rule.onNodeWithTag("compare-search").performTextInput("peer")
        rule.onNodeWithTag("compare-peer").performScrollTo().assert(hasText("共同记录 2 天")).performClick()
        rule.onNodeWithContentDescription("关闭艺人选择").performClick()
        assertEquals(listOf("compareSearch" to "", "compareSearch" to "peer", "compare" to "peer",
            "compareSearch" to null), commands)
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun doubleTypeKeepsComparisonCountAndMetricIntact() {
        show(board.copy(detail = paired.copy(metric = "originals")), 2f)
        assertIntactLine(rule.onNodeWithTag("chart-metric").performScrollTo().assertTextEquals("原创曲播放"))
        assertIntactLine(rule.onNodeWithTag("chart-count").performScrollTo().assertTextEquals("共同 2 天"))
        rule.onNodeWithTag("board-at").performScrollTo().assertIsDisplayed().performClick()
        assertEquals("boardAt" to null, commands.single())
    }

    @Config(qualifiers = "w320dp-h640dp-normal-port-hdpi")
    @Test fun narrowComparisonHasBothValuesScrubbingAndBoardAction() {
        show(board.copy(detail = paired), 1.6f)
        assertIntactLine(rule.onNodeWithTag("chart-count").performScrollTo().assertTextEquals("共同 2 天"))
        val plot = rule.onNodeWithTag("trend-plot").performScrollTo()
            .assertContentDescriptionEquals("视频播放同日对比，共2条记录")
        assertEquals("2026-02-03，较首日增减，测试频道 −36，另一频道 +24，差值 −60",
            plot.fetchSemanticsNode().config[SemanticsProperties.StateDescription])
        plot.performTouchInput { click(centerLeft) }
        rule.onNodeWithTag("comparison-date").performScrollTo().assertTextEquals("2026-02-03")
        rule.onNodeWithTag("chart-difference").performScrollTo().assertTextEquals("增减差（上方 − 下方） −60")
        rule.onNodeWithContentDescription("上一条观测").performScrollTo().performClick()
        rule.onNodeWithTag("board-at").performScrollTo()
            .assert(hasContentDescription("2026-02-03", substring = true)).performClick()
        assertEquals(listOf("inspect", "move", "boardAt"), commands.map { it.first })
    }

    @Config(qualifiers = "w860dp-h640dp-normal-land-night")
    @Test fun missingPeerDatesNeverPresentTheSoloSeriesAsAComparison() {
        show(board.copy(detail = paired.copy(relative = false, trend = Trend())))
        rule.onNodeWithText("暂无共同日期").performScrollTo().assertIsDisplayed()
        rule.onNodeWithTag("trend-plot").assertDoesNotExist()
        rule.onNodeWithTag("board-at").assertDoesNotExist()
        rule.onNodeWithTag("compare-change").performScrollTo().performClick()
        rule.onNodeWithTag("compare-end").performScrollTo().performClick()
        assertEquals(listOf("compareSearch" to "", "compare" to null), commands)
    }

    @Test fun loadingCancelAndOfflineRetry() {
        show(Ui(busy = true, total = 3))
        rule.onNodeWithContentDescription("停止更新").performClick()
        rule.onNodeWithText("正在读取排行").assertIsDisplayed()
        assertEquals("cancel", commands.single().first)
    }

    @Test fun offlineKeepsCachedBoardActionable() {
        show(board.copy(message = "网络错误", at = 1234))
        rule.onNodeWithText("网络错误 · 已保留缓存").assertIsDisplayed()
        rule.onNodeWithContentDescription("重试").performClick()
        rule.onNodeWithTag("rank-1").performClick()
        assertEquals(listOf("refresh", "artist"), commands.map { it.first })
    }

    @Test fun tabsAndCategoryActions() {
        show(board.copy(detail = detail.copy(panel = "songs")))
        for (key in listOf("cover", "karaoke", "all")) {
            rule.onNodeWithTag("choice-$key").performClick()
        }
        assertEquals(listOf("cover", "karaoke", "all"), commands.map { it.second })
    }

    @Test fun sharedArtistTransitionKeepsTheRightChannel() {
        var state by mutableStateOf(board)
        rule.setContent {
            VTuberTheme(false) {
                VTuberApp(state, Send { cmd, _ -> state = if (cmd == "artist") board.copy(detail = detail) else board })
            }
        }
        rule.onNodeWithTag("rank-1").performClick()
        rule.waitForIdle()
        rule.onNodeWithText("测试频道").assertIsDisplayed()
        rule.onNodeWithTag("chart-value").assertTextEquals("92")
        rule.onNodeWithContentDescription("返回").performClick()
        rule.waitForIdle()
        rule.onNodeWithTag("rank-1").assertIsDisplayed()
    }

    @Test fun externalPlaybackStartsAnOfficialViewIntentOnly() {
        val track = Track(video = "fixture", title = "选中曲目", start = 83, kind = "karaoke")
        val current = Selection(artist.id, artist.name, track)
        show(board.copy(selection = current, canNext = true))
        rule.onNodeWithTag("mini-player").performClick()
        rule.onNodeWithContentDescription("选择上一首").assertIsNotEnabled()
        rule.onNodeWithContentDescription("选择下一首").performClick()
        assertEquals("skip" to 1, commands.single())
        rule.onNodeWithTag("open-youtube").performScrollTo().performClick()
        val intent = shadowOf(rule.activity.application).nextStartedActivity
        assertEquals(android.content.Intent.ACTION_VIEW, intent.action)
        assertEquals("https://www.youtube.com/watch?v=fixture&t=83", intent.data.toString())
        rule.onNodeWithContentDescription("收起播放选项").performScrollTo().performClick()
        rule.onNodeWithContentDescription("关闭所选曲目").performClick()
        assertEquals("dismiss", commands.last().first)
    }

    @Test fun musicPrioritizesOriginalVideosAndUsesTheMusicProvider() {
        val selectedArtist = artist.copy(spotify = "artistId")
        val reel = Track(video = "fixture", title = "选曲", start = 205, kind = "karaoke")
        val music = board.copy(tab = "music", metric = "listeners", period = 30,
            detail = detail.copy(artist = selectedArtist, metric = "listeners"),
            selection = Selection(artist.id, artist.name, reel))
        show(music)
        rule.onNodeWithTag("trend-originals").assertIsDisplayed().performClick()
        assertEquals("trendMetric" to "originals", commands.single())
        rule.onNodeWithTag("mini-player").performClick()
        rule.onNodeWithText("在 YouTube Music 打开").performScrollTo().performClick()
        val intent = shadowOf(rule.activity.application).nextStartedActivity
        assertEquals(android.content.Intent.ACTION_VIEW, intent.action)
        assertEquals("https://music.youtube.com/watch?v=fixture&t=205", intent.data.toString())
    }

    @Test fun weeklyMissingHistoryNeverAdvertisesAMonthlyReport() {
        show(Ui(tab = "now", metric = "views", growth = true, period = 7))
        rule.onNodeWithText("相隔 7 天", substring = true).assertIsDisplayed()
        rule.onNodeWithText("月报", substring = true).assertDoesNotExist()
    }

    @Test fun outOfScopeUrlsDoNotLeaveTheApp() {
        rule.runOnIdle {
            for (url in listOf("javascript:alert(1)", "http://www.youtube.com", "https://malicious.example/",
                "https://www.youtube.com@malicious.example", "https://user@www.youtube.com/",
                "https://www.youtube.com:999/", "https://kunesj.github.io/other/",
                "https://holo-spotify-stats.jirikunes.eu/", STATS_HOME + "?next=example")) {
                rule.activity.openSite(url)
            }
            assertNull(shadowOf(rule.activity.application).nextStartedActivity)
            rule.activity.openSite(STATS_HOME)
            assertEquals(STATS_HOME, shadowOf(rule.activity.application).nextStartedActivity?.dataString)
        }
    }

    @Config(qualifiers = "w900dp-h620dp-large-land-night-xxhdpi")
    @Test fun wideDarkNavigationAndSearch() {
        show(Ui(tab = "library", artists = listOf(artist)))
        rule.onNodeWithContentDescription("搜索艺人").performClick()
        rule.onNodeWithTag("search").performTextInput("abc")
        rule.mainClock.advanceTimeBy(300)
        rule.onNodeWithTag("nav-now").performClick()
        assertTrue(commands.contains("query" to "abc"))
        assertEquals("discover" to "now", commands.last())
    }
}
