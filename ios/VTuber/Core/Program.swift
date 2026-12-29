import Foundation

/// Everything here is metadata. A video points to the official watch page.
/// A translated clip has its own identity, distinct from the original stream.
struct Program: Identifiable, Codable, Equatable {
    enum Kind: String, Codable {
        case live, planned, clip, archive, original, cover, karaoke, mv, release

        var label: String {
            switch self {
            case .live: return "采集时在播"
            case .planned: return "预告"
            case .clip: return "中文烤肉"
            case .archive: return "往期节目"
            case .original: return "原创 MV"
            case .cover: return "翻唱 MV"
            case .karaoke: return "歌回"
            case .mv: return "MV"
            case .release: return "音乐发行"
            }
        }
        var isMV: Bool { self == .mv || self == .original || self == .cover }
        var isWork: Bool { isMV || self == .karaoke }
        var isMusic: Bool { isWork || self == .release }
        var scheduled: Bool { self == .live || self == .planned || self == .archive }
    }

    let kind: Kind
    let key: String
    /// Unix seconds for scheduled programs and RSS. For music, only the
    /// publication day may be known. Never present an invented release time.
    let stamp: Int64?
    var artistIDs: [String]
    var byline: String
    var title: String
    var credit = ""
    var article = ""
    var origin = ""
    var cover = ""
    var id: String { kind == .release ? "release:" + key : key }
    var headline: String { title.isEmpty ? byline + " · 直播日程" : title }
    var artists: [Artist] { artistIDs.compactMap { Library.byID[$0] } }

    /// Reconnect older local saves to newly verified creators. A title or
    /// translator may mention other people, so only use the credit field.
    func restoringCredits() -> Program {
        guard kind.scheduled || kind == .clip else { return self }
        let names = byline.split(separator: "、").map(String.init)
        guard names.count > artistIDs.count else { return self }
        let ids = Bulletin.channels(names)
        guard ids.count > artistIDs.count, ids.count <= 80,
              Set(artistIDs).isSubset(of: ids) else { return self }
        var result = self
        result.artistIDs = ids
        return result
    }
    var date: String {
        guard let stamp, Self.safe(stamp) else { return "日期未公布" }
        return kind.isWork ? UTC.iso(Int(stamp / 86_400)) : Self.time(stamp, clock: kind.scheduled || kind == .clip)
    }
    var dateShort: String { date.hasPrefix("20") ? String(date.dropFirst(5)) : date }

    static func safe(_ value: Int64) -> Bool { (946_684_800...4_102_444_799).contains(value) }
    static func time(_ seconds: Int64, clock: Bool = true) -> String {
        guard safe(seconds) else { return "—" }
        let local = seconds + 8 * 3600
        let day = UTC.iso(Int(local / 86_400))
        return clock ? day + " " + Format.rank(Int(local / 3600 % 24)) + ":" + Format.rank(Int(local / 60 % 60)) : day
    }

    private static func code(_ value: String) -> Bool {
        (1...14).contains(value.utf8.count) && value.utf8.allSatisfy { (48...57).contains($0) }
    }
    static func watch(_ id: String) -> URL? {
        Identifier.isVideo(id) ? URL(string: "https://www.youtube.com/watch?v=" + id) : nil
    }
    var destination: URL? {
        if kind != .release { return Self.watch(key) }
        guard Self.code(key) else { return nil }
        return URL(string: "https://hololive.hololivepro.com/en/music/\(key)/")
    }
    var originalURL: URL? { kind == .clip && key != origin ? Self.watch(origin) : nil }
    var articleURL: URL? {
        guard kind == .clip, Self.code(article) else { return nil }
        return URL(string: "https://holo-clips.com/archives/" + article)
    }
    var artwork: URL? {
        if kind != .release {
            guard Identifier.isVideo(key) else { return nil }
            return URL(string: "https://i.ytimg.com/vi/\(key)/mqdefault.jpg")
        }
        guard cover.hasPrefix("uploads/"), cover.utf8.count <= 220, !cover.contains(".."),
              cover.utf8.allSatisfy({ (65...90).contains($0) || (97...122).contains($0) ||
                  (48...57).contains($0) || [45,46,47,95].contains($0) }) else { return nil }
        return URL(string: "https://hololive.hololivepro.com/wp-content/" + cover)
    }
    var valid: Bool {
        (kind == .release ? Self.code(key) : Identifier.isVideo(key)) && (stamp.map(Self.safe) ?? kind.isWork)
            && (!title.isEmpty || kind.scheduled) && title.count <= 400 && !title.hasPrefix("動画を見る")
            && !byline.isEmpty && byline.count <= 320 && credit.count <= 160
            && artistIDs.count <= 80 && artistIDs.allSatisfy { Library.byID[$0] != nil }
            && (kind != .clip || (!credit.isEmpty && articleURL != nil))
            && (origin.isEmpty || originalURL != nil) && (cover.isEmpty || artwork != nil)
    }

