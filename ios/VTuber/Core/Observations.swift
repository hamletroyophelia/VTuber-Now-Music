import Foundation

/// Integer UTC days like Scripting's floor(timestamp / 86400000).
/// A count may exceed the 32-bit Int range of the Cloud preview.
typealias Day = Int
typealias Count = Int64
typealias Series = [Day: Reading]
typealias ChannelSeries = [String: Series]

enum UTC {
    static var today: Day { Int(floor(Date().timeIntervalSince1970 / 86_400)) }

    private static let before = [0,31,59,90,120,151,181,212,243,273,304,334,365]

    private static func leap(_ year: Int) -> Bool {
        year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
    }

    private static func january(_ year: Int) -> Day {
        let n = year - 1
        // The 1,969 years before the epoch contain 477 leap days.
        return (year - 1970) * 365 + n / 4 - n / 100 + n / 400 - 477
    }

    private static func offset(_ month: Int, in year: Int) -> Int {
        before[month - 1] + (month > 2 && leap(year) ? 1 : 0)
    }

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
        let start = offset(m, in: y)
        guard d <= offset(m + 1, in: y) - start else { return nil }
        return january(y) + start + d - 1
    }

    static func iso(_ day: Day) -> String {
        // A day is already UTC. Invert the same Gregorian calculation without
        // initializing a locale, time-zone database or formatter on first draw.
        guard day >= january(1), day < january(10_000) else { return "—" }
        var year = 1, end = 10_000
        while end - year > 1 {
            let mid = (year + end) / 2
            if january(mid) <= day { year = mid } else { end = mid }
        }
        let ordinal = day - january(year)
        var month = 12
        while month > 1 && offset(month, in: year) > ordinal { month -= 1 }
        let number = ordinal - offset(month, in: year) + 1
        let y = String(year)
        func two(_ n: Int) -> String { n < 10 ? "0" + String(n) : String(n) }
        return String(repeating: "0", count: 4 - y.count) + y + "-" + two(month) + "-" + two(number)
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

    private mutating func mergeRecords(_ other: Archive) {
        for field in Metric.allCases {
            for (id, values) in other.table(field) { merge(values, id: id, metric: field) }
        }
    }

    /// The bundled history is a baseline. A device may already have corrections,
    /// newer observations and a refreshed catalogue by the first chart visit.
    mutating func addBundledHistory(_ history: Archive) {
        var combined = history
        combined.mergeRecords(self)
        records = combined.records
    }

    mutating func merge(_ other: Archive) {
        mergeRecords(other)
        for (id, songs) in other.catalogues where !songs.isEmpty { catalogues[id] = songs }
        // Refreshes are serialized. The incoming successful check supersedes
        // a clock that was set ahead. Unchecked metrics retain their own TTL.
        checked.merge(other.checked) { _, incoming in incoming }
    }

    /// Restore statistics independently of the visible song list. An older
    /// local catalogue can contain years of songs yet miss the latest picks.
    /// A later, complete artist refresh supersedes those picks as usual.
    mutating func restoreOverBundle(_ local: Archive, now: TimeInterval) {
        let picks = catalogues
        merge(local)
        let cutoff = TimeInterval(FeedSeed.collected)
        for (id, songs) in local.catalogues where !songs.isEmpty {
            let key = "songs." + id
            var seen = Set<String>()
            var items = songs.filter { !$0.title.hasPrefix("動画を見る") && seen.insert($0.id).inserted }
            if items.count != songs.count { checked[key] = nil }
            if now >= cutoff, (checked[key] ?? 0) < cutoff {
                for song in picks[id] ?? [] where seen.insert(song.id).inserted { items.append(song) }
            }
            catalogues[id] = items.sorted { ($0.day ?? 0) > ($1.day ?? 0) }
        }
    }

    func isFresh(_ key: String, at time: TimeInterval, ttl: TimeInterval) -> Bool {
        guard let stamp = checked[key], stamp > 0 else { return false }
        return stamp <= time && time - stamp < ttl
    }

    func available(for id: String) -> [Metric] {
        Metric.allCases.filter { !series(id, $0).isEmpty }
    }
}
