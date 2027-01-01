import SwiftUI

/// The shared chart uses a common baseline day and range. Both detail
/// cards follow the same cursor and show their own totals.
struct CompareView: View {
    let archive: Archive
    let initial: Metric
    @Binding var position: ComparisonPosition
    let visit: (Artist, Metric) -> Void
    @State private var picking: Int?
    @State private var term = ""
    @State private var page = 0
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var metric: Metric { position.field ?? initial }
    private var options: [Metric] { [.subscribers, .views, .listeners, .originals, .followers] }
    private var left: Artist? { position.first ?? Library.people.first { $0.official == "hoshimachi-suisei" } }
    private var right: Artist? { position.second ?? Library.people.first { $0.official == "houshou-marine" } }

    var body: some View {
        VStack(spacing: 10) {
            if let left, let right {
                HStack(spacing: 7) {
                    selector(left, position: 0)
                    selector(right, position: 1)
                }
                if let picking {
                    choose(position: picking, excluded: picking == 0 ? right : left)
                } else {
                    PillPicker(labels: ["订阅数", "播放数", "月听众", "原创播放", "关注者"],
                               selected: options.firstIndex(of: metric) ?? 0, tint: palette.accent(metric)) { index in
                        position.field = options[index]
                        self.position.selected = nil
                    }
                    comparison(left, right)
                }
            }
        }.padding(.bottom, 12)
    }

