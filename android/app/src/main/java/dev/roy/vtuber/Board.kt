package dev.roy.vtuber

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.FavoriteBorder
import androidx.compose.material.icons.rounded.KeyboardArrowDown
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch
import kotlin.math.absoluteValue
import kotlin.math.roundToInt

@Composable
fun Board(ui: Ui, state: LazyListState, send: Send, sources: () -> Unit, artists: () -> Unit) {
    val scope = rememberCoroutineScope()
    val target = ui.spotlight?.let { id -> ui.rows.indexOfFirst { it.artist.id == id } } ?: -1
    Column(Modifier.fillMaxSize()) {
        if (target >= 0) {
            // Only the explicit drill-down changes scroll position. A normal Back
            // keeps the previous board, filters and row in place.
            LaunchedEffect(ui.spotlight, ui.day) {
                state.scrollToItem(target + HEADER_COUNT)
            }
            BoardSpotlight(ui.day.orEmpty(), metricNames[ui.metric].orEmpty(), ui.rows[target]) {
                send("latest")
                scope.launch { state.scrollToItem(0) }
            }
        }
        BoardList(ui, state, send, sources, artists)
    }
}

@Composable
private fun BoardSpotlight(day: String, metric: String, row: RankRow, latest: () -> Unit) {
    val ink = palette.onPrimaryContainer
    val rank = "第" + row.rank + "名"
    Surface(color = palette.primaryContainer, shape = RoundedCornerShape(18.dp),
        modifier = Modifier.padding(horizontal = 16.dp, vertical = 5.dp).fillMaxWidth()
            .testTag("board-spotlight")) {
        BoxWithConstraints {
            // Keep the date, metric and rank intact when the return button needs more room.
            val stacked = maxWidth < 270.dp * LocalDensity.current.fontScale
            Column {
                Row(Modifier.padding(start = 14.dp, end = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f).padding(vertical = 7.dp)) {
                        Text(if (stacked) day else "$day · $metric", fontSize = 12.sp, lineHeight = 16.sp,
                            color = ink, modifier = Modifier.testTag("spotlight-day"))
                        if (stacked) {
                            Text(metric, fontSize = 12.sp, lineHeight = 16.sp, color = ink,
                                modifier = Modifier.testTag("spotlight-metric"))
                        } else {
                            Text(row.artist.name + " · " + rank, fontSize = 14.sp, lineHeight = 19.sp,
                                fontWeight = FontWeight.Bold, color = ink)
                        }
                    }
                    TextButton(onClick = latest, contentPadding = if (stacked) PaddingValues(8.dp)
                        else ButtonDefaults.TextButtonContentPadding) {
                        Text("回到最新", color = ink)
                    }
                }
                if (stacked) {
                    Row(Modifier.fillMaxWidth().padding(start = 14.dp, end = 12.dp, bottom = 8.dp)
                        .semantics(mergeDescendants = true) {}, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text(row.artist.name, fontSize = 14.sp, lineHeight = 19.sp, color = ink,
                            fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.weight(1f))
                        Text(rank, fontSize = 14.sp, lineHeight = 19.sp, fontWeight = FontWeight.Bold, color = ink,
                            modifier = Modifier.testTag("spotlight-rank"))
                    }
                }
            }
        }
    }
}

// The metric selector and replay/filter controls precede all ranking rows.
private const val HEADER_COUNT = 2

