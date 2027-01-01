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
    /// Keep the headline and VoiceOver verbatim. On a schedule card the
    /// byline is already visible, so remove only a matching publisher credit.
    var listTitle: String {
        guard kind.scheduled, !title.isEmpty else { return headline }
        var label = title
        if label.last == "】", let start = label.lastIndex(of: "【"), start != label.startIndex {
            let suffix = label[label.index(after: start)..<label.index(before: label.endIndex)]
                .trimmingCharacters(in: .whitespaces)
            if suffix == byline || suffix == byline + "/ホロライブ" || suffix == "ホロライブ/" + byline {
                let body = label[..<start].trimmingCharacters(in: .whitespaces)
                if !body.isEmpty { label = body }
            }
        }
        guard label.first == "【", let end = label.firstIndex(of: "】") else { return label }
        let topic = label[label.index(after: label.startIndex)..<end].trimmingCharacters(in: .whitespaces)
        let detail = label[label.index(after: end)...].trimmingCharacters(in: .whitespaces)
        if topic.isEmpty || detail.isEmpty || topic.count > 17 { return label }
        return topic + " · " + detail
    }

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
            && artistIDs.count <= 80 && Set(artistIDs).count == artistIDs.count
            && artistIDs.allSatisfy { Library.byID[$0] != nil }
            && (kind != .clip || (!credit.isEmpty && articleURL != nil))
            && (origin.isEmpty || originalURL != nil) && (cover.isEmpty || artwork != nil)
    }

    func matches(_ term: String, artists: Set<String>, foldingCase: Bool) -> Bool {
        if term.isEmpty || !artists.isDisjoint(with: artistIDs) || kind.label.lowercased().contains(term) { return true }
        if !foldingCase {
            return title.contains(term) || byline.contains(term) || credit.contains(term)
        }
        return title.lowercased().contains(term) || byline.lowercased().contains(term)
            || credit.lowercased().contains(term)
    }

    static func unique(_ items: [Program]) -> [Program] {
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }
    }

    static func upcoming(_ a: Program, _ b: Program) -> Bool {
        if a.stamp == b.stamp { return a.id < b.id }
        return (a.stamp ?? Int64.max) < (b.stamp ?? Int64.max)
    }

    static func newest(_ a: Program, _ b: Program) -> Bool {
        if a.stamp == b.stamp { return a.id < b.id }
        return (a.stamp ?? 0) > (b.stamp ?? 0)
    }
}

/// A schedule entry is an observation, never a timer that starts a broadcast.
/// The preview has no live clock. Saved programs absent from the latest
/// schedule keep their original dates but cannot borrow its freshness.
struct AirTime {
    var observed: Int64 = 0
    var now: Int64?

    var current: Bool {
        GuideRefresh.fresh(observed, at: now, ttl: GuideRefresh.scheduleTTL)
    }

