import SwiftUI

/// Both the compact rank expansion and the artist page use the same geometry.
struct TrendView: View {
    let trend: Trend
    let artist: Artist
    let metric: Metric
    var initialRelative = false
    @State private var cursor: Day?
    @State private var mode: Bool?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var palette: Palette { Palette(scheme) }
    private var ink: Color { palette.member(artist, label: true) }
    private var relative: Bool { (mode ?? initialRelative) && trend.points.count > 1 }
    private var index: Int {
        trend.points.firstIndex { $0.day == cursor } ?? max(0, trend.points.count - 1)
    }

    var body: some View {
        if let first = trend.points.first, let last = trend.points.last {
            let current = trend.points[index]
            let diff = current.total - first.total
            VStack(spacing: 6) {
                Button {
                    guard trend.points.count > 1 else { return }
                    withAnimation(reduce ? nil : .easeInOut(duration: 0.24)) { mode = !relative }
                } label: {
                    HStack(spacing: 5) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(UTC.iso(current.day)).font(.caption).foregroundStyle(palette.secondary)
                            Text(relative ? Format.compact(diff, signed: true) : Format.full(current.total))
                                .font(.system(.title2, design: .rounded, weight: .bold)).monospacedDigit()
                                .foregroundStyle(relative ? (diff < 0 ? palette.loss : ink) : Color.primary)
                                .lineLimit(1).minimumScaleFactor(0.65)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        HStack(spacing: 3) {
                            Text(metric.label + (relative ? " · 增减" : " · 总量"))
                                .font(.system(.caption, design: .rounded, weight: .semibold))
                                .lineLimit(1).minimumScaleFactor(0.7)
                            if trend.points.count > 1 {
                                Image(systemName: "arrow.left.arrow.right").font(.caption2)
                            }
                        }
                        .foregroundStyle(ink)
                    }
                    .contentShape(Rectangle())
                }.buttonStyle(.plain)
                .accessibilityHint(trend.points.count > 1 ? "轻点切换总量和相对首日的增减" : "只有一个观测日")
                if trend.points.count > 1 {
                    HStack(spacing: 5) {
                        Text("较 " + UTC.iso(first.day)).foregroundStyle(palette.secondary)
                        if relative {
                            Spacer(minLength: 3)
                            Text("总量 " + Format.compact(current.total)).foregroundStyle(palette.secondary)
                        } else {
                            Text(Format.compact(diff, signed: true)).bold().foregroundStyle(diff < 0 ? palette.loss : ink)
                            Spacer(minLength: 3)
                        }
                    }
                    .font(.caption).lineLimit(1).minimumScaleFactor(0.72)
                }
                bars(for: current)
                HStack {
                    Text(String(UTC.iso(first.day).suffix(5)))
                    Spacer()
                    if first.day != last.day { Text(String(UTC.iso(last.day).suffix(5))) }
                }.font(.caption2).foregroundStyle(palette.secondary).monospacedDigit()
            }
            .padding(12)
            .panel(palette.subtle, radius: 16)
        } else {
            Text("所选日期前没有记录").font(.subheadline).foregroundStyle(palette.secondary).padding(12)
        }
    }

    private func bars(for point: Point) -> some View {
        let plot = trend.plot(selected: point.day, relative: relative)
        return GeometryReader { geo in
            let step = geo.size.width / CGFloat(trend.slots)
            let height = max(1, geo.size.height - 8)
            let axis = 4 + height * CGFloat(plot.axis)
            ZStack(alignment: .topLeading) {
                if plot.low < 0 || plot.high == 0 {
                    Rectangle().fill(palette.secondary.opacity(0.36)).frame(height: 1)
                        .position(x: geo.size.width / 2, y: axis)
                }
                ForEach(plot.bars) { bar in
                    let h = max(2, CGFloat(Double(abs(bar.amount)) / plot.scale) * height)
                    let y = bar.amount == 0 ? axis : (bar.amount < 0 ? axis + h / 2 : axis - h / 2)
                    RoundedRectangle(cornerRadius: min(5, h / 2), style: .continuous)
                        .fill(bar.amount < 0 ? palette.loss : palette.member(artist))
                        .opacity(bar.opacity)
                        .frame(width: min(19, step * 0.68), height: h)
                        .position(x: step * (CGFloat(bar.id) + 0.5), y: y)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let fraction = Double(drag.location.x / max(1, geo.size.width))
                cursor = trend.nearest(to: fraction)
            })
        }
        .frame(height: 89)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(artist.name + " " + metric.label + " 趋势")
        .accessibilityValue(UTC.iso(point.day) + " " + Format.full(point.total))
        .accessibilityAdjustableAction { direction in
            let step = direction == .increment ? 1 : -1
            if trend.points.indices.contains(index + step) { cursor = trend.points[index + step].day }
        }
    }
}