@Composable
private fun BoardList(ui: Ui, state: LazyListState, send: Send, sources: () -> Unit, artists: () -> Unit) {
    val activity = ui.metric == "streams" || ui.metric == "duration"
    val metrics = when {
        ui.tab == "music" && ui.org == 0 -> listOf("listeners", "followers", "originals")
        ui.tab == "music" -> listOf("originals")
        ui.connected || activity -> listOf("subs", "views", "streams", "duration")
        else -> listOf("subs", "views")
    }
    val side = Modifier.padding(horizontal = 16.dp)
    LazyColumn(state = state, modifier = Modifier.fillMaxSize().testTag("rank-list"),
        contentPadding = PaddingValues(top = 5.dp, bottom = 22.dp)) {
        item(key = "metrics") {
            Selector(metrics.map { it to metricNames.getValue(it) }, ui.metric, side) { send("metric", it) }
            Spacer(Modifier.height(12.dp))
        }
        item(key = "period") {
            Column(side) {
                RaceControls(ui, send, activity)
                FlowRow(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    FollowingToggle(ui, send)
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        if (!activity) {
                            SmallMenu(if (ui.all) "全部日期" else "近 30 天",
                                listOf("month" to "近 30 天", "all" to "全部日期"),
                                if (ui.all) "all" else "month") { if (ui.all != (it == "all")) send("range") }
                        }
                        val selected = if (activity || ui.growth) ui.period.toString() else "total"
                        val options = if (activity) listOf("7" to "近 7 天", "30" to "近 30 天")
                            else if (ui.tab == "music") listOf("total" to "总量", "30" to "30 天增量")
                            else listOf("total" to "总量", "7" to "7 天增量", "30" to "30 天增量")
                        SmallMenu(options.first { it.first == selected }.second, options, selected) {
                            if (activity) send("period", it.toInt()) else send("sort", it)
                        }
                    }
                }
                if (!ui.following || ui.followed > 0) {
                    ui.coverage?.let { CoverageHint(it, ui, send) }
                }
                if (isAudience(ui.metric) && ui.day != null && (!ui.following || ui.followed > 0)) {
                    Text(STATS_NOTICE, style = MaterialTheme.typography.bodySmall, color = muted,
                        modifier = Modifier.padding(start = 5.dp, bottom = 8.dp).testTag("audience-notice"))
                }
                Notice(ui, send)
                if (ui.message != null || ui.partial || ui.warning || ui.missing > 0) Spacer(Modifier.height(8.dp))
            }
        }
        if (ui.rows.isEmpty()) {
            item(key = "empty") {
                when {
                    ui.following && ui.followed == 0 -> NoFollows(artists)
                    ui.busy -> EmptyState("正在读取排行", "首次加载时，会按已核实的记录逐步显示", true)
                    ui.following && ui.followedRanked > 0 && ui.query.isNotEmpty() ->
                        EmptyState("关注中没有匹配的艺人", "可在全榜继续搜索。", action = "搜索全榜") { send("following") }
                    ui.query.isNotEmpty() && !ui.following -> EmptyState("没有匹配的艺人", "换一个名称，或到艺人页查找未上榜的成员")
                    ui.following && ui.ranked > 0 -> EmptyState("这一期没有关注的艺人上榜",
                        "可切换日期或指标。缺失记录不会记为零。", action = "查看全榜") { send("following") }
                    ui.growth -> EmptyState("暂无 " + ui.period + " 天增量",
                        when {
                            ui.metric == "originals" -> "从首次完整采集开始记录。需要相隔 30 天的两次实测。"
                            ui.tab == "music" -> "需要相隔 30 天的两次实测。缺失日期不会补零。"
                            ui.period == 30 -> "需要相隔 30 天的两次实测，或期末总数已核实的月报。"
                            else -> "需要相隔 7 天的两次实测。缺失日期不会补零。"
                        }, action = "查看总量") { send("sort", "total") }
                    ui.message != null -> EmptyState("暂时无法加载", "可在数据源中查看连接说明，也可以稍后重试。",
                        action = "查看数据源", retry = sources)
                    else -> EmptyState("暂无可用记录", "没有足够的公开数据，未将缺失值记为零。",
                        action = "刷新") { send("refresh") }
                }
            }
        }
        items(ui.rows, key = { it.artist.id }, contentType = { "rank" }) { row ->
            val modifier = if (ui.playing) Modifier.animateItem(placementSpec = tween(490), fadeInSpec = tween(200))
                else Modifier.animateItem(placementSpec = tween(320))
            RankItem(row, ui, modifier.then(side).padding(bottom = 7.dp)) { send("artist", row.artist.id) }
        }
        item(key = "credits") {
            Column(side.padding(top = 10.dp)) {
                Text(sourceFor(ui.metric) + if (ui.connected && ui.metric in listOf("subs", "views")) " · Holodex" else "",
                    color = muted, style = MaterialTheme.typography.bodySmall)
                if (ui.at > 0) Text("本地更新 " + clock(ui.at) + " · 统计日按来源日期显示",
                    color = muted, style = MaterialTheme.typography.bodySmall)
                if (ui.metric == "originals") Text("按明确标注的原创 MV 去重，含合作。日累计从首次成功采集开始。",
                    color = muted, style = MaterialTheme.typography.bodySmall)
                if (ui.period == 30 && ui.rows.any { it.published })
                    Text("30 天变化包含末日总数已核实的公开月报。", color = muted, style = MaterialTheme.typography.bodySmall)
                if (ui.tab == "now" && !ui.connected) {
                    TextButton(onClick = sources) { Text("连接 Holodex 查看直播场次与时长") }
                }
            }
        }
    }
}