    func badge(_ item: Program) -> String {
        switch item.kind {
        case .live:
            return current ? "正在直播" : item.kind.label
        case .planned:
            guard let now, let start = item.stamp else { return "预告快照" }
            if start <= now { return "原定开播" }
            return current ? "直播预告" : "预告快照"
        default:
            return item.kind.label
        }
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

    static func read(_ text: String, at stamp: Int64) -> Bulletin {
        let rows = text.utf8.split(separator: 10).compactMap { line -> Program? in
            let f = line.split(separator: 124, omittingEmptySubsequences: false).map { String(decoding: $0, as: UTF8.self) }
            guard f.count == 10, let kind = Program.Kind(rawValue: f[0]) else { return nil }
            let item = Program(kind: kind, key: f[1], stamp: Int64(f[2]),
                               artistIDs: f[3].split(separator: ",").map(String.init),
                               byline: f[4], title: f[5], credit: f[6], article: f[7], origin: f[8], cover: f[9])
            return item.valid ? item : nil
        }
        return Bulletin(schedule: rows.filter { $0.kind.scheduled }, clips: rows.filter { $0.kind == .clip },
                        releases: rows.filter { $0.kind == .release }, scheduleAt: stamp,
                        clipsAt: stamp, releasesAt: stamp,
                        videos: rows.filter { $0.kind.isMV }, singing: rows.filter { $0.kind == .karaoke },
                        videosAt: stamp, singingAt: stamp)
    }

    static let bundled = read(FeedSeed.rows, at: FeedSeed.collected)
    static let latest = read(FeedSeed.latestRows, at: FeedSeed.latestAt)

    static let offline: Bulletin = {
        var result = latest
        let older = bundled
        guard !result.schedule.isEmpty, !result.clips.isEmpty, !result.releases.isEmpty else { return older }
        // Only confirmed past episodes carry forward. An old live flag or a
        // scheduled time never proves what happened after the observation.
        result.schedule = Program.unique(result.schedule + older.schedule.filter { $0.kind == .archive })
        result.clips = Program.unique(result.clips + older.clips)
        result.releases = Program.unique(result.releases + older.releases)
        return result
    }()

    /// A partial refresh must not date a shelf using an unrelated source.
    func timestamp(for section: Guide.Filter) -> Int64 {
        switch section {
        case .clip: return clipsAt
        case .release: return releasesAt
        case .karaoke: return singingAt
        case .mv, .cover, .original: return videosAt
        case .discover: return min(videosAt, singingAt)
        default: return scheduleAt
        }
    }

    /// "Updated" and the retry clock follow the same source. An MV can
    /// still be current when a live badge has already expired.
    func isCurrent(_ section: Guide.Filter, at now: Int64?) -> Bool {
        let ttl: Int64
        switch section {
        case .clip: ttl = GuideRefresh.clipsTTL
        case .release: ttl = GuideRefresh.releasesTTL
        case .discover, .mv, .original, .cover, .karaoke: ttl = GuideRefresh.songsTTL
        default: ttl = GuideRefresh.scheduleTTL
        }
        if section == .discover {
            return isCurrent(.mv, at: now) && isCurrent(.karaoke, at: now)
        }
        return GuideRefresh.fresh(timestamp(for: section), at: now, ttl: ttl)
    }

    static let names: [String: String] = {
        var table = [String: String]()
        for artist in Library.people {
            for name in [artist.name, artist.alias] where !name.isEmpty { table[name.lowercased()] = artist.id }
        }
        for row in (FeedSeed.aliases + "\n" + FeedSeed.additionalAliases).split(separator: "\n") {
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
        static let following: [Filter] = [.home, .live, .planned, .clip, .mv, .karaoke, .archive, .release]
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
    private(set) var revision = 0

    mutating func load(_ source: Bulletin, archive: Archive? = nil) {
        revision += 1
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
            catalogue = Array(videos.values)
        }
        // Group in display order once. A verified work can also be listed on
        // the schedule. Keep it in both categories but show one search result.
        var sorted = [Filter: [Program]]()
        for item in Program.unique(source.schedule) {
            switch item.kind {
            case .live: sorted[.live, default: []].append(item)
            case .planned: sorted[.planned, default: []].append(item)
            case .archive: sorted[.archive, default: []].append(item)
            default: break
            }
        }
        sorted[.live]?.sort(by: Program.newest)
        sorted[.planned]?.sort(by: Program.upcoming)
        sorted[.archive]?.sort(by: Program.newest)
        var recent = catalogue
        if !source.videos.isEmpty || !source.singing.isEmpty {
            // The complete catalogue carries individual collaboration credits.
            recent = Program.unique(catalogue + source.videos + source.singing)
        }
        let workIDs = Set(recent.map(\.id))
        recent += source.clips + source.releases
        recent += (sorted[.archive] ?? []).filter { !workIDs.contains($0.id) }
        recent.sort(by: Program.newest)
        var workRows = [Program]()
        var listing = (sorted[.live] ?? []) + (sorted[.planned] ?? [])
        var seen = Set(listing.map(\.id))
        for row in recent {
            let first = seen.insert(row.id).inserted
            if first { listing.append(row) }
            guard first || row.kind.isWork else { continue }
            if row.kind.isWork { workRows.append(row) }
            if row.kind.isMV { sorted[.mv, default: []].append(row) }
            switch row.kind {
            case .clip: sorted[.clip, default: []].append(row)
            case .karaoke: sorted[.karaoke, default: []].append(row)
            case .original: sorted[.original, default: []].append(row)
            case .cover: sorted[.cover, default: []].append(row)
            case .release: sorted[.release, default: []].append(row)
            default: break
            }
        }
        works = workRows
        groups = sorted
        all = listing
    }

    func items(_ filter: Filter) -> [Program] { groups[filter] ?? [] }

    /// The all tab lists an overlapping stream and performance just once.
    /// A single category still exposes the original source and its own date.
    func followed(_ channels: Set<String>, in scope: Filter) -> [Program] {
        guard !channels.isEmpty else { return [] }
        let rows = scope == .home ? all : items(scope)
        return rows.filter { !channels.isDisjoint(with: $0.artistIDs) }
    }

    func scopes(for channels: Set<String>, keeping selected: Filter) -> [Filter] {
        guard !channels.isEmpty else { return [] }
        return Filter.following.filter { scope in
            scope == .home || scope == selected ||
                items(scope).contains { !channels.isDisjoint(with: $0.artistIDs) }
        }
    }

    func airTime(for item: Program, now: Int64?) -> AirTime {
        guard item.kind == .live || item.kind == .planned else { return AirTime() }
        let listed = items(item.kind == .live ? .live : .planned).contains { $0.id == item.id && $0.stamp == item.stamp }
        return AirTime(observed: listed ? feed.scheduleAt : 0, now: now)
    }

    /// Same priority as Now's home tab. A followed upcoming show can lead
    /// while other live channels remain accessible in their own section.
    func feature(music: Bool, following: Set<String>) -> Program? {
        let order: [Filter] = music ? [.mv, .karaoke, .release] : [.live, .planned, .clip, .archive]
        if !following.isEmpty {
            let preferred: [Filter] = music ? [.mv, .karaoke] : [.live, .planned]
            for filter in preferred {
                if let item = items(filter).first(where: { !following.isDisjoint(with: $0.artistIDs) }) {
                    return item
                }
            }
        }
        for filter in order {
            if let item = items(filter).first { return item }
        }
        return nil
    }

    func recommendations(after lead: Program) -> [Program] {
        [lead] + items(.mv).lazy.filter { $0.id != lead.id }.prefix(2)
    }

    /// Show the next followed broadcast under a followed live lead.
    /// The complete schedule keeps its original chronological order.
    func shelfItems(_ section: Filter, following: Set<String>) -> [Program] {
        let rows = items(section)
        guard section == .planned, !following.isEmpty,
              let first = rows.first(where: { !following.isDisjoint(with: $0.artistIDs) }),
              first.id != rows.first?.id else { return rows }
        return [first] + rows.filter { $0.id != first.id }
    }

    func shelves(music: Bool, lead: Program) -> [Filter] {
        let order: [Filter] = music ? [.karaoke, .original, .cover, .release] : [.live, .clip, .planned, .archive]
        return order.filter { section in
            let rows = items(section)
            if !music && rows.first?.kind == lead.kind { return false }
            return rows.contains { $0.id != lead.id }
        }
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

    private func indexedSearch(_ input: String) -> [Program]? {
        if input.isEmpty { return all }
        // Video IDs are case-sensitive. Letters such as "so" also appear
        // in unrelated IDs and must not outrank real title or artist hits.
        if (Identifier.isVideo(input) || input.allSatisfy(\.isNumber)),
           let item = all.first(where: { $0.key == input }) { return [item] }
        // Exact category queries use the section index. A recording that is
        // both a singing performance and a replay is discoverable either way.
        switch input.lowercased() {
        case "直播", "直播中", "正在直播", "live": return items(.live)
        case "直播预告", "预告", "未开播", "即将开播", "待播": return items(.planned)
        case "烤肉", "切片", "字幕", "clip", "clips": return items(.clip)
        case "回放", "往期", "直播回放", "archive": return items(.archive)
        case "原创", "原创曲", "original": return items(.original)
        case "翻唱", "cover": return items(.cover)
        case "歌回", "歌会", "歌会回", "歌枠", "karaoke": return items(.karaoke)
        case "mv": return items(.mv)
        case "发行", "音乐发行": return items(.release)
        default: return nil
        }
    }

    /// Build the alias sets once per query. Both the synchronous tests and
    /// cooperative UI search walk the same rows in the same order.
    private struct Matches {
        private let term: String
        private let foldingCase: Bool
        private var people = Set<String>()
        private var preferred = Set<String>()
        private var direct = [Program]()
        private var other = [Program]()

        init(_ term: String) {
            self.term = term
            foldingCase = term.utf8.contains { (97...122).contains($0) }
            // A whole alias word ranks Tokino Sora above Sorashina Sopia
            // for "sora", without losing other names or mentions.
            for (name, id) in Bulletin.names where name.contains(term) {
                people.insert(id)
                if name == term || name.split(whereSeparator: { $0 == " " || $0 == "-" }).contains(where: { $0 == term }) {
                    preferred.insert(id)
                }
            }
        }

        mutating func include(_ rows: ArraySlice<Program>) {
            for row in rows where row.matches(term, artists: people, foldingCase: foldingCase) {
                if !preferred.isDisjoint(with: row.artistIDs) { direct.append(row) }
                else { other.append(row) }
            }
        }

        var results: [Program] { direct + other }
    }

    func search(_ input: String) -> [Program] {
        let term = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if let ready = indexedSearch(term) { return ready }
        var matches = Matches(term.lowercased())
        matches.include(all[...])
        return matches.results
    }

    func searchInBatches(_ input: String) async throws -> [Program] {
        try Task.checkCancellation()
        let term = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if let ready = indexedSearch(term) { return ready }
        var matches = Matches(term.lowercased())
        for start in stride(from: 0, to: all.count, by: 64) {
            try await Task.sleep(nanoseconds: 2_000_000)
            try Task.checkCancellation()
            matches.include(all[start..<min(start + 64, all.count)])
        }
        return matches.results
    }

    func saved(_ pins: [Program]) -> [Program] {
        guard !pins.isEmpty else { return [] }
        // Resolve inside the original surface. A singing stream may carry
        // the same YouTube ID as an episode with a precise schedule time.
        return pins.map { item in
            let candidates: [Program]
            if item.kind.scheduled {
                if let listing = feed.schedule.first(where: { $0.id == item.id }) { return listing }
                // An announced premiere may later appear only in Music.
                // Resolve the exact video, never a similarly named cover.
                guard item.kind != .archive else { return item }
                candidates = works
            } else if item.kind.isWork { candidates = works }
            else if item.kind == .release { candidates = feed.releases }
            else { candidates = feed.clips }
            return candidates.first { $0.id == item.id } ?? item
        }
    }
}

struct BrowseState {
    var filter: Guide.Filter
    var page = 0
    var section = 0
    var term = ""
}
