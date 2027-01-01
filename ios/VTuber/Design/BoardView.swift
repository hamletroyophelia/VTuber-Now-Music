import SwiftUI

struct BoardControls: View {
    @Binding var state: Playback
    let archive: Archive
    var stacked: Bool
    let onlyCalendar: Bool
    @State private var browsing = false
    @State private var datePage = 0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var filter: Filter { state.filter }
    private var palette: Palette { Palette(scheme) }
    private var accent: Color { palette.accent(filter.metric) }

    var body: some View {
        VStack(spacing: 1) {
            if stacked {
                calendar
                if !onlyCalendar {
                    HStack(spacing: 10) { periodPicker; scorePicker }
                    if filter.metric == .followers {
                        HStack {
                            audienceTitle
                            Spacer(minLength: 0)
                        }.padding(.horizontal, 4).frame(minHeight: 37)
                    } else { metrics }
                }
            } else {
                HStack(spacing: 8) {
                    calendar
                    periodPicker.frame(width: 138)
                }
                if !onlyCalendar {
                    HStack(spacing: 6) {
                        if filter.metric == .followers {
                            audienceTitle
                            Spacer(minLength: 0)
                        } else { metrics }
                        scorePicker.frame(width: 114)
                    }
                }
            }
            if browsing && !state.running && state.board.dates.count > 1 {
                timeline
            }
            if !onlyCalendar && !state.board.dates.isEmpty {
                HStack {
                    Text("入榜 \(state.rows.count) / \(state.board.population)")
                    Spacer(minLength: 2)
                    Text(filter.growth ? "\(filter.period) 天变化 / 总量" : "总量 / \(filter.period) 天变化")
                }
                .font(.caption).foregroundStyle(palette.secondary).monospacedDigit()
                .padding(.horizontal, 5).padding(.vertical, 3)
            }
        }
        .padding(.bottom, 4)
    }

    private var audienceTitle: some View {
        Text("Spotify 关注者").font(.subheadline.bold()).foregroundStyle(accent)
    }

    private var calendar: some View {
        HStack(spacing: 0) {
            arrow(-1)
            Button {
                state.pause()
                if !browsing && Pages.last(state.board.dates.count) > 0 {
                    let count = state.board.dates.count
                    let offset = state.date.flatMap { state.board.dates.lastIndex(of: $0) } ?? (count - 1)
                    datePage = (count - 1 - offset) / Pages.size
                }
                browsing.toggle()
            } label: {
                HStack(spacing: 4) {
                    Text(state.date.map { UTC.iso($0).replacingOccurrences(of: "-", with: ".") } ?? "暂无日期")
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                    if state.board.dates.count > 1 {
                        Image(systemName: browsing && !state.running ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10, weight: .semibold)).foregroundStyle(palette.secondary)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(state.board.dates.count < 2)
            .accessibilityLabel("选择日期")
            .accessibilityValue(state.date.map(UTC.iso) ?? "暂无日期")
            arrow(1)
        }
        .background(Capsule().fill(palette.track).padding(.vertical, 3))
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 12).onEnded { gesture in
            let delta = gesture.translation
            if abs(delta.width) > max(16, abs(delta.height)) { step(delta.width < 0 ? 1 : -1) }
        })
    }

    private func pageDates(_ offset: Int, from page: Int, last: Int) -> some View {
        let next = page + offset
        return Button {
            datePage = next
        } label: {
            Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
                .font(.footnote.bold())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(next < 0 || next > last)
        .accessibilityLabel(offset < 0 ? "较近日期" : "更早日期")
        .accessibilityValue("第 \(page + 1) 页，共 \(last + 1) 页")
    }

    private var timeline: some View {
        // The WebAssembly renderer instantiates every LazyHStack child at
        // once. Reuse the preview's short pages. iOS keeps its full strip.
        let dates = state.board.dates.reversed()
        let last = Pages.last(dates.count)
        let page = min(datePage, last)
        let visible = dates.dropFirst(page * Pages.size).prefix(min(dates.count, Pages.size))
        return HStack(spacing: 5) {
            if last > 0 { pageDates(-1, from: page, last: last) }
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 5) {
                    ForEach(visible, id: \.self) { day in
                        let active = state.date == day
                        let label = UTC.iso(day)
                        Button {
                            state.seek(day)
                            browsing = false
                        } label: {
                            Text(filter.recent ? String(label.suffix(5)) : label)
                                .font(.footnote.monospacedDigit().weight(.semibold))
                                .foregroundStyle(active ? palette.selection : Color.primary)
                                .padding(.horizontal, 11).frame(minHeight: 32)
                                .background(active ? accent : palette.paper, in: Capsule())
                                .padding(.vertical, 6).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).accessibilityLabel(label)
                        .accessibilityAddTraits(active ? .isSelected : [])
                    }
                }
            }.frame(height: 44).id(page)
            if last > 0 { pageDates(1, from: page, last: last) }
            Button {
                state.seek(state.board.dates.last)
                browsing = false
            } label: {
                Text("最新").font(.subheadline.bold()).foregroundStyle(accent)
                    .actionLabel(minWidth: 48)
            }
        }
    }

    private func arrow(_ offset: Int) -> some View {
        let enabled = state.adjacent(offset) != nil
        return Button { step(offset) } label: {
            Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(enabled ? 1 : 0.24))
                .frame(width: 42, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(offset < 0 ? "上一期" : "下一期")
    }

    private func step(_ offset: Int) {
        if let next = state.adjacent(offset) {
            browsing = false
            withAnimation(transitionMotion(0.28, reduced: reduce)) { state.seek(next) }
        }
    }

    private func update(_ change: (inout Filter) -> Void) {
        browsing = false
        var next = filter
        change(&next)
        state.reload(Board(next, archive, Library.people), preserve: false)
    }

    private var periodPicker: some View {
        let weekly = filter.metric.isNow && filter.growth
        return PillPicker(labels: weekly ? ["7 天", "30 天"] : ["近 30 天", "全部"],
                          selected: (weekly ? filter.weekly : filter.recent) ? 0 : 1, tint: accent) { i in
            update {
                if weekly { $0.weekly = i == 0 } else { $0.recent = i == 0 }
            }
        }
    }

    private var scorePicker: some View {
        PillPicker(labels: ["总量", "增量"], selected: filter.growth ? 1 : 0, tint: accent) { index in
            update { $0.growth = index == 1 }
        }
    }

    private var metrics: some View {
        let choices: [Metric] = filter.metric.isNow ? [.subscribers, .views] : [.listeners, .originals]
        return HStack(spacing: 10) {
            ForEach(choices) { metric in
                let active = metric == filter.metric
                Button {
                    if !active { update { $0.metric = metric } }
                } label: {
                    VStack(spacing: 5) {
                        Text(metric.label).font(.system(.subheadline, design: .rounded, weight: .semibold))
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .foregroundStyle(active ? accent : palette.secondary)
                        Capsule().fill(active ? accent : Color.clear).frame(width: 24, height: 3)
                    }
                    .frame(minWidth: 46, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }.padding(.leading, 4)
    }
}
