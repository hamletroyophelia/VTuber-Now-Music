import SwiftUI

struct RankingList: View {
    @Binding var state: Playback
    let archive: Archive
    let following: Set<String>
    let stacked: Bool
    let visit: (Artist, Metric) -> Void
    let follow: (Artist) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var palette: Palette { Palette(scheme) }
    private var metric: Metric { state.filter.metric }
    private var accent: Color { palette.accent(metric) }

    var body: some View {
        let all = state.rows
        let rows = Pages.slice(all, page: state.page)
        let currentPeak = state.pagePeak
        let maxValue = state.running ? max(state.board.peak, currentPeak) : currentPeak
        LazyVStack(spacing: 6) {
            if rows.isEmpty {
                if state.filter.growth && state.board.latest != nil {
                    EmptyNote(icon: "calendar", title: "暂无 \(state.filter.period) 天增量",
                              detail: "需要同一成员在相隔 \(state.filter.period) 天的两个日期都有记录。可以先查看总量。")
                    Button("查看总量") {
                        var next = state.filter
                        next.growth = false
                        state.reload(Board(next, archive, Library.people), preserve: false)
                    }
                    .font(.headline).foregroundStyle(accent).padding()
                } else {
                    EmptyNote(icon: "chart.bar", title: "暂无可用记录", detail: "可切换指标，或在数据来源中检查记录。")
                }
            }
            ForEach(rows) { placement in
                let item = placement.row
                let person = item.artist
                let open = state.expanded == item.id
                VStack(spacing: 0) {
                    Button {
                        withAnimation(reduce ? nil : .easeInOut(duration: 0.25)) { state.toggle(item.id) }
                    } label: {
                        StandingLabel(placement: placement, growth: state.filter.growth, maxValue: maxValue,
                                      accent: accent, stacked: stacked, followed: following.contains(item.id))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(accessible(placement))
                    .accessibilityHint(open ? "收起趋势" : "展开个人趋势")
                    if open {
                        HStack(spacing: 1) {
                            let saved = following.contains(item.id)
                            Button { follow(person) } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: saved ? "heart.fill" : "heart")
                                    Text(saved ? "已关注" : "关注")
                                }
                                .foregroundStyle(saved ? palette.music : palette.secondary)
                                .frame(minWidth: 62, minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .accessibilityLabel((saved ? "取消关注" : "关注") + person.name)
                            Spacer(minLength: 2)
                            Button { visit(person, metric) } label: {
                                HStack(spacing: 3) {
                                    Text(metric.isNow ? "成员主页" : "艺人主页")
                                    Image(systemName: "chevron.right").font(.caption.bold())
                                }
                                .foregroundStyle(accent).frame(minHeight: 44).contentShape(Rectangle())
                            }
                        }
                        .font(.subheadline.weight(.semibold)).buttonStyle(.plain)
                        .padding(.horizontal, 14)
                        TrendView(trend: Trend(archive.series(person.id, metric),
                                               through: item.observed, recent: state.filter.recent),
                                  artist: person, metric: metric, initialRelative: state.filter.growth)
                            .padding(.horizontal, 8).padding(.bottom, 8)
                    }
                }
                .panel(palette.paper)
            }
            if !rows.isEmpty {
                PageLinks(page: state.page, count: all.count, tint: accent) { state.go(to: $0) }
                Text(metric.source + " · UTC")
                    .font(.caption).foregroundStyle(palette.secondary)
                    .padding(.vertical, 12)
            }
        }
        .padding(.bottom, 10)
        .task(id: state.running) {
            while state.running && !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 850_000_000) } catch { return }
                guard state.running, !Task.isCancelled else { return }
                withAnimation(reduce ? nil : .easeInOut(duration: 0.52)) { state.tick() }
            }
        }
    }

    private func accessible(_ p: Placed) -> String {
        let row = p.row
        let delta = row.change.map { Format.compact($0, signed: true) } ?? "无同期记录"
        let move = p.movement == 0 ? "" : (p.movement > 0 ? "，上升" : "，下降") + String(abs(p.movement)) + "名"
        return "第 \(p.rank) 名，\(row.artist.name)\(move)，\(metric.label) \(Format.full(row.total))，" +
               (row.pending ? "等待更新，使用前一天的总量" : "\(state.filter.period) 天增量 \(delta)")
    }
}

private struct StandingLabel: View {
    let placement: Placed
    let growth: Bool
    let maxValue: Count
    let accent: Color
    let stacked: Bool
    let followed: Bool
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var row: Standing { placement.row }

    var body: some View {
        HStack(spacing: 8) {
            position
            Portrait(artist: row.artist, size: stacked ? 34 : 39)
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 3) {
                    Text(row.artist.name)
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .lineLimit(stacked ? 2 : 1).minimumScaleFactor(0.78)
                    if followed {
                        Image(systemName: "heart.fill").font(.caption2).foregroundStyle(palette.music)
                    }
                }
                if stacked {
                    HStack(spacing: 6) { primary; secondary }
                }
                GeometryReader { geo in
                    let fraction = Double(abs(row.score)) / Double(max(1, maxValue))
                    ZStack(alignment: .leading) {
                        Capsule().fill(palette.track)
                        if row.score != 0 {
                            Capsule().fill(row.score < 0 ? palette.loss : palette.member(row.artist))
                                .frame(width: max(3, geo.size.width * CGFloat(fraction)))
                        }
                    }
                }
                .frame(height: 5)
                .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !stacked {
                VStack(alignment: .trailing, spacing: 3) { primary; secondary }
                    .frame(width: 94, alignment: .trailing)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 11)
        .frame(maxWidth: .infinity).contentShape(Rectangle())
    }

    private var position: some View {
        VStack(spacing: 2) {
            Text(Format.rank(placement.rank))
                .font(.system(.footnote, design: .rounded, weight: .bold))
                .foregroundStyle(placement.rank < 4 ? accent : palette.secondary)
            if placement.movement != 0 {
                HStack(spacing: 0) {
                    Image(systemName: placement.movement > 0 ? "arrow.up" : "arrow.down")
                    Text(String(abs(placement.movement)))
                }
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(placement.movement > 0 ? palette.rise : palette.loss)
            }
        }
        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65).frame(width: 25)
    }

    private var primary: some View {
        Text(Format.compact(row.score, signed: growth))
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(growth ? palette.change(row.score) : Color.primary)
    }

    private var secondary: some View {
        let detail = row.pending ? "昨日 · 待更新" : growth ? Format.compact(row.total)
            : (row.change.map { Format.compact($0, signed: true) } ?? "—")
        return Text(detail)
            .font(.system(.caption, design: .rounded, weight: .medium))
            .foregroundStyle(growth || row.change == nil ? palette.secondary : palette.change(row.change ?? 0))
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
    }
}
