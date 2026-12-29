import Foundation

/// Small publisher discovery pages are not artist catalogues. They never
/// participate in sums, history dates or a fresh marker for the full archive.
enum NewMusic {
    static let members: [String: Artist] = {
        var result = [String: Artist]()
        var ambiguous = Set<String>()
        for artist in Library.people where !artist.chart.isEmpty {
            if result[artist.chart] != nil { ambiguous.insert(artist.chart) }
            result[artist.chart] = artist
        }
        for key in ambiguous { result.removeValue(forKey: key) }
        return result
    }()

    static func parse(_ html: String, source: GuideSource, today: Day) async throws -> [Program] {
        guard source == .videos || source == .singing,
              Markup.canonical(html) == source.rawValue,
              let main = Markup.captures(#"<main\b[^>]*>(.*?)</main>"#, html).first?[1] else {
            throw SourceError.identity
        }
        let singing = source == .singing
        let boundary = singing ? #"<div class="min-w-0">"# : #"data-kind=""#
        let blocks = main.components(separatedBy: boundary).dropFirst()
        guard !blocks.isEmpty else { throw SourceError.invalid }
        var result = [Program]()
        for (index, block) in blocks.prefix(100).enumerated() {
            if index.isMultiple(of: 6) { try await Task.sleep(nanoseconds: 1_000_000) }
            let slugs = Markup.captures(#"<a\b[^>]*href="/v/([a-z0-9-]+)/""#, block)
            var seen = Set<String>()
            let performers = slugs.compactMap { members[$0[1]] }.filter { seen.insert($0.id).inserted }
            guard !performers.isEmpty else { continue }
            let kind: Program.Kind
            let key: String
            let title: String
            if singing {
                let pattern = #"<iframe\b[^>]*src="https://www\.youtube\.com/embed/([a-zA-Z0-9_-]{11})(?:\?[^"]*)?"[^>]*title="([^"]+)""#
                guard let frame = Markup.captures(pattern, block).first else { continue }
                kind = .karaoke
                key = frame[1]
                title = Markup.plain(frame[2])
            } else {
                if block.hasPrefix("original\"") { kind = .original }
                else if block.hasPrefix("cover\"") { kind = .cover }
                else { continue }
                let links = Markup.captures(#"<a\b[^>]*href="/mv/([a-zA-Z0-9_-]{11})/"[^>]*>(.*?)</a>"#, block)
                guard let first = links.first else { continue }
                key = first[1]
                guard let caption = links.filter({ $0[1] == key }).map({ Markup.plain($0[2]) })
                    .first(where: { !$0.isEmpty && !$0.hasPrefix("動画を見る") }) else { continue }
                title = caption
            }
            // Extract the publication label rather than a date in the title.
            let label = Markup.captures(#"([0-9]{4})年\s*([0-9]{1,2})月\s*([0-9]{1,2})日(?:<!-- -->)?公開"#, block).last
            guard let parts = label, let m = Int(parts[2]), let d = Int(parts[3]),
                  let day = UTC.day(parts[1] + "-" + Format.rank(m) + "-" + Format.rank(d)), day <= today else { continue }
            let row = Program(kind: kind, key: key, stamp: Int64(day) * 86_400, artistIDs: performers.map(\.id),
                              byline: performers.map(\.name).joined(separator: "、"), title: title)
            if row.valid { result.append(row) }
        }
        guard !result.isEmpty else { throw SourceError.unavailable }
        return Program.unique(result).sorted(by: Program.newest)
    }
}
