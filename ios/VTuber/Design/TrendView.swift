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
                    withAnimation(transitionMotion(0.24, reduced: reduce)) { mode = !relative }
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
                #if os(iOS)
                bars(for: current)
                #else
                // Show the observed date and value immediately. Reserve the
                // chart's exact height so the controls below don't move.
                PreviewSection(title: "正在绘制趋势…", height: 89, delay: 240) {
                    bars(for: current)
                }
                #endif
                HStack {
                    Text(String(UTC.iso(first.day).suffix(5)))
                    Spacer()
                    if first.day != last.day { Text(String(UTC.iso(last.day).suffix(5))) }
                }.font(.caption2).foregroundStyle(palette.secondary).monospacedDigit()
                if trend.hasReportedDrop(metric) {
                    Text("来源记录中播放总量有回落，图中保留原值。")
                        .font(.caption).foregroundStyle(palette.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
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
                // Group by hue and emphasis. A cursor move redraws at most six
                // paths, without creating a separate SwiftUI subtree for each day.
                layer(plot, step: step, height: height, axis: axis, loss: false)
                if plot.low < 0 {
                    layer(plot, step: step, height: height, axis: axis, loss: true)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let fraction = Double(drag.location.x / max(1, geo.size.width))
                let next = trend.nearest(to: fraction)
                if next != cursor { cursor = next }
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

    private func layer(_ plot: Trend.Plot, step: CGFloat, height: CGFloat, axis: CGFloat, loss: Bool) -> some View {
        let width = min(19, step * 0.68)
        let ink = loss ? palette.loss : palette.member(artist)
        return ForEach([1.0, 0.54, 0.23], id: \.self) { opacity in
            Path { path in
                for bar in plot.bars where (bar.amount < 0) == loss && bar.opacity == opacity {
                    let h = max(2, CGFloat(Double(abs(bar.amount)) / plot.scale) * height)
                    let x = step * (CGFloat(bar.id) + 0.5) - width / 2
                    let y = bar.amount == 0 ? axis - 1 : (loss ? axis : axis - h)
                    let radius = min(5, min(width, h) / 2)
                    path.addRoundedRect(in: CGRect(x: x, y: y, width: width, height: h),
                                        cornerSize: CGSize(width: radius, height: radius))
                }
            }
            .fill(ink.opacity(opacity))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
