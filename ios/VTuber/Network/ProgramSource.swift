import Foundation

/// Sources are fixed. Links encountered in markup never become requests.
enum GuideSource: String, CaseIterable {
    case schedule = "https://schedule.hololive.tv/lives/hololive"
    case current = "https://www.vstats.jp/realtime"
    case next = "https://www.vstats.jp/upcoming"
    case recent = "https://www.vstats.jp/leaderboard/today"
    case clips = "https://holo-clips.com/feed/"
    case moreClips = "https://holo-clips.com/feed/?paged=2"
    case releases = "https://hololive.hololivepro.com/en/music/feed/"
    case videos = "https://vtuber.lunaety.com/new/"
    case singing = "https://vtuber.lunaety.com/singing/"
}

enum ProgramSource {
    private static func timestamp(_ day: String, _ clock: String, _ zone: String) -> Int64? {
        let time = clock.split(separator: ":").compactMap { Int($0) }
        let tz = zone.replacingOccurrences(of: ":", with: "")
        guard let d = UTC.day(day), time.count == 3, time[0] < 24, time[1] < 60, time[2] < 60,
              tz.count == 5, let hours = Int(tz.dropFirst().prefix(2)), let minutes = Int(tz.suffix(2)),
              hours < 24, minutes < 60, tz.first == "+" || tz.first == "-" else { return nil }
        let offset = (tz.first == "-" ? -1 : 1) * (hours * 3600 + minutes * 60)
        let value = Int64(d) * 86_400 + Int64(time[0] * 3600 + time[1] * 60 + time[2] - offset)
        return Program.safe(value) ? value : nil
    }

    static func rssDate(_ date: String) -> Int64? {
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let pattern = #"^[A-Za-z]{3}, ([0-9]{1,2}) ([A-Za-z]{3}) ([0-9]{4}) ([0-9]{2}:[0-9]{2}:[0-9]{2}) ([+-][0-9]{4}|GMT)$"#
        guard let match = Markup.captures(pattern, date).first, let month = months.firstIndex(of: match[2]),
              let d = Int(match[1]) else { return nil }
        return timestamp(match[3] + "-" + Format.rank(month + 1) + "-" + Format.rank(d), match[4],
                         match[5] == "GMT" ? "+0000" : match[5])
    }

    static func titles(_ html: String, ids: Set<String>) -> [String: String] {
        var result = [String: String]()
        let pattern = #"<a\s+href="/video/([-_a-zA-Z0-9]{11})"[^>]{0,256}\btitle="([^"]{1,1600})""#
        for row in Markup.captures(pattern, html) where ids.contains(row[1]) {
            let title = plain(row[2])
            if !title.isEmpty && title.count <= 400 { result[row[1]] = title }
        }
        return result
    }

