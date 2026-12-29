import Foundation

/// Integer UTC days like Scripting's floor(timestamp / 86400000).
/// A count may exceed the 32-bit Int range of the Cloud preview.
typealias Day = Int
typealias Count = Int64
typealias Series = [Day: Reading]
typealias ChannelSeries = [String: Series]

enum UTC {
    static var today: Day { Int(floor(Date().timeIntervalSince1970 / 86_400)) }

    private static let calendar: Calendar = {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }()

    static func day(_ text: String) -> Day? {
        let bytes = Array(text.utf8)
        guard bytes.count == 10, bytes[4] == 45, bytes[7] == 45 else { return nil }
        var y = 0, m = 0, d = 0
        for i in bytes.indices where i != 4 && i != 7 {
            guard (48...57).contains(bytes[i]) else { return nil }
            let digit = Int(bytes[i] - 48)
            if i < 4 { y = y * 10 + digit }
            else if i < 7 { m = m * 10 + digit }
            else { d = d * 10 + digit }
        }
        guard (1970...9999).contains(y), (1...12).contains(m), d > 0 else { return nil }
        let leap = y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)
        let before = [0,31,59,90,120,151,181,212,243,273,304,334,365]
        guard d <= before[m] - before[m-1] + (leap && m == 2 ? 1 : 0) else { return nil }
        let n = y - 1
        let leapDays = n / 4 - n / 100 + n / 400 - 477
        return (y - 1970) * 365 + leapDays + before[m-1] + (m > 2 && leap ? 1 : 0) + d - 1
    }

    static func iso(_ day: Day) -> String {
        let date = Date(timeIntervalSince1970: Double(day) * 86_400)
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

enum Metric: String, CaseIterable, Codable, Hashable, Identifiable {
    case subscribers = "subs"
    case views, listeners, originals, followers

    var id: String { rawValue }
    var isNow: Bool { self == .subscribers || self == .views }
    var label: String {
        switch self {
        case .subscribers: return "订阅数"
        case .views: return "视频播放数"
        case .listeners: return "每月听众"
        case .originals: return "原创曲播放数"
        case .followers: return "关注者"
        }
    }
    var source: String {
        switch self {
        case .subscribers, .views: return "DigitalCreators"
        case .listeners, .followers: return "Spotify · holo-spotify-stats"
        case .originals: return "Chart Log · 含合作"
        }
    }
}

struct Artist: Identifiable, Hashable {
    let id: String
    let name: String
    let alias: String
    let official: String
    let chart: String
    let spotify: String
    let color: String
    let avatar: String

    func matches(_ query: String) -> Bool {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if term.isEmpty { return true }
        let flat = term.filter { $0.isLetter || $0.isNumber }
        return [name, alias, official, chart].contains { value in
            let normalized = value.lowercased()
            return normalized.contains(term) || (!flat.isEmpty && normalized.filter { $0.isLetter || $0.isNumber }.contains(flat))
        }
    }

    /// The original two boards use channel IDs and profile URLs respectively.
    func orderKey(_ metric: Metric) -> String { metric.isNow ? id : official }
}

enum Category: String, CaseIterable, Identifiable {
    case original = "原创曲", cover = "翻唱", karaoke = "歌回", all = "全部"
    var id: String { rawValue }
    func includes(_ song: Song) -> Bool { self == .all || rawValue == song.kind.label }
}

struct Song: Codable, Identifiable, Equatable {
    enum Kind: String, Codable {
        case original, cover, karaoke, unknown
        var label: String {
            switch self {
            case .original: return "原创曲"
            case .cover: return "翻唱"
            case .karaoke: return "歌回"
            case .unknown: return "未分类"
            }
        }
    }
    let id: String
    let title: String
    let kind: Kind
    let day: Day?
    let views: Count?

    var youtube: URL? {
        guard Identifier.isVideo(id) else { return nil }
        return URL(string: "https://www.youtube.com/watch?v=\(id)")
    }
}

enum Identifier {
    static func isID(_ text: String, length: Int) -> Bool {
        text.utf8.count == length && text.utf8.allSatisfy {
            (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == 95 || $0 == 45
        }
    }
    static func isChannel(_ text: String) -> Bool { text.hasPrefix("UC") && isID(text, length: 24) }
    static func isVideo(_ text: String) -> Bool { isID(text, length: 11) }
    static func isSlug(_ text: String) -> Bool {
        !text.isEmpty && text.utf8.count <= 96 && text.utf8.allSatisfy {
            (48...57).contains($0) || (97...122).contains($0) || $0 == 45
        }
    }
}

struct Reading: Codable, Equatable {
    static let limit: Count = 9_007_199_254_740_991
    let value: Count
    /// Only a verified 30-day change published alongside this very end total.
    let monthly: Count?
    let reportedTotal: Count?

    init(_ value: Count, monthly: Count? = nil, reportedTotal: Count? = nil) {
        self.value = value
        let end = reportedTotal ?? value
        if let monthly, (0...Self.limit).contains(end), (-Self.limit...end).contains(monthly) {
            self.monthly = monthly
            self.reportedTotal = end
        } else {
            self.monthly = nil
            self.reportedTotal = nil
        }
    }

    var valid: Bool {
        guard (0...Self.limit).contains(value) else { return false }
        guard let monthly, let reportedTotal else { return monthly == nil && reportedTotal == nil }
        return (0...Self.limit).contains(reportedTotal) && (-Self.limit...reportedTotal).contains(monthly)
    }
}

struct Archive: Codable, Equatable {
    private(set) var records: [String: ChannelSeries] = [:]
    var catalogues: [String: [Song]] = [:]
    var checked: [String: TimeInterval] = [:]

    func table(_ metric: Metric) -> ChannelSeries { records[metric.rawValue] ?? [:] }

    func series(_ id: String, _ metric: Metric) -> Series {
        records[metric.rawValue]?[id] ?? [:]
    }

    /// A partial response can add or correct one metric without replacing its siblings.
    mutating func merge(_ points: Series, id: String, metric: Metric) {
        guard !points.isEmpty else { return }
        records[metric.rawValue, default: [:]][id, default: [:]].merge(points) { old, new in
            // A later same-day observation may differ from the published
            // end total. Preserve the report as a pair for the 30-day board.
            if new.monthly == nil, let delta = old.monthly {
                return Reading(new.value, monthly: delta, reportedTotal: old.reportedTotal)
            }
            return new
        }
    }

    mutating func merge(_ other: Archive) {
        for field in Metric.allCases {
            for (id, values) in other.table(field) { merge(values, id: id, metric: field) }
        }
        for (id, songs) in other.catalogues where !songs.isEmpty { catalogues[id] = songs }
        // Refreshes are serialized. The incoming successful check supersedes
        // a clock that was set ahead. Unchecked metrics retain their own TTL.
        checked.merge(other.checked) { _, incoming in incoming }
    }

    func isFresh(_ key: String, at time: TimeInterval, ttl: TimeInterval) -> Bool {
        guard let stamp = checked[key], stamp > 0 else { return false }
        return stamp <= time && time - stamp < ttl
    }

    func available(for id: String) -> [Metric] {
        Metric.allCases.filter { !series(id, $0).isEmpty }
    }
}
