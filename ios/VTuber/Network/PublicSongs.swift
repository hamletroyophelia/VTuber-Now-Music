import Foundation

/// Chart Log pages carry both human-readable abbreviated views and an exact
/// integer counter in their public metadata. Only the latter can enter a total.
enum PublicSongs {
    struct Page {
        let tracks: [Song]
        let next: Bool
    }

    struct Catalogue {
        let tracks: [Song]
        let total: Count?
    }

    static let root = "https://vtuber.lunaety.com"
    static let maxPages = 10

    static func path(_ artist: Artist, page: Int) throws -> String {
        guard Identifier.isSlug(artist.chart), (0...maxPages).contains(page) else { throw SourceError.invalid }
        let base = "/v/\(artist.chart)/"
        return page == 0 ? base : base + (page == 1 ? "songs/" : "songs/\(page)/")
    }

    static func parse(_ html: String, artist: Artist, page: Int, today: Day) async throws -> Page {
        let path = try Self.path(artist, page: page)
        guard Markup.canonical(html) == root + path else { throw SourceError.identity }
        let payload = html.replacingOccurrences(of: #"\""#, with: "\"")
        var counters = [String: Count]()
        for match in Markup.captures(#""id":"([a-zA-Z0-9_-]{11})","initial":([0-9]+)(?=[,}])"#, payload) {
            if let n = Count(match[2]), n <= Reading.limit { counters[match[1]] = n }
        }
        var tracks = [Song]()
        let next: Bool
        if page == 0 {
            guard Identifier.isChannel(artist.id), html.contains("href=\"https://www.youtube.com/channel/\(artist.id)\"") else {
                throw SourceError.identity
            }
            tracks = karaoke(in: html, payload: payload, today: today)
            next = html.contains("href=\"\(path)songs/\"")
            if !next {
                for kind in [Song.Kind.original, .cover] {
                    let pattern = "<section id=\"\(kind.rawValue)\"[^>]*>(.*?)</section>"
                    guard let block = Markup.captures(pattern, html).first else { continue }
                    for row in Markup.captures(#"<tr\b[^>]*>(.*?)</tr>"#, block[1]) where row[1].contains("href=\"/mv/") {
                        tracks.append(try track(row[1], kind: kind, counter: counters, today: today))
                    }
                }
            }
        } else {
            let blocks = html.components(separatedBy: "data-kind=\"").dropFirst()
            guard !blocks.isEmpty else { throw SourceError.invalid }
            for (i, fragment) in blocks.enumerated() {
                // Make a long page cancellable and yield to the single-threaded
                // verification target without committing incomplete data.
                if i % 8 == 0 { try await Task.sleep(nanoseconds: 1_000_000) }
                let type = fragment.prefix { $0 != "\"" }
                let kind: Song.Kind = type == "original" ? .original : type == "cover" ? .cover : .unknown
                tracks.append(try track(fragment, kind: kind, counter: counters, today: today))
            }
            next = html.contains("href=\"/v/\(artist.chart)/songs/\(page + 1)/\"")
            if next && page >= maxPages { throw SourceError.incomplete }
        }
        return Page(tracks: tracks, next: next)
    }

    /// Never publish subtotals, silently truncate pagination, or treat a
    /// missing original counter as zero. A catalogue can still be useful.
    static func finish(_ pages: [Page]) throws -> Catalogue {
        guard let last = pages.last, !last.next, pages.dropLast().allSatisfy(\.next) else { throw SourceError.incomplete }
        var byVideo = [String: Song]()
        var order = [String]()
        for page in pages {
            for song in page.tracks {
                if let old = byVideo[song.id] {
                    guard old.kind == song.kind else { throw SourceError.invalid }
                } else { order.append(song.id) }
                byVideo[song.id] = song
            }
        }
        let list = order.compactMap { byVideo[$0] }.sorted { ($0.day ?? -1) > ($1.day ?? -1) }
        guard !list.isEmpty else { throw SourceError.unavailable }
        let originals = list.filter { $0.kind == .original }
        var sum: Count = 0
        for song in originals {
            guard let n = song.views, n >= 0, n <= Reading.limit - sum else { return Catalogue(tracks: list, total: nil) }
            sum += n
        }
        return Catalogue(tracks: list, total: originals.isEmpty ? nil : sum)
    }

    private static func track(_ block: String, kind: Song.Kind, counter: [String: Count], today: Day) throws -> Song {
        let links = Markup.captures(#"<a\b[^>]*href="/mv/([a-zA-Z0-9_-]{11})/"[^>]*>(.*?)</a>"#, block)
        guard let first = links.first else { throw SourceError.invalid }
        let id = first[1]
        // Some cover rows link the thumbnail and a "watch video" button
        // to /mv/, while the song's own name links to /covers/.
        let linked = links.filter { $0[1] == id }.map { Markup.plain($0[2]) }
        let caption = linked.first { !$0.isEmpty && !$0.hasPrefix("動画を見る") }
        let cover = kind == .cover && caption == nil
            ? Markup.captures(#"<a\b[^>]*href="/covers/[a-zA-Z0-9_-]+/"[^>]*>(.*?)</a>"#, block)
                .map { Markup.plain($0[1]) }.first(where: { !$0.isEmpty && !$0.hasPrefix("動画を見る") })
            : nil
        guard let title = caption ?? cover, title.count <= 400 else { throw SourceError.invalid }
        return Song(id: id, title: title, kind: kind, day: date(block, today: today), views: counter[id])
    }

    private static func date(_ text: String, today: Day) -> Day? {
        guard let parts = Markup.captures(#"([0-9]{4})年\s*([0-9]{1,2})月\s*([0-9]{1,2})日"#, text).first,
              let month = Int(parts[2]), let day = Int(parts[3]),
              let d = UTC.day("\(parts[1])-\(Format.rank(month))-\(Format.rank(day))"), d <= today else { return nil }
        return d
    }

    private static func karaoke(in html: String, payload: String, today: Day) -> [Song] {
        guard let block = Markup.captures(#"<section id="sing"[^>]*>(.*?)</section>"#, html).first,
              let frame = Markup.captures(#"<iframe\b[^>]*src="https://www\.youtube\.com/embed/([a-zA-Z0-9_-]{11})(?:\?[^"]*)?"[^>]*>"#, block[1]).first else { return [] }
        let id = frame[1]
        var result = [Song]()
        if let start = payload.range(of: "\"rows\":[{\"id\":\"\(id)\""),
           let data = firstJSONArray(payload[start.lowerBound...]),
           let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            for row in rows {
                guard let raw = row["id"] as? String, Identifier.isVideo(raw),
                      let title = row["title"] as? String, !title.isEmpty, title.count <= 400 else { continue }
                result.append(Song(id: raw, title: title, kind: .karaoke,
                                   day: date(row["day"] as? String ?? "", today: today), views: nil))
            }
        }
        if result.isEmpty, let title = Markup.captures(#"\btitle="([^"]+)""#, frame[0]).first {
            result = [Song(id: id, title: Markup.plain(title[1]), kind: .karaoke, day: nil, views: nil)]
        }
        return result
    }

    private static func firstJSONArray(_ raw: Substring) -> Data? {
        guard let start = raw.firstIndex(of: "[") else { return nil }
        var level = 0, quoting = false, escaped = false
        for i in raw[start...].indices {
            let char = raw[i]
            if escaped { escaped = false; continue }
            if quoting && char == "\\" { escaped = true; continue }
            if char == "\"" { quoting.toggle(); continue }
            if quoting { continue }
            if char == "[" { level += 1 }
            if char == "]" { level -= 1 }
            if level == 0 { return Data(raw[start...i].utf8) }
        }
        return nil
    }
}
