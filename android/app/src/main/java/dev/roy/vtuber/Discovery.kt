package dev.roy.vtuber

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.time.Instant
import java.time.ZoneOffset

private val names = mapOf(
    "live" to "直播", "planned" to "预告", "archive" to "往期", "clip" to "烤肉",
    "original" to "原创", "cover" to "翻唱", "mv" to "MV", "karaoke" to "歌回",
    "release" to "发行", "saved" to "稍后看",
)
private val headers = mapOf(
    "live" to "直播现场", "clip" to "中文烤肉", "planned" to "直播预告", "archive" to "往期节目",
    "mv" to "最新 MV", "karaoke" to "歌回现场", "original" to "原创曲", "cover" to "翻唱精选", "release" to "音乐发行",
)

private fun Program.label() = when (kind) {
    "live" -> "采集时在播"
    "original", "cover" -> names.getValue(kind) + " MV"
    else -> headers[kind]?.takeUnless { kind == "karaoke" || kind == "mv" } ?: names[kind].orEmpty()
}

private fun Program.date(full: Boolean = false): String {
    val time = stamp ?: return "日期未公布"
    return when (kind) {
        "live", "planned", "archive", "clip" -> if (full) programClock(time) + "  ·  本地时间" else clock(time)
        "release" -> Instant.ofEpochSecond(time).atZone(ZoneOffset.ofHours(8)).toLocalDate().toString()
        else -> Instant.ofEpochSecond(time).atZone(ZoneOffset.UTC).toLocalDate().toString()
    }
}

internal fun Program.link(): String =
    if (kind == "release") "https://hololive.hololivepro.com/en/music/$key/" else youtube(key)

