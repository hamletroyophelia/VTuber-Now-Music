import SwiftUI

/// Compare only observations the two members actually share. Each panel
/// keeps its own scale and shows values at the same selected observation.
struct CompareView: View {
    let archive: Archive
    let initial: Metric
    let visit: (Artist, Metric) -> Void
    @State private var field: Metric?
    @State private var first: Artist?
    @State private var second: Artist?
    @State private var picking: Int?
    @State private var term = ""
    @State private var page = 0
    @State private var recent = true
    @State private var selected: Day?
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var metric: Metric { field ?? initial }
    private var options: [Metric] { [.subscribers, .views, .listeners, .originals] }
    private var left: Artist? { first ?? Library.people.first { $0.official == "hoshimachi-suisei" } }
    private var right: Artist? { second ?? Library.people.first { $0.official == "houshou-marine" } }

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
                    PillPicker(labels: ["订阅数", "播放数", "月听众", "原创曲"],
                               selected: options.firstIndex(of: metric) ?? 0, tint: palette.accent(metric)) { index in
                        field = options[index]
                        selected = nil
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
                        if position == 0 { first = artist } else { second = artist }
                        picking = nil
                        selected = nil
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
        let pair = Comparison(archive.series(a.id, metric), archive.series(b.id, metric), recent: recent)
        let points = pair.points
        let i = points.firstIndex { $0.day == selected } ?? max(0, points.count - 1)
        return VStack(spacing: 9) {
            HStack {
                Text("共同记录 \(points.count) 期").font(.subheadline).foregroundStyle(palette.secondary)
                Spacer(minLength: 1)
                PillPicker(labels: ["近 30 天", "全部"], selected: recent ? 0 : 1, tint: palette.accent(metric)) {
                    recent = $0 == 0
                    selected = nil
                }.frame(width: 140)
            }
            if !points.isEmpty {
                HStack {
                    IconButton(icon: "chevron.left", title: "上一个共同日期", color: palette.secondary) {
                        if i > 0 { selected = points[i - 1].day }
                    }.disabled(i == 0)
                    VStack(spacing: 2) {
                        Text(UTC.iso(points[i].day)).font(.subheadline.bold())
                        Text("相差 " + Format.full(abs(points[i].total)))
                            .font(.caption).foregroundStyle(palette.secondary)
                    }.monospacedDigit().frame(maxWidth: .infinity)
                    IconButton(icon: "chevron.right", title: "下一个共同日期", color: palette.secondary) {
                        if i + 1 < points.count { selected = points[i + 1].day }
                    }.disabled(i + 1 == points.count)
                }.padding(.vertical, 3).panel(palette.paper)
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
