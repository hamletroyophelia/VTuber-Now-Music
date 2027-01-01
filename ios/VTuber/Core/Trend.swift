import Foundation

struct Point: Equatable, Identifiable {
    let day: Day
    let total: Count
    var id: Day { day }
}

struct Trend: Equatable {
    let points: [Point]

    init(_ series: Series, through end: Day?, recent: Bool) {
        let last = end ?? series.keys.max() ?? 0
        points = series.compactMap { date, sample -> Point? in
            guard date <= last && (!recent || date >= last - 30) else { return nil }
            return Point(day: date, total: sample.value)
        }.sorted { $0.day < $1.day }
    }

    /// Keep unexpected drops in cumulative counters visible. A missing date
    /// has no point, so it can never introduce a fabricated fall to zero.
    func hasReportedDrop(_ metric: Metric) -> Bool {
        guard metric == .views || metric == .originals else { return false }
        return zip(points, points.dropFirst()).contains { $0.total > $1.total }
    }

    var span: Int { (points.last?.day ?? 0) - (points.first?.day ?? 0) + 1 }
    var slots: Int { min(36, span) }

    private func bucket(_ day: Day) -> Int {
        (day - (points.first?.day ?? day)) * slots / span
    }

    /// Paint and hit-test in the same elapsed-day coordinate system. Equal
    /// distances prefer the later observation, matching trend.tsx.
    func nearest(to fraction: Double) -> Day? {
        guard fraction.isFinite else { return nil }
        let target = min(slots - 1, Int(min(1, max(0, fraction)) * Double(slots)))
        var gap = Int.max
        var result: Day?
        for point in points {
            let distance = abs(bucket(point.day) - target)
            if distance <= gap { gap = distance; result = point.day }
        }
        return result
    }

    struct Bar: Identifiable {
        let id: Int
        let day: Day
        let amount: Count
        let opacity: Double
    }

    struct Plot {
        let bars: [Bar]
        let high: Count
        let low: Count
        var scale: Double { Double(max(1, high - low)) }
        var axis: Double { high == low ? 0.5 : Double(high) / scale }
    }

    func plot(selected: Day, relative: Bool) -> Plot {
        var values = [Int: Bar]()
        let base = relative ? points.first?.total ?? 0 : 0
        var top: Count = 0, bottom: Count = 0
        for point in points {
            let slot = bucket(point.day)
            let amount = point.total - base
            top = max(top, amount)
            bottom = min(bottom, amount)
            if values[slot]?.day != selected {
                values[slot] = Bar(id: slot, day: point.day, amount: amount,
                                   opacity: point.day == selected ? 1 : (point.day > selected ? 0.23 : 0.54))
            }
        }
        return Plot(bars: values.values.sorted { $0.id < $1.id }, high: top, low: bottom)
    }
}

enum Format {
    static func compact(_ value: Count, signed: Bool = false) -> String {
        let n = abs(value)
        let sign = value < 0 ? "−" : (signed && value > 0 ? "+" : "")
        let unit: Count = n >= 100_000_000 ? 100_000_000 : (n >= 10_000 ? 10_000 : 1)
        if unit == 1 { return sign + String(n) }
        let scaled = (n * 100 + unit / 2) / unit
        let tail = scaled % 100
        let decimals = tail == 0 ? "" : tail % 10 == 0 ? ".\(tail / 10)" : (tail < 10 ? ".0\(tail)" : ".\(tail)")
        return sign + String(scaled / 100) + decimals + (unit == 10_000 ? " 万" : " 亿")
    }

    static func full(_ value: Count) -> String {
        let s = String(abs(value))
        var out = value < 0 ? "−" : ""
        for (i, c) in s.enumerated() {
            if i > 0 && (s.count - i) % 3 == 0 { out.append(",") }
            out.append(c)
        }
        return out
    }

    static func rank(_ number: Int) -> String { (number < 10 ? "0" : "") + String(number) }
}