@Composable
private fun ProgramArt(item: Program, hero: Boolean, modifier: Modifier) {
    val art = if (item.kind != "release") thumbnail(item.key)
        else if (item.cover.isEmpty()) "" else "https://hololive.hololivepro.com/wp-content/" + item.cover
    val clip = item.kind == "clip"
    val scheduled = item.kind in listOf("live", "planned", "archive")
    val variant = item.key.hashCode().ushr(1) % 3
    val shade = when {
        scheduled -> listOf(195, 215, 232)
        clip -> listOf(247, 273, 184)
        else -> listOf(333, 265, 345)
    }[variant]
    val deep = Color.hsl(shade.toFloat(), .55f, .23f)
    val light = Color.hsl(((shade + 32) % 360).toFloat(), .79f, .70f)
    val background = Brush.linearGradient(listOf(deep, Color.hsl(shade.toFloat(), .61f, .47f), light))
    Artwork(art, modifier.clearAndSetSemantics { }.clip(RoundedCornerShape(if (hero) 22.dp else 14.dp)).background(background)) {
        Canvas(Modifier.fillMaxSize()) {
            val x = size.width * if (hero) .77f else if (scheduled || clip) .5f else .66f
            val pos = Offset(x, size.height * .52f)
            val radius = minOf(size.height * .56f, size.width * .36f)
            drawCircle(Color.White.copy(.20f), radius, pos)
            val white = Color.White.copy(.94f)
            val stroke = Stroke(width = radius * .065f, cap = StrokeCap.Round)
            when {
                clip -> {
                    // Two lines of captions in a frame distinguish translations
                    // from music when publisher thumbnails are unavailable.
                    val w = radius * 1.28f
                    val h = w * .69f
                    drawRoundRect(white, pos - Offset(w / 2, h / 2), Size(w, h),
                        CornerRadius(w * .12f), style = stroke)
                    for (row in 0..1) {
                        val y = pos.y + h * (row * .22f - .06f)
                        drawLine(white, Offset(x - w * .32f, y), Offset(x + w * (.32f - row * .21f), y),
                            stroke.width, StrokeCap.Round)
                    }
                }
                scheduled -> {
                    drawCircle(white, radius * .13f, pos)
                    for (r in listOf(.38f, .65f)) for (a in listOf(-44f, 136f)) {
                        val half = radius * r
                        drawArc(white, a, 88f, false, pos - Offset(half, half), Size(2 * half, 2 * half), style = stroke)
                    }
                }
                else -> {
                    for (i in 0..6) drawCircle(Color.White.copy(.28f), radius * (.46f + .071f * i), pos,
                        style = Stroke(width = .8.dp.toPx()))
                    drawCircle(white, radius * .35f, pos)
                    drawCircle(deep, radius * .085f, pos)
                }
            }
            if (!hero && (clip || scheduled)) return@Canvas
            val n = if (hero) 24 else 13
            for (i in 0 until n) {
                val xx = size.width * (.065f + .425f * i / n)
                val y = size.height * .78f
                val height = size.height * (.015f + ((i * i + i * 7 + 3) % 17) * .005f)
                drawLine(Color.White.copy(.65f), Offset(xx, y - height), Offset(xx, y + height),
                    size.width * .19f / n, StrokeCap.Round)
            }
        }
        if (hero) Column(Modifier.align(Alignment.CenterStart).fillMaxWidth(.62f).padding(start = 20.dp, bottom = 26.dp)) {
            Text(if (clip) "CLIP" else if (scheduled)
                "VTUBER NOW" else "VTUBER MUSIC", fontSize = 11.sp, letterSpacing = 1.3.sp, color = Color.White,
                fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            val caption = when {
                clip -> item.credit
                !scheduled && item.artists.size > 1 -> item.title
                else -> item.byline
            }
            Text(caption, color = Color.White, fontSize = 22.sp,
                lineHeight = 27.sp, fontWeight = FontWeight.ExtraBold, maxLines = 2, overflow = TextOverflow.Ellipsis)
        }
    }
}

@Composable
private fun ProgramInfo(item: Program, hero: Boolean, modifier: Modifier = Modifier) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(if (hero) 5.dp else 3.dp)) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(9.dp)) {
            Text(item.label(), color = accent, fontWeight = FontWeight.Bold, fontSize = 12.sp, lineHeight = 17.sp)
            Text(item.date(), fontSize = 12.sp, lineHeight = 17.sp, color = muted)
        }
        Text(item.title.ifBlank { item.byline + " · 直播日程" }, fontWeight = FontWeight.Bold,
            fontSize = if (hero) 18.sp else 15.sp, lineHeight = if (hero) 24.sp else 21.sp,
            maxLines = if (hero) 3 else 2, overflow = TextOverflow.Ellipsis)
        Text(item.credit.ifEmpty { item.byline }, color = muted, fontSize = if (hero) 14.sp else 12.sp,
            lineHeight = 18.sp, maxLines = if (hero) 2 else 1, overflow = TextOverflow.Ellipsis)
    }
}

@Composable
internal fun ProgramCard(item: Program, hero: Boolean, send: Send, coverWidth: Dp? = null) {
    Surface(onClick = { send("programOpen", item.id) }, modifier = Modifier.fillMaxWidth().testTag("program-" + item.id),
        color = card, shape = RoundedCornerShape(if (hero) 26.dp else 19.dp)) {
        if (hero && coverWidth != null) {
            Row(Modifier.fillMaxWidth().padding(8.dp), verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                ProgramArt(item, coverWidth >= 220.dp, Modifier.width(coverWidth).aspectRatio(16f / 9f))
                ProgramInfo(item, true, Modifier.weight(1f).padding(end = 6.dp))
            }
        } else if (hero) {
            Column(Modifier.padding(6.dp)) {
                ProgramArt(item, true, Modifier.fillMaxWidth().aspectRatio(16f / 9f))
                ProgramInfo(item, true, Modifier.padding(horizontal = 10.dp, vertical = 9.dp))
            }
        } else {
            Row(modifier = Modifier.padding(10.dp), verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                val art = if (item.kind == "release") Modifier.size(82.dp)
                    else if (coverWidth != null) Modifier.width(minOf(coverWidth, 160.dp)).aspectRatio(16f / 9f)
                    else Modifier.fillMaxWidth(if (LocalDensity.current.fontScale > 1.35f) .27f else .34f).aspectRatio(1.48f)
                ProgramArt(item, false, art)
                ProgramInfo(item, false, Modifier.weight(1f))
            }
        }
    }
}