    func matches(_ term: String, artists: Set<String>) -> Bool {
        if term.isEmpty || !artists.isDisjoint(with: artistIDs) || kind.label.contains(term) { return true }
        if kind == .karaoke && ["歌会", "歌枠", "karaoke"].contains(term) { return true }
        if !term.utf8.contains(where: { (97...122).contains($0) }) {
            return title.contains(term) || byline.contains(term) || credit.contains(term) || key.contains(term)
        }
        return title.lowercased().contains(term) || byline.lowercased().contains(term)
            || credit.lowercased().contains(term) || key.lowercased().contains(term)
    }

    static func unique(_ items: [Program]) -> [Program] {
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }
    }

    static func newest(_ a: Program, _ b: Program) -> Bool {
        if a.stamp == b.stamp { return a.id < b.id }
        return (a.stamp ?? 0) > (b.stamp ?? 0)
    }
}

struct Bulletin: Codable, Equatable {
    var schedule: [Program]
    var clips: [Program]
    var releases: [Program]
    var scheduleAt: Int64
    var clipsAt: Int64
    var releasesAt: Int64
    var videos = [Program]()
    var singing = [Program]()
    var videosAt: Int64 = FeedSeed.collected
    var singingAt: Int64 = FeedSeed.collected

    static let bundled: Bulletin = {
        let rows = FeedSeed.rows.split(separator: "\n").compactMap { line -> Program? in
            let f = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard f.count == 10, let kind = Program.Kind(rawValue: f[0]) else { return nil }
            let item = Program(kind: kind, key: f[1], stamp: Int64(f[2]),
                               artistIDs: f[3].split(separator: ",").map(String.init),
                               byline: f[4], title: f[5], credit: f[6], article: f[7], origin: f[8], cover: f[9])
            return item.valid ? item : nil
        }
        return Bulletin(schedule: rows.filter { $0.kind.scheduled }, clips: rows.filter { $0.kind == .clip },
                        releases: rows.filter { $0.kind == .release }, scheduleAt: FeedSeed.collected,
                        clipsAt: FeedSeed.collected, releasesAt: FeedSeed.collected)
    }()

    static let names: [String: String] = {
        var table = [String: String]()
        for artist in Library.people {
            for name in [artist.name, artist.alias] where !name.isEmpty { table[name.lowercased()] = artist.id }
        }
        for row in FeedSeed.aliases.split(separator: "\n") {
            let f = row.split(separator: "|").map(String.init)
            if f.count == 2, Library.byID[f[1]] != nil { table[f[0].lowercased()] = f[1] }
        }
        return table
    }()
    static func channels(_ names: [String]) -> [String] {
        var seen = Set<String>()
        return names.compactMap { Self.names[$0.lowercased()] }.filter { seen.insert($0).inserted }
    }
}

/// Rankings and observation coverage never affect inclusion or order.
struct Guide {
    enum Filter: String, Hashable, Identifiable {
        case home = "首页", live = "直播", planned = "预告", clip = "烤肉", archive = "往期"
        case discover = "精选", mv = "MV", original = "原创", cover = "翻唱", karaoke = "歌回", release = "发行"
        var id: String { rawValue }
        static let now: [Filter] = [.home, .live, .planned, .clip, .archive]
        static let music: [Filter] = [.discover, .mv, .original, .cover, .karaoke, .release]
        var mixed: Bool { self == .home || self == .discover }
        var section: String {
            switch self {
            case .clip: return "中文烤肉"
            case .planned: return "直播预告"
            case .archive: return "往期节目"
            case .live: return "直播现场"
            case .mv: return "最新 MV"
            case .karaoke: return "歌回现场"
            case .cover: return "翻唱精选"
            case .original: return "原创曲"
            case .release: return "音乐发行"
            default: return rawValue
            }
        }
    }
    var feed = Bulletin(schedule: [], clips: [], releases: [], scheduleAt: 0, clipsAt: 0, releasesAt: 0)
    private var catalogue = [Program]()
    private(set) var works = [Program]()
    private(set) var groups = [Filter: [Program]]()
    private(set) var all = [Program]()