    private func selector(_ artist: Artist, position: Int) -> some View {
        Button {
            term = ""
            page = 0
            picking = picking == position ? nil : position
        } label: {
            HStack(spacing: 5) {
                Portrait(artist: artist, size: 32)
                Text(artist.name).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down").font(.caption2).foregroundStyle(palette.secondary)
            }
            .padding(8).frame(maxWidth: .infinity)
            .panel(picking == position ? palette.now.opacity(0.12) : palette.paper)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel("更换第 \(position + 1) 位成员，" + artist.name)
    }

    private func choose(position: Int, excluded: Artist) -> some View {
        let options = Library.people.filter { $0.id != excluded.id && $0.matches(term) }
        return VStack(spacing: 6) {
            SearchBox(placeholder: "查找对比成员", text: $term)
            if options.isEmpty {
                EmptyNote(icon: "person.2.fill", title: "没有其他匹配成员", detail: "请换个名字试试。")
            }
            LazyVStack(spacing: 5) {
                ForEach(Pages.slice(options, page: page)) { artist in
                    Button {
                        if position == 0 { self.position.first = artist } else { self.position.second = artist }
                        picking = nil
                        self.position.selected = nil
                    } label: {
                        HStack {
                            Portrait(artist: artist, size: 34)
                            Text(artist.name).font(.subheadline.bold())
                            Spacer()
                            Text(artist.alias).font(.caption).foregroundStyle(palette.secondary)
                        }
                        .lineLimit(1).minimumScaleFactor(0.75).padding(10)
                        .panel(palette.paper).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
                PageLinks(page: page, count: options.count, tint: palette.now) { page = $0 }
            }
        }.onChange(of: term) { _, _ in page = 0 }
    }

    private func comparison(_ a: Artist, _ b: Artist) -> some View {
        let pair = Comparison(archive.series(a.id, metric), archive.series(b.id, metric), recent: position.recent)
        let points = pair.points
        let i = points.firstIndex { $0.day == position.selected } ?? max(0, points.count - 1)
        return VStack(spacing: 9) {
            HStack {
                Text("共同记录 \(points.count) 期").font(.subheadline).foregroundStyle(palette.secondary)
                Spacer(minLength: 1)
                PillPicker(labels: ["近 30 天", "全部"], selected: position.recent ? 0 : 1, tint: palette.accent(metric)) {
                    position.recent = $0 == 0
                    self.position.selected = nil
                }.frame(width: 140)
            }
            if !points.isEmpty {
                HStack {
                    IconButton(icon: "chevron.left", title: "上一个共同日期", color: palette.secondary) {
                        if i > 0 { position.selected = points[i - 1].day }
                    }.disabled(i == 0)
                    VStack(spacing: 2) {
                        Text(UTC.iso(points[i].day)).font(.subheadline.bold())
                        Text("相差 " + Format.full(abs(points[i].total)))
                            .font(.caption).foregroundStyle(palette.secondary)
                    }.monospacedDigit().frame(maxWidth: .infinity)
                    IconButton(icon: "chevron.right", title: "下一个共同日期", color: palette.secondary) {
                        if i + 1 < points.count { position.selected = points[i + 1].day }
                    }.disabled(i + 1 == points.count)
                }.padding(.vertical, 3).panel(palette.paper)
                if points.count > 1 {
                    SharedChart(pair: pair, index: i, first: a, second: b) { position.selected = $0 }
                    if pair.left.hasReportedDrop(metric) || pair.right.hasReportedDrop(metric) {
                        Text("来源记录中播放总量有回落，图中保留原值。")
                            .font(.caption).foregroundStyle(palette.secondary)
                    }
                }
                person(a, points: pair.left.points, at: i)
                person(b, points: pair.right.points, at: i)
                Text(metric.source + " · 只比较同一日期的记录")
                    .font(.caption).foregroundStyle(palette.secondary)
            } else {
                EmptyNote(icon: "calendar", title: "没有共同观测日期", detail: "请更换成员或选择其他指标。")
            }
        }
    }

    private func person(_ member: Artist, points: [Point], at i: Int) -> some View {
        let p = points[i]
        let delta = p.total - points[0].total
        return VStack(alignment: .leading, spacing: 6) {
            Button { visit(member, metric) } label: {
                HStack {
                    Text(member.name).font(.headline).foregroundStyle(palette.member(member, label: true))
                    Spacer(minLength: 1)
                    Text(Format.full(p.total)).font(.headline.monospacedDigit())
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(palette.secondary)
                }
                .lineLimit(1).minimumScaleFactor(0.65).frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if points.count > 1 {
                Text("较 " + UTC.iso(points[0].day) + "  " + Format.compact(delta, signed: true))
                    .font(.subheadline.weight(.medium)).foregroundStyle(palette.change(delta))
            }
        }.padding(.horizontal, 12).padding(.bottom, 12).panel(palette.paper)
    }
}

/// Paired bars share an origin and scale. Empty dates occupy their own space.
private struct SharedChart: View {
    let pair: Comparison
    let index: Int
    let first: Artist
    let second: Artist
    let select: (Day) -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette(scheme)
        let points = pair.left.points
        let day = points[index].day
        let start = points[0].day
        let end = points[points.count - 1].day
        let left = pair.left.plot(selected: day, relative: true)
        let right = pair.right.plot(selected: day, relative: true)
        let high = max(left.high, right.high)
        let low = min(left.low, right.low)
        let range = Double(max(1, high - low))
        let axis = high == low ? 0.5 : Double(high) / range
        let slots = CGFloat(pair.left.slots)
        return VStack(alignment: .leading, spacing: 8) {
            Text("较共同首日的变化").font(.subheadline.weight(.semibold))
            HStack(spacing: 10) {
                caption(first, palette)
                caption(second, palette)
            }
            GeometryReader { geo in
                let step = geo.size.width / slots
                let height = max(1, geo.size.height - 10)
                let zero = 5 + CGFloat(axis) * height
                ZStack(alignment: .topLeading) {
                    Rectangle().fill(palette.secondary.opacity(0.30)).frame(height: 1)
                        .position(x: geo.size.width / 2, y: zero)
                    bars(left.bars, ink: palette.member(first), step: step, height: height, zero: zero, range: range, offset: -1)
                    bars(right.bars, ink: palette.member(second), step: step, height: height, zero: zero, range: range, offset: 1)
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { gesture in
                    if let day = pair.left.nearest(to: Double(gesture.location.x / max(1, geo.size.width))) {
                        select(day)
                    }
                })
            }
            .frame(height: 110)
            .accessibilityHidden(true)
            HStack {
                Text(UTC.iso(start))
                Spacer()
                Text(UTC.iso(end))
            }.font(.caption2.monospacedDigit()).foregroundStyle(palette.secondary)
        }.padding(12).panel(palette.paper)
    }

    private func caption(_ person: Artist, _ palette: Palette) -> some View {
        HStack(spacing: 5) {
            Circle().fill(palette.member(person)).frame(width: 8, height: 8)
            Text(person.name).font(.caption).lineLimit(1).minimumScaleFactor(0.72)
        }
    }

    private func bars(_ bars: [Trend.Bar], ink: Color, step: CGFloat, height: CGFloat, zero: CGFloat,
                      range: Double, offset: CGFloat) -> some View {
        let width = min(12, step * 0.34)
        return ZStack(alignment: .topLeading) {
            ForEach([false, true], id: \.self) { current in
                Path { path in
                    for bar in bars where (bar.opacity == 1) == current {
                        let x = step * (CGFloat(bar.id) + 0.5) + offset * (width + 1) / 2
                        let h = max(2, CGFloat(Double(abs(bar.amount)) / range) * height)
                        let y = bar.amount == 0 ? zero - 1 : (bar.amount > 0 ? zero - h : zero)
                        let rect = CGRect(x: x - width / 2, y: y, width: width, height: h)
                        path.addRoundedRect(in: rect, cornerSize: CGSize(width: min(2, width / 2), height: min(2, h / 2)))
                    }
                }.fill(ink.opacity(current ? 1 : 0.55))
            }
        }.allowsHitTesting(false)
    }
}
