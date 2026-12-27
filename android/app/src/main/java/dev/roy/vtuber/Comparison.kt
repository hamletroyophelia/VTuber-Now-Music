package dev.roy.vtuber

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
internal fun CompareButton(d: Detail, send: Send, standalone: Boolean) {
    val title = if (d.peer == null) "选择对比艺人" else "更换对比艺人"
    FilledTonalButton(onClick = { send("compareSearch", "") },
        shape = RoundedCornerShape(16.dp),
        colors = ButtonDefaults.filledTonalButtonColors(
            containerColor = palette.primaryContainer, contentColor = palette.onPrimaryContainer),
        contentPadding = PaddingValues(horizontal = 10.dp),
        modifier = (if (standalone) Modifier.fillMaxWidth() else Modifier)
            .heightIn(min = 48.dp).widthIn(min = 48.dp).testTag("compare-open")
            .semantics { contentDescription = title }) {
        Glyph("compare", Modifier.size(19.dp))
        Spacer(Modifier.width(4.dp))
        Text(if (standalone) title else if (d.peer == null) "对比" else "更换",
            fontWeight = FontWeight.Bold, fontSize = 13.sp)
    }
}

/** Filter locally. Only artist artwork can load while browsing results. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun ComparisonSheet(
    d: Detail, picker: ComparePicker, favorites: Set<String>, send: Send
) {
    var query by remember { mutableStateOf(picker.query) }
    val focus = LocalFocusManager.current
    val list = rememberLazyListState()
    fun close() { send("compareSearch") }
    LaunchedEffect(picker.query) { list.scrollToItem(0) }
    ModalBottomSheet(onDismissRequest = ::close, containerColor = card,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) {
        Column(Modifier.fillMaxWidth().fillMaxHeight(.9f).imePadding().padding(horizontal = 16.dp)
            .testTag("compare-sheet")) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("选择对比艺人", style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f).semantics { heading() })
                ActionIcon(Icons.Rounded.Close, "关闭艺人选择", action = ::close)
            }
            Text(d.artist.name + "  ·  " + metricNames[d.metric] + if (d.all) "  ·  全部日期" else "  ·  近 30 天",
                style = MaterialTheme.typography.bodyMedium, color = muted, maxLines = 2, overflow = TextOverflow.Ellipsis)
            OutlinedTextField(value = query, onValueChange = {
                query = it.take(120)
                send("compareSearch", query)
            }, singleLine = true, shape = RoundedCornerShape(18.dp),
                leadingIcon = { Icon(Icons.Rounded.Search, null) },
                trailingIcon = {
                    if (query.isNotEmpty()) ActionIcon(Icons.Rounded.Close, "清除对比搜索") {
                        query = ""
                        send("compareSearch", "")
                    }
                },
                placeholder = { Text("名称或频道 ID") },
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                keyboardActions = KeyboardActions(onSearch = { focus.clearFocus() }),
                modifier = Modifier.fillMaxWidth().padding(vertical = 12.dp).testTag("compare-search"))
            LazyColumn(Modifier.weight(1f).testTag("compare-list"), state = list,
                contentPadding = PaddingValues(bottom = 22.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                if (picker.candidates.isEmpty()) item {
                    EmptyState("没有匹配的艺人", "可更换关键词，或切换指标。仅显示可使用同一来源的其他艺人。")
                } else item {
                    Text("按本地记录计算共同日期，已关注的艺人置顶。", color = muted,
                        style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(bottom = 7.dp))
                }
                items(picker.candidates, key = { it.artist.id }) { candidate ->
                    val artist = candidate.artist
                    val selected = artist.id == d.peer?.id
                    val followed = artist.id in favorites
                    Surface(onClick = { send("compare", artist.id) },
                        color = if (selected) palette.primaryContainer else palette.surfaceContainerLow,
                        shape = RoundedCornerShape(18.dp),
                        modifier = Modifier.fillMaxWidth().testTag("compare-" + artist.id)) {
                        Row(Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            Portrait(artist, 40.dp)
                            Column(Modifier.weight(1f)) {
                                Text(artist.name, fontWeight = FontWeight.Bold, maxLines = 2,
                                    overflow = TextOverflow.Ellipsis, fontSize = 15.sp, color = ink)
                                Text(when {
                                    candidate.days > 0 -> "共同记录 " + candidate.days + " 天"
                                    candidate.recorded -> "所选时段暂无共同日期"
                                    else -> "本地暂无记录"
                                }, fontSize = 12.sp, lineHeight = 18.sp,
                                    color = if (candidate.days > 0) accent else muted)
                            }
                            if (followed) Icon(Icons.Rounded.Favorite, "已关注", Modifier.size(18.dp), tint = accent)
                            if (selected) Icon(Icons.Rounded.Check, "正在对比", tint = accent)
                        }
                    }
                }
            }
        }
    }
}

// A second hue plus a square marker keeps the two series distinguishable
// even with monochromatic Android dynamic themes or impaired color vision.
internal val peerColor: Color
    @Composable get() {
        val dark = card.luminance() < .35f
        return if (accent.blue > accent.red) {
            if (dark) Color(0xffffb0ca) else Color(0xffb51e53)
        } else {
            if (dark) Color(0xffa5c8ff) else Color(0xff1558bb)
        }
    }

@Composable
private fun ComparisonRow(artist: Artist, value: String, primary: Boolean) {
    val color = if (primary) accent else peerColor
    FlowRow(Modifier.fillMaxWidth().padding(vertical = 2.dp)
        .clearAndSetSemantics { contentDescription = artist.name + "，" + value },
        horizontalArrangement = Arrangement.SpaceBetween) {
        Row(verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.align(Alignment.CenterVertically).padding(end = 6.dp)) {
            Box(Modifier.size(10.dp).background(color, if (primary) CircleShape else RoundedCornerShape(2.dp)))
            Spacer(Modifier.width(8.dp))
            Text(artist.name, fontSize = 14.sp, lineHeight = 20.sp,
                fontWeight = FontWeight.SemiBold, color = ink, maxLines = 2, overflow = TextOverflow.Ellipsis)
        }
        Text(value, fontSize = 18.sp, lineHeight = 24.sp, fontWeight = FontWeight.Bold, color = color,
            modifier = Modifier.testTag(if (primary) "chart-value" else "chart-peer-value"))
    }
}

@Composable
internal fun ComparisonValues(d: Detail, dot: Dot) {
    val peer = dot.peer ?: return
    ComparisonRow(d.artist, if (d.relative) signed(dot.delta, false) else exact(dot.value), primary = true)
    ComparisonRow(d.peer ?: return, if (d.relative) signed(peer.delta, false) else exact(peer.value), primary = false)
    val difference = signed(peer.difference, false)
    FlowRow(Modifier.fillMaxWidth().padding(top = 5.dp), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(dot.date, color = muted, fontSize = 12.sp, lineHeight = 18.sp,
            modifier = Modifier.padding(end = 7.dp).testTag("comparison-date"))
        Text((if (d.relative) "增减差" else "总量差") + "（上方 − 下方） " + difference,
            color = muted, fontWeight = FontWeight.Medium, fontSize = 12.sp, lineHeight = 18.sp,
            modifier = Modifier.testTag("chart-difference"))
    }
}