@Composable
private fun ContentTabs(ui: Ui, guide: Guide, send: Send) {
    val label = when (ui.tab) { "following" -> "关注动态"; "music" -> "精选"; else -> "首页" }
    val scroll = rememberScrollState()
    BoxWithConstraints(Modifier.fillMaxWidth()) {
        if (guide.options.isEmpty()) return@BoxWithConstraints
        val count = guide.options.size
        val min = 48.dp * LocalDensity.current.fontScale.coerceAtLeast(1f)
        val gaps = (count - 1).coerceAtLeast(1)
        val spacing = ((maxWidth - min * count) / gaps).coerceIn(0.dp, 4.dp)
        val width = (maxWidth - spacing * (count - 1)) / count
        Row(Modifier.horizontalScroll(scroll).selectableGroup(), horizontalArrangement = Arrangement.spacedBy(spacing)) {
            for (value in guide.options) {
                val active = guide.section == value
                Surface(selected = active, onClick = { send("browse", value) },
                    modifier = Modifier.width(maxOf(min, width)).heightIn(min = 48.dp).testTag("section-$value")
                        .semantics { role = Role.Tab },
                    color = if (active) accent else palette.surfaceContainerHigh,
                    contentColor = if (active) palette.onPrimary else ink, shape = CircleShape) {
                    Box(contentAlignment = Alignment.Center) {
                        Text(names[value] ?: label, fontWeight = if (active) FontWeight.Bold else FontWeight.Medium,
                            fontSize = 14.sp, maxLines = 1)
                    }
                }
            }
        }
    }
}

@Composable
fun DiscoverPage(ui: Ui, guide: Guide, list: LazyListState, send: Send, sources: () -> Unit) {
    BoxWithConstraints(Modifier.fillMaxSize()) {
        // Measure the feed itself, after the navigation rail, safe area and any mini bar.
        val wide = maxWidth >= 440.dp
        val short = wide && maxHeight < 315.dp
        val coverWidth = if (!wide) null else if (short) 152.dp else minOf(288.dp, (maxWidth - 46.dp) * .42f)
        ProgramList(ui, guide, list, send, sources, coverWidth, short)
    }
}

internal fun Guide.caption(area: String) = when {
    at > 0 -> (if (recent) "更新于 " else "快照 ") + clock(at) + " · 本地时间"
    area == "music" -> "MV、歌回与最新发行"
    else -> "直播与预告"
}

internal const val GUIDE_UPDATE_ROW = "guide-timestamp"

private fun LazyListScope.guideStatus(ui: Ui, guide: Guide, send: Send) {
    val issue = ui.warning || ui.message != null || ui.partial
    val showTime = ui.tab == "now" || ui.tab == "music"
    val inline = issue && showTime && (guide.shelves.isNotEmpty() || guide.items.isNotEmpty())
    if (showTime) item(key = GUIDE_UPDATE_ROW) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(guide.caption(ui.tab), style = MaterialTheme.typography.bodySmall, color = muted)
                if (inline) GuideWarning(ui)
            }
            if (ui.tab == "now") TextButton(onClick = { send("tab", "live") },
                contentPadding = PaddingValues(horizontal = 6.dp),
                modifier = Modifier.heightIn(min = 48.dp).testTag("today-schedule")) { Text("完整日程") }
            if (ui.busy) ActionIcon(Icons.Rounded.Close, "停止更新") { send("cancel") }
            else if (inline) TextButton(onClick = { send("refresh") }) { Text("重试") }
            else ActionIcon(Icons.Rounded.Refresh, "刷新节目和作品") { send("refresh") }
        }
    }
    if (issue && !inline) item(key = "status") {
        if (guide.shelves.isEmpty() && guide.items.isEmpty()) Notice(ui, send)
        else Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            GuideWarning(ui, Modifier.weight(1f))
            if (!ui.busy) TextButton(onClick = { send("refresh") }) { Text("重试") }
        }
    }
}