@Composable
private fun NoFollows(artists: () -> Unit) {
    Surface(onClick = artists, shape = RoundedCornerShape(18.dp), color = card,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp)
            .heightIn(min = 80.dp).testTag("add-follows")) {
        Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
            FlowRow(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text("还没有关注艺人", color = ink, fontSize = 15.sp, lineHeight = 22.sp, fontWeight = FontWeight.Bold)
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("去关注艺人", color = accent, fontSize = 14.sp, lineHeight = 22.sp, fontWeight = FontWeight.Bold)
                    Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null, tint = accent, modifier = Modifier.size(19.dp))
                }
            }
            Text("在艺人页点爱心，就能在这里查看他们的全榜名次。", color = muted,
                style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(top = 5.dp))
        }
    }
}

@Composable
private fun CoverageHint(info: Coverage, ui: Ui, send: Send) {
    val atBest = info.day == ui.day
    val title = (if (ui.following) "全榜" else "") +
        if (atBest) "近月最多 · " + info.count + " 人" else "最新仅 " + info.latest + " 人有记录"
    val action = if (atBest) "回到最新" else "查看 " + info.day.takeLast(5).replace('-', '.') + " · " + info.count + " 人"
    Surface(onClick = { if (atBest) send("latest") else send("seekDay", info.day) },
        color = palette.secondaryContainer, shape = RoundedCornerShape(16.dp),
        modifier = Modifier.fillMaxWidth().padding(bottom = 7.dp).heightIn(min = 48.dp)
            .testTag("coverage").semantics {
                role = Role.Button
                onClick(label = if (atBest) "回到最新一期" else "查看近 30 天内记录人数最多的 " + info.day, action = null)
            }) {
        Row(Modifier.fillMaxWidth().padding(start = 13.dp, end = 9.dp, top = 6.dp, bottom = 6.dp),
            verticalAlignment = Alignment.CenterVertically) {
            FlowRow(Modifier.weight(1f), horizontalArrangement = Arrangement.SpaceBetween) {
                Text(title, Modifier.padding(end = 5.dp), fontSize = 13.sp, lineHeight = 18.sp,
                    color = palette.onSecondaryContainer)
                Text(action, fontWeight = FontWeight.Bold, fontSize = 13.sp, lineHeight = 18.sp,
                    color = palette.onSecondaryContainer)
            }
            Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null, tint = palette.onSecondaryContainer)
        }
    }
}