    mutating func load(_ source: Bulletin, archive: Archive? = nil) {
        feed = source
        if let archive {
            var videos = [String: Program]()
            for person in Library.people {
                for song in archive.catalogues[person.id] ?? [] {
                    if var existing = videos[song.id] {
                        if !existing.artistIDs.contains(person.id) {
                            existing.artistIDs.append(person.id)
                            existing.byline += "、" + person.name
                            videos[song.id] = existing
                        }
                        continue
                    }
                    let kind: Program.Kind
                    switch song.kind {
                    case .original: kind = .original
                    case .cover: kind = .cover
                    case .karaoke: kind = .karaoke
                    case .unknown: kind = .mv
                    }
                    guard !song.title.hasPrefix("動画を見る"), !song.title.isEmpty else { continue }
                    videos[song.id] = Program(kind: kind, key: song.id, stamp: song.day.map { Int64($0) * 86_400 },
                                              artistIDs: [person.id], byline: person.name, title: song.title)
                }
            }
            catalogue = videos.values.sorted(by: Program.newest)
        }
        // A full artist catalogue has more credits than a compact discovery row.
        works = source.videos.isEmpty && source.singing.isEmpty ? catalogue :
            Program.unique(catalogue + source.videos + source.singing).sorted(by: Program.newest)
        var sorted = [Filter: [Program]]()
        for row in source.schedule + source.clips + source.releases + works {
            let filter: Filter
            switch row.kind {
            case .live: filter = .live
            case .planned: filter = .planned
            case .clip: filter = .clip
            case .archive: filter = .archive
            case .karaoke: filter = .karaoke
            case .original: filter = .original
            case .cover: filter = .cover
            case .mv: filter = .mv
            case .release: filter = .release
            }
            sorted[filter, default: []].append(row)
            if row.kind.isMV && filter != .mv { sorted[.mv, default: []].append(row) }
        }
        for (key, rows) in sorted {
            let list = rows.sorted(by: Program.newest)
            sorted[key] = Program.unique(key == .planned ? Array(list.reversed()) : list)
        }
        groups = sorted
        let recent = (source.clips + source.releases + source.schedule.filter { $0.kind == .archive } + works)
            .sorted(by: Program.newest)
        all = Program.unique(items(.live) + items(.planned) + recent)
    }

    func items(_ filter: Filter) -> [Program] { groups[filter] ?? [] }
    func highlights(music: Bool) -> [Filter] {
        let order: [Filter] = music ? [.mv, .karaoke, .original, .cover, .release] : [.live, .clip, .planned, .archive]
        return order.filter { !items($0).isEmpty }
    }
    func catalogue(for id: String, archive: Archive) -> [Song] {
        var seen = Set<String>()
        var list = (archive.catalogues[id] ?? []).filter { seen.insert($0.id).inserted }
        for item in feed.videos + feed.singing where item.artistIDs.contains(id) && seen.insert(item.key).inserted {
            guard let kind = Song.Kind(rawValue: item.kind.rawValue) else { continue }
            list.append(Song(id: item.key, title: item.title, kind: kind,
                             day: item.stamp.map { Int($0 / 86_400) }, views: nil))
        }
        return list.sorted { ($0.day ?? 0) > ($1.day ?? 0) }
    }

    func search(_ input: String) -> [Program] {
        let term = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !term.isEmpty else { return all }
        let people = Set(Bulletin.names.compactMap { $0.key.contains(term) ? $0.value : nil })
        return all.filter { $0.matches(term, artists: people) }
    }
    func saved(_ pins: [Program]) -> [Program] {
        let latest = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        return pins.map { latest[$0.id] ?? $0 }
    }
}

struct BrowseState {
    var filter: Guide.Filter
    var page = 0
    var section = 0
    var term = ""
}