@Composable
private fun GuideWarning(ui: Ui, modifier: Modifier = Modifier) {
    Text(if (ui.warning) "部分本地内容无法保存" else "部分内容暂未更新",
        color = muted, style = MaterialTheme.typography.bodySmall,
        modifier = modifier.semantics { liveRegion = LiveRegionMode.Polite })
}

@Composable
private fun ProgramList(
    ui: Ui, guide: Guide, list: LazyListState, send: Send, sources: () -> Unit, coverWidth: Dp?, short: Boolean
) {
    val context = LocalContext.current
    val sections = guide.shelves
    // A full-width 16:9 thumbnail and multi-line credits need the first fold
    // on a phone. Keep one update row, with the warning and retry together.
    val leadFirst = sections.isNotEmpty() && (short || coverWidth == null)
    val area = ui.tab
    val section = guide.section
    val key = area + "/" + section + "/" + guide.page
    val selection = remember { mutableStateOf(key) }
    LaunchedEffect(key) {
        if (key != selection.value) {
            list.scrollToItem(0)
            selection.value = key
        }
    }
    LazyColumn(state = list, modifier = Modifier.fillMaxSize().testTag("program-list"),
        contentPadding = PaddingValues(start = 15.dp, end = 15.dp, top = 4.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)) {
        item(key = "filters") { ContentTabs(ui, guide, send) }
        if (!leadFirst) guideStatus(ui, guide, send)
        sections.forEachIndexed { index, shelf ->
            if (index != 0) {
                item(key = "all-" + shelf.section) {
                    Row(verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)
                            .clickable(onClickLabel = "查看全部" + headers[shelf.section]) { send("browse", shelf.section) }
                            .testTag("all-" + shelf.section)) {
                        Text(headers[shelf.section].orEmpty(), fontSize = 19.sp, fontWeight = FontWeight.ExtraBold,
                            modifier = Modifier.weight(1f).semantics { heading() })
                        Text("查看全部", color = accent, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                        Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null, tint = accent)
                    }
                }
            }
            items(shelf.items, key = { it.id }) { item -> ProgramCard(item, index == 0, send, coverWidth) }
            if (leadFirst && index == 0) guideStatus(ui, guide, send)
        }
        items(guide.items, key = { it.id }) { item -> ProgramCard(item, false, send, coverWidth) }
        if (guide.items.isEmpty() && sections.isEmpty()) {
            item(key = "no-programs") {
                val empty = when {
                    ui.query.isNotEmpty() -> "没有匹配的内容" to "换一个艺人、烤肉组或作品名试试。"
                    section == "saved" -> "还没有收藏" to "点进节目或作品，把想看的内容加入稍后看。"
                    area == "following" -> "暂时没有关注动态" to "轻点艺人旁的爱心，在这里看他们的节目和作品。"
                    area == "music" -> "此分类暂无作品" to "可以去艺人页查看该成员的原创曲、翻唱和歌回。"
                    section == "live" -> "暂时没有直播" to "切换到预告，查看接下来的直播安排。"
                    else -> "暂无相关节目" to "切换分类或查看来源。"
                }
                val saved = section == "saved" && ui.query.isEmpty()
                val artist = area == "music" || area == "following"
                val symbol = when {
                    saved -> "bookmark"
                    area == "following" -> "library"
                    else -> area
                }
                val action = when {
                    saved -> "去 Now 找节目"
                    artist -> "浏览艺人"
                    else -> "查看来源"
                }
                EmptyState(empty.first, empty.second, busy = ui.busy, action = action, symbol = symbol) {
                    when {
                        saved -> send("discover", "now")
                        artist -> send("tab", "library")
                        else -> sources()
                    }
                }
            }
        }
        if (guide.items.isNotEmpty() && guide.pages > 1) item(key = "more") {
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween) {
                ActionIcon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, "上一页", guide.page > 0) { send("feedPage", -1) }
                Text((guide.page + 1).toString() + " / " + guide.pages, color = muted)
                ActionIcon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, "下一页", guide.page + 1 < guide.pages) { send("feedPage", 1) }
            }
        }
        if (area == "music" && ui.org == 0) item(key = "releases") {
            TextButton(onClick = { context.openSite("https://hololive.hololivepro.com/en/music/") },
                modifier = Modifier.fillMaxWidth()) { Text("前往官方音乐目录") }
        }
    }
}