@Composable
private fun FollowingToggle(ui: Ui, send: Send) {
    val label = when {
        ui.following && ui.followed == 0 -> "尚未关注"
        ui.following -> "入榜 " + ui.followedRanked + " / " + ui.followed
        ui.busy -> "更新 " + ui.done + " / " + ui.total
        else -> "入榜 " + ui.ranked + " / " + ui.roster
    }
    val active = ui.following
    val tone = if (active) palette.onPrimaryContainer else muted
    Surface(checked = active, onCheckedChange = { send("following") },
        color = if (active) palette.primaryContainer else Color.Transparent,
        shape = RoundedCornerShape(14.dp), modifier = Modifier.heightIn(min = 48.dp)
            .testTag("following").semantics {
                role = Role.Switch
                stateDescription = if (active) "仅显示关注的艺人，保留全榜名次" else "显示全榜"
            }) {
        Row(verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp),
            modifier = Modifier.padding(horizontal = 6.dp, vertical = 4.dp)) {
            Icon(if (active) Icons.Rounded.Favorite else Icons.Rounded.FavoriteBorder, null,
                Modifier.size(18.dp), tint = if (active) tone else accent)
            Column {
                Text("只看关注", color = if (active) tone else ink, fontSize = 13.sp,
                    lineHeight = 18.sp, fontWeight = FontWeight.SemiBold)
                Text(label, color = tone, fontSize = 11.sp, lineHeight = 15.sp)
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun RaceControls(ui: Ui, send: Send, activity: Boolean) {
    val dynamic = android.os.Build.VERSION.SDK_INT >= 31
    val tone = if (accent.luminance() > .38f) palette.onPrimary else accent
    val bg = if (dynamic) lerp(tone, Color.Black, .28f)
        else if (ui.tab == "music") Color(0xff971b50) else Color(0xff134ea7)
    val end = if (dynamic) lerp(tone, Color.Black, .05f)
        else if (ui.tab == "music") Color(0xffbe315f) else Color(0xff1466bc)
    val hasDays = ui.days > 1
    val swipe = with(LocalDensity.current) { 30.dp.toPx() }
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(23.dp))
        .background(Brush.linearGradient(listOf(bg, end)))) {
        Box {
            Canvas(Modifier.matchParentSize()) {
                for (i in 0..3) {
                    drawCircle(Color.White.copy(alpha = .055f), size.width * (.21f + .045f * i),
                        Offset(size.width * .79f, size.height * 1.14f), style = Stroke(width = 1.3.dp.toPx()))
                }
            }
            Column(Modifier.fillMaxWidth().padding(start = 12.dp, end = 12.dp, top = 12.dp, bottom = if (hasDays) 2.dp else 12.dp)) {
                BoxWithConstraints(Modifier.fillMaxWidth().pointerInput(hasDays) {
                    if (hasDays) {
                        var dx = 0f
                        detectHorizontalDragGestures(
                            onDragStart = { dx = 0f },
                            onDragEnd = { if (dx.absoluteValue > swipe) send("step", if (dx < 0) 1 else -1) },
                        ) { _, amount -> dx += amount }
                    }
                }) {
                    // Keep three 48 dp targets. Give the date its own row at large font scales.
                    val scale = LocalDensity.current.fontScale
                    val dateWidth = maxWidth - 5.dp
                    val space = if (activity) dateWidth else dateWidth - 48.dp * 3
                    if (!activity && space < 110.dp * scale) {
                        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                            RaceDate(ui, send, activity, compact = dateWidth < 148.dp * scale)
                            Row { RaceButtons(ui, send, bg) }
                        }
                    } else {
                        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                            RaceDate(ui, send, activity, compact = space < 148.dp * scale, modifier = Modifier.weight(1f))
                            if (!activity) RaceButtons(ui, send, bg)
                        }
                    }
                }
                if (hasDays) {
                    var position by remember(ui.metric, ui.period, ui.all, ui.growth) { mutableStateOf<Float?>(null) }
                    Row(Modifier.fillMaxWidth().padding(horizontal = 5.dp), verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                    Slider(
                        value = position ?: ui.index.toFloat(),
                        valueRange = 0f..(ui.days - 1).toFloat(),
                        onValueChange = { value -> if (ui.playing && position == null) send("pause"); position = value },
                        onValueChangeFinished = {
                            position?.let { send("seek", it.roundToInt()) }
                            position = null
                        },
                        thumb = {
                            Box(Modifier.size(16.dp).clip(CircleShape).background(Color.White))
                        },
                        track = { state ->
                            val fraction = (state.value / (ui.days - 1)).coerceIn(0f, 1f)
                            Box(Modifier.fillMaxWidth().height(4.dp).clip(CircleShape).background(Color.White.copy(.27f))) {
                                Box(Modifier.fillMaxHeight().fillMaxWidth(fraction).background(Color.White.copy(.90f)))
                            }
                        },
                        modifier = Modifier.weight(1f).heightIn(min = 48.dp)
                            .semantics { contentDescription = "排行日期"; stateDescription = ui.day.orEmpty() }
                    )
                    Text(((position?.roundToInt() ?: ui.index) + 1).toString() + " / " + ui.days,
                        fontSize = 12.sp, color = Color.White, fontWeight = FontWeight.Medium)
                    }
                }
            }
        }
    }
}

@Composable
private fun RaceDate(ui: Ui, send: Send, activity: Boolean, compact: Boolean, modifier: Modifier = Modifier) {
    val status = when {
        activity -> "统计截止日"
        ui.playing -> if (compact) "回放中" else "正在回放"
        ui.day == null -> "动态排行"
        ui.index + 1 == ui.days && isAudience(ui.metric) -> if (compact) "截至" else "统计截至"
        ui.index + 1 == ui.days -> if (compact) "最新" else "最新记录"
        else -> if (compact) "历史" else "历史记录"
    }
    val showChange = !activity && !ui.growth && ui.rows.any { it.change != null }
    val caption = if (showChange) "$status · ${ui.period} 天变化" else status
    val selectable = !activity && ui.day != null && ui.days > 1
    val target = if (!selectable) Modifier else Modifier.clip(RoundedCornerShape(10.dp))
        .testTag("calendar-open").clickable(role = Role.Button, onClickLabel = "选择排行日期") {
            send("calendar", ui.day)
        }
    Column(modifier.heightIn(min = 48.dp).then(target).padding(start = 5.dp), verticalArrangement = Arrangement.Center) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(caption, fontSize = 12.sp, lineHeight = 18.sp,
                color = Color.White.copy(alpha = .9f), fontWeight = FontWeight.SemiBold)
            if (selectable) Icon(Icons.Rounded.KeyboardArrowDown, null, tint = Color.White,
                modifier = Modifier.size(17.dp))
        }
        Text(ui.day?.replace('-', '.') ?: "—", color = Color.White, fontSize = if (compact) 19.sp else 22.sp,
            lineHeight = 27.sp, fontWeight = FontWeight.Bold, letterSpacing = .3.sp,
            modifier = Modifier.testTag("board-day"))
    }
}