    /// The schedule supplies channel, time, and an explicit red live border.
    /// Never infer "live" just from a start time or a third-party ranking.
    static func schedule(_ html: String, at time: Int64) async throws -> [Program] {
        guard Program.safe(time), html.contains("schedule-card") else { throw SourceError.invalid }
        let pattern = #"<a\s+href="https://www\.youtube\.com/watch\?v=([a-zA-Z0-9_-]{11})"([^>]{1,2000})>(.*?)</a>"#
        let iso = #"data-start-time="([0-9]{4}-[0-9]{2}-[0-9]{2})T([0-9]{2}:[0-9]{2}:[0-9]{2})([+-][0-9]{2}:[0-9]{2}|Z)""#
        var list = [Program]()
        // Walk tag boundaries once, in UTF-8. Foundation on the preview
        // worker otherwise rescans the entire calendar for each substring.
        let bytes = Array(html.utf8)
        var cursor = 0
        var startIndex: Int?
        var nextBreak = 0
        while cursor < bytes.count && list.count < 600 {
            if cursor >= nextBreak {
                try await Task.sleep(nanoseconds: 2_000_000)
                nextBreak = cursor + 8_192
            }
            guard let i = bytes[cursor...].firstIndex(of: 60), i + 3 < bytes.count else { break }
            cursor = i + 1
            if bytes[i + 1] == 97 && [9, 10, 13, 32].contains(bytes[i + 2]) {
                startIndex = i
                continue
            }
            guard let first = startIndex, bytes[i + 1] == 47, bytes[i + 2] == 97, bytes[i + 3] == 62 else { continue }
            startIndex = nil
            cursor = i + 4
            guard cursor - first <= 32_768 else { continue }
            let anchor = String(decoding: bytes[first..<cursor], as: UTF8.self)
            guard anchor.contains("https://www.youtube.com/watch?v="),
                  let match = Markup.captures(pattern, anchor).first,
                  let start = Markup.captures(iso, match[3]).first,
                  let stamp = timestamp(start[1], start[2], start[3] == "Z" ? "+0000" : start[3]),
                  abs(stamp - time) < 8 * 86_400,
                  let nameTag = Markup.captures(#"<div\s+class="[^"]* name"[^>]*>(.*?)</div>"#, match[3]).first else { continue }
            let artist = Markup.plain(nameTag[1])
            let style = Markup.captures(#"\bstyle="([^"]+)""#, match[2]).first?[1] ?? ""
            let live = style.filter { !$0.isWhitespace }.contains("pxredsolid")
            let kind: Program.Kind = live ? .live : (stamp > time ? .planned : .archive)
            if kind == .archive && time - stamp < 1200 { continue }
            let row = Program(kind: kind, key: match[1], stamp: stamp, artistIDs: Bulletin.channels([artist]), byline: artist, title: "")
            if row.valid { list.append(row) }
        }
        guard !list.isEmpty else { throw SourceError.unavailable }
        return Program.unique(list)
    }

    static func rss(_ text: String, source: GuideSource, at time: Int64) async throws -> [Program] {
        guard [.clips, .moreClips, .releases].contains(source), text.contains("<atom:link href=\"" + source.rawValue + "\""),
              text.contains("</channel>"), text.contains("</rss>") else { throw SourceError.identity }
        var items = [Program]()
        for (index, entry) in Markup.captures(#"<item>(.*?)</item>"#, text).prefix(100).enumerated() {
            if index.isMultiple(of: 3) { try await Task.sleep(nanoseconds: 1_000_000) }
            let body = entry[1]
            guard let rawTitle = Markup.captures(#"<title>(.*?)</title>"#, body).first?[1],
                  let rawDate = Markup.captures(#"<pubDate>([^<]+)</pubDate>"#, body).first?[1],
                  let date = rssDate(rawDate), date <= time + 300 else { continue }
            let title = plain(rawTitle)
            let names = Markup.captures(#"<category>(.*?)</category>"#, body).map { plain($0[1]) }.filter { !$0.isEmpty }
            let item: Program
            if source == .releases {
                guard let id = Markup.captures(#"<link>https://hololive\.hololivepro\.com/en/music/([0-9]+)/</link>"#, body).first?[1] else { continue }
                var release = Program(kind: .release, key: id, stamp: date, artistIDs: Bulletin.channels(names),
                                      byline: names.joined(separator: "、"), title: title)
                let art = #"src="https://hololive\.hololivepro\.com/wp-content/(uploads/[A-Za-z0-9_./-]+)""#
                release.cover = Markup.captures(art, body).first?[1] ?? ""
                if release.artwork == nil { release.cover = "" }
                item = release
            } else {
                // The article's MRSS thumbnail identifies the translated clip.
                // An iframe in its description usually points at the original.
                let media = #"<media:content\s+url="https://img\.youtube\.com/vi/([a-zA-Z0-9_-]{11})/[A-Za-z0-9_]+\.jpg""#
                guard let id = Markup.captures(media, body).first?[1], let team = names.first,
                      let ref = Markup.captures(#"<link>https://holo-clips\.com/archives/([0-9]+)/?</link>"#, body).first?[1] else { continue }
                let performers = Array(names.dropFirst())
                let content = Markup.captures(#"<content:encoded>(.*?)</content:encoded>"#, body).first?[1] ?? ""
                let origin = #"https://(?:(?:www\.)?youtube\.com/(?:watch\?v=|embed/)|youtu\.be/)([-_a-zA-Z0-9]{11})(?![-_a-zA-Z0-9])"#
                let other = Set(Markup.captures(origin, content).map { $0[1] }).subtracting([id])
                let explicit = ["元動画", "元配信", "原直播", "原影片", "來源", "原始直播", "元動畫", "本篇網址"]
                    .contains { content.contains($0) }
                item = Program(kind: .clip, key: id, stamp: date, artistIDs: Bulletin.channels(performers),
                               byline: performers.isEmpty ? "Hololive" : performers.joined(separator: "、"), title: title,
                               credit: team, article: ref, origin: explicit && other.count == 1 ? other.first ?? "" : "")
            }
            if item.valid { items.append(item) }
        }
        guard !items.isEmpty else { throw SourceError.unavailable }
        return Program.unique(items).sorted(by: Program.newest)
    }

    private static func plain(_ raw: String) -> String {
        let unwrapped = raw.hasPrefix("<![CDATA[") && raw.hasSuffix("]]>") ? String(raw.dropFirst(9).dropLast(3)) : raw
        // Publisher HTML uses both repeated spaces and ideographic spaces.
        // Collapse them as in the bundled snapshot and the Rust parser.
        return Markup.plain(unwrapped).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