@Composable
private fun ProgramSummary(item: Program, modifier: Modifier = Modifier) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text(item.title.ifBlank { item.byline + " · 直播日程" }, fontWeight = FontWeight.Bold,
            fontSize = 20.sp, lineHeight = 26.sp)
        Text(item.byline, color = ink, fontWeight = FontWeight.Medium)
        if (item.credit.isNotEmpty()) Text("翻译剪辑 · " + item.credit, color = accent, fontWeight = FontWeight.Bold)
        Text(item.date(true), color = muted, style = MaterialTheme.typography.bodySmall)
        if (item.kind in listOf("live","planned","archive")) {
            Text("实际开播和回放状态以 YouTube 为准。", color = muted, style = MaterialTheme.typography.bodySmall)
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ProgramSheet(item: Program, guide: Guide, favorites: Set<String>, send: Send) {
    val context = LocalContext.current
    val close = { send("closeProgram") }
    ModalBottomSheet(onDismissRequest = close, containerColor = card,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) {
        Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp)
            .padding(bottom = 20.dp).testTag("program-info"), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(item.label(), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold,
                    modifier = Modifier.weight(1f).semantics { heading() })
                ActionIcon(Icons.Rounded.Close, "关闭节目详情", action = close)
            }
            BoxWithConstraints(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                val release = item.kind == "release"
                if (maxWidth >= 470.dp) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                        ProgramArt(item, false, Modifier.width(if (release) 126.dp else 196.dp)
                            .aspectRatio(if (release) 1f else 16f / 9f))
                        ProgramSummary(item, Modifier.weight(1f))
                    }
                } else {
                    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        ProgramArt(item, true, Modifier.align(Alignment.CenterHorizontally)
                            .widthIn(max = if (release) 230.dp else 440.dp).fillMaxWidth()
                            .aspectRatio(if (release) 1f else 16f / 9f))
                        ProgramSummary(item)
                    }
                }
            }
            Button(onClick = { context.openSite(item.link()) },
                modifier = Modifier.fillMaxWidth().heightIn(min = 50.dp).testTag("program-link")) {
                Glyph("external", Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Text(when (item.kind) {
                    "release" -> "前往官方发行页"
                    "clip" -> "在 YouTube 看烤肉"
                    else -> "在 YouTube 打开"
                })
            }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick = { send("saveProgram") }, modifier = Modifier.testTag("save-program")) {
                    Text(if (guide.saved) "从稍后看移除" else "收藏到稍后看")
                }
                if (guide.canQueue) FilledTonalButton(onClick = { send("queueProgram") },
                    modifier = Modifier.testTag("select-song")) { Text("选作当前曲目") }
                if (item.origin.isNotEmpty()) TextButton(onClick = { context.openSite(youtube(item.origin)) },
                    modifier = Modifier.testTag("clip-origin")) { Text("查看原直播") }
                if (item.article.isNotEmpty()) TextButton(
                    onClick = { context.openSite("https://holo-clips.com/archives/" + item.article) },
                    modifier = Modifier.testTag("clip-article")) { Text("烤肉出处") }
            }
            guide.artists.forEach { artist ->
                Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                    Row(Modifier.weight(1f).clip(RoundedCornerShape(16.dp))
                        .clickable(onClickLabel = "查看艺人") { send("artist", artist.id) }
                        .testTag("creator-" + artist.id).padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Portrait(artist, 42.dp)
                        Column(Modifier.weight(1f)) {
                            Text(artist.name, fontWeight = FontWeight.Bold)
                            Text(artist.alias, style = MaterialTheme.typography.bodySmall, color = muted)
                        }
                        Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null, tint = muted)
                    }
                    val active = artist.id in favorites
                    ActionIcon(if (active) Icons.Rounded.Favorite else Icons.Rounded.FavoriteBorder,
                        (if (active) "取消关注" else "关注") + artist.name, tint = if (active) accent else muted) {
                        send("star",artist.id)
                    }
                }
            }
        }
    }
}