@Composable
private fun RaceButtons(ui: Ui, send: Send, bg: Color) {
    ActionIcon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, "上一期", ui.index > 0, Color.White) { send("step", -1) }
    FilledIconButton(onClick = { send("toggle") }, enabled = ui.playable,
        colors = IconButtonDefaults.filledIconButtonColors(containerColor = Color.White, contentColor = bg,
            disabledContainerColor = Color.White.copy(.24f), disabledContentColor = Color.White.copy(.75f)),
        modifier = Modifier.size(48.dp).testTag("race").semantics {
            contentDescription = if (ui.playing) "暂停排行回放" else "播放排行变化"
        }) { Glyph(if (ui.playing) "pause" else "play") }
    ActionIcon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, "下一期", ui.index + 1 < ui.days, Color.White) {
        send("step", 1)
    }
}

@Composable
private fun RankItem(row: RankRow, ui: Ui, modifier: Modifier, open: () -> Unit) {
    val a = row.artist
    val favorite = a.id in ui.favorites
    val highlighted = a.id == ui.spotlight
    val delta = row.change
    val primary = displayScore(row.score, ui.metric, ui.growth)
    val secondary = if (row.pending) "昨日数据" else if (ui.growth) compact(row.total) else delta?.let { signed(it) }
    val movement = row.movement
    val change = deltaColor(delta)
    val bar = if (row.score < 0) change else personColor(a)
    val progress by animateFloatAsState(row.ratio, tween(470), label = "rank bar")
    val large = LocalDensity.current.fontScale > 1.30f
    val summary = buildString {
        if (ui.following) append("全榜")
        append("第" + row.rank + "名，" + a.name + "，" + metricNames[ui.metric])
        append(if (ui.metric == "duration") primary else exact(row.total))
        if (favorite) append("，已关注")
        if (row.pending) append("，昨日数据，等待更新")
        if (delta != null) append("，" + ui.period + "天变化" + signed(delta, false))
        if (movement != 0) append(if (movement > 0) "，上升" + movement + "名" else "，下降" + (-movement) + "名")
    }
    Surface(onClick = open, shape = RoundedCornerShape(19.dp), color = card,
        border = if (highlighted) BorderStroke(1.6.dp, accent) else null,
        modifier = modifier.fillMaxWidth().testTag("rank-" + row.rank).semantics { role = Role.Button }) {
        Row(Modifier.padding(horizontal = 12.dp, vertical = 11.dp)
            .clearAndSetSemantics { contentDescription = summary },
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(9.dp)) {
            Column(Modifier.widthIn(min = 23.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(row.rank.toString().padStart(2, '0'), fontSize = 14.sp, fontWeight = FontWeight.Bold,
                    color = if (row.rank <= 3) accent else muted, maxLines = 1)
                if (movement != 0) Text(if (movement > 0) "↑$movement" else "↓" + (-movement), color = deltaColor(movement.toLong()),
                    fontSize = 11.sp, lineHeight = 14.sp, fontWeight = FontWeight.SemiBold)
            }
            Box {
                Portrait(a, 44.dp)
                if (favorite) Icon(Icons.Rounded.Favorite, null,
                    Modifier.align(Alignment.BottomEnd).size(17.dp).background(card, CircleShape).padding(2.dp),
                    tint = accent)
            }
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(a.name, Modifier.weight(1f), color = ink, fontWeight = FontWeight.Bold, fontSize = 15.sp,
                        overflow = TextOverflow.Ellipsis, maxLines = if (large) 2 else 1)
                    if (!large) {
                        Spacer(Modifier.width(6.dp))
                        Text(primary, color = if (ui.growth) change else ink, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                    }
                }
                if (large) Text(primary, color = if (ui.growth) change else ink, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(9.dp)) {
                    Box(Modifier.weight(1f).height(6.dp).clip(CircleShape).background(palette.surfaceContainer)) {
                        if (row.score != 0L) Box(Modifier.fillMaxHeight().fillMaxWidth(progress.coerceIn(.012f, 1f))
                            .clip(CircleShape).background(bar))
                    }
                    if (ui.metric != "streams" && ui.metric != "duration") Text(secondary ?: "—",
                        textAlign = TextAlign.End, fontSize = 12.sp, lineHeight = 16.sp, fontWeight = FontWeight.SemiBold,
                        color = if (ui.growth || delta == null) muted else change, maxLines = 1)
                }
            }
        }
    }
}
