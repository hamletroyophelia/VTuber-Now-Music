package dev.roy.vtuber

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Month pages come from the ranking engine. The source date never passes through local time. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun CalendarSheet(ui: Ui, calendar: RankCalendar, send: Send) {
    val list = rememberLazyListState()
    fun close() { send("calendar") }
    LaunchedEffect(calendar.month) {
        val selected = calendar.days.indexOfFirst { it.date == ui.day }
        list.scrollToItem((selected - 1).coerceAtLeast(0))
    }
    ModalBottomSheet(onDismissRequest = ::close, containerColor = card,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) {
        Column(Modifier.fillMaxWidth().heightIn(max = 620.dp).padding(horizontal = 16.dp)
            .testTag("calendar-sheet")) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("选择排行日期", style = MaterialTheme.typography.titleLarge,
                        fontWeight = FontWeight.Bold, modifier = Modifier.semantics { heading() })
                    val mode = if (ui.growth) ui.period.toString() + " 天增量" else "总量"
                    Text(metricNames[ui.metric] + " · " + mode + if (ui.all) " · 全部日期" else " · 近 30 天",
                        style = MaterialTheme.typography.bodySmall, color = muted)
                }
                ActionIcon(Icons.Rounded.Close, "关闭日期选择", action = ::close)
            }
            Row(Modifier.fillMaxWidth().padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween) {
                ActionIcon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, "上一个有记录的月份", calendar.previous != null) {
                    send("calendar", calendar.previous)
                }
                Text(calendar.month, fontSize = 18.sp, color = ink,
                    fontWeight = FontWeight.Bold, modifier = Modifier.testTag("calendar-month"))
                ActionIcon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, "下一个有记录的月份", calendar.next != null) {
                    send("calendar", calendar.next)
                }
            }
            LazyColumn(state = list, modifier = Modifier.weight(1f, fill = false).testTag("calendar-days"),
                contentPadding = PaddingValues(bottom = 22.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                items(calendar.days, key = { it.date }) { day ->
                    val selected = day.date == ui.day
                    val tint = if (selected) palette.onPrimaryContainer else ink
                    Surface(selected = selected, onClick = { send("seekDay", day.date) },
                        shape = RoundedCornerShape(16.dp),
                        color = if (selected) palette.primaryContainer else palette.surfaceContainerLow,
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp).testTag("calendar-" + day.date)) {
                        Row(verticalAlignment = Alignment.CenterVertically,
                            modifier = Modifier.padding(horizontal = 14.dp, vertical = 9.dp)) {
                            FlowRow(Modifier.weight(1f), horizontalArrangement = Arrangement.SpaceBetween) {
                                Text(day.date, color = tint, fontWeight = FontWeight.Bold,
                                    fontSize = 15.sp, modifier = Modifier.padding(end = 7.dp))
                                val pending = if (day.pending > 0) " · 沿用昨日 " + day.pending + " 人" else ""
                                Text("全榜实测 " + day.observed + " 人" + pending,
                                    color = if (selected) tint else muted, fontSize = 13.sp)
                            }
                            Spacer(Modifier.width(9.dp))
                            if (selected) Icon(Icons.Rounded.Check, null, tint = tint, modifier = Modifier.size(20.dp))
                            else Spacer(Modifier.width(20.dp))
                        }
                    }
                }
            }
        }
    }
}
