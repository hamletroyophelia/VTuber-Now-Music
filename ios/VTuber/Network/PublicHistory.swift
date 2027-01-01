import Foundation

enum SourceError: Error, Equatable {
    case invalid, identity, incomplete, unavailable, restricted, throttled, tooLarge
}

/// Match only static markup and strict JSON. Never evaluate a page's scripts.
enum Markup {
    static func captures(_ expression: String, _ text: String) -> [[String]] {
        guard let re = try? NSRegularExpression(pattern: expression, options: [.dotMatchesLineSeparators]) else { return [] }
        // Repeated NSString substring conversions scale poorly on WebAssembly
        // for a calendar with hundreds of anchors. NSRange indexes UTF-16.
        let length = text.utf16.count
        let matches = re.matches(in: text, range: NSRange(location: 0, length: length))
        let units = matches.count > 6 && length > 4096 ? Array(text.utf16) : nil
        let source = text as NSString
        return matches.map { match in
            (0..<match.numberOfRanges).map { i in
                let range = match.range(at: i)
                guard range.location != NSNotFound else { return "" }
                if let units { return String(decoding: units[range.location..<NSMaxRange(range)], as: UTF16.self) }
                return source.substring(with: range)
            }
        }
    }

    static func canonical(_ text: String) -> String? {
        let tags = captures(#"<link\b[^>]{0,1024}\brel=["']canonical["'][^>]{0,1024}>"#, text)
        guard tags.count == 1 else { return nil }
        return captures(#"\bhref=["']([^"']+)["']"#, tags[0][0]).first?[1]
    }

    static func plain(_ text: String) -> String {
        let value = text.contains("<")
            ? text.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression) : text
        if !value.contains("&") { return value.trimmingCharacters(in: .whitespacesAndNewlines) }
        // Decode exactly one layer. WordPress uses numeric references for
        // punctuation and emoji, including &#8230; in translated clip titles.
        let parts = value.split(separator: "&", omittingEmptySubsequences: false)
        var decoded = String(parts[0])
        for part in parts.dropFirst() {
            if let end = part.prefix(13).firstIndex(of: ";"), let entity = reference(part[..<end]) {
                decoded += entity
                decoded += part[part.index(after: end)...]
            } else {
                decoded += "&"
                decoded += part
            }
        }
        return decoded.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func reference(_ name: Substring) -> String? {
        switch name {
        case "amp": return "&"
        case "lt": return "<"
        case "gt": return ">"
        case "quot": return "\""
        case "apos": return "'"
        case "nbsp": return " "
        case "hellip": return "…"
        default: break
        }
        guard name.first == "#" else { return nil }
        let hex = name.hasPrefix("#x") || name.hasPrefix("#X")
        let digits = name.dropFirst(hex ? 2 : 1)
        guard digits.first != "+", let code = UInt32(digits, radix: hex ? 16 : 10),
              (code >= 32 && !(127...159).contains(code)) || [9, 10, 13].contains(code),
              let scalar = Unicode.Scalar(code) else { return nil }
        return String(scalar)
    }

    static func signed(_ raw: String) -> Count? {
        let text = raw.replacingOccurrences(of: "−", with: "-")
        guard !captures(#"^[+-]?(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)$"#, text).isEmpty else { return nil }
        return Count(text.replacingOccurrences(of: ",", with: ""))
    }

    static func count(_ raw: Any?, allowText: Bool = false) -> Count? {
        if let n = raw as? NSNumber {
            // JSON booleans bridge as NSNumber, including on the preview runtime.
            let kind = String(cString: n.objCType)
            guard kind != "c", kind != "B", n.doubleValue.isFinite,
                  n.doubleValue >= 0, n.doubleValue <= Double(Reading.limit),
                  n.doubleValue.rounded() == n.doubleValue else { return nil }
            return n.int64Value
        }
        if allowText, let s = raw as? String, s.utf8.allSatisfy({ (48...57).contains($0) }),
           let n = Count(s), n <= Reading.limit { return n }
        return nil
    }
}

enum PublicHistory {
    static func channel(_ html: String, id: String, today: Day) throws -> Archive {
        guard Identifier.isChannel(id), let canonical = Markup.canonical(html),
              ["ja/", ""].contains(where: { prefix in
                  let root = "https://digitalcreators.jp/channel/\(prefix)\(id)/"
                  return canonical == root || canonical == root + "videos/"
              }) else { throw SourceError.identity }

        func array(_ key: String) -> [Any]? {
            let matches = Markup.captures(#"\bvar\s+"# + key + #"\s*=\s*(\[[^\]\r\n]*\])"#, html)
            guard matches.count == 1, matches[0][1].utf8.count <= 10_000 else { return nil }
            return (try? JSONSerialization.jsonObject(with: Data(matches[0][1].utf8))) as? [Any]
        }
        guard let dates = array("D"), !dates.isEmpty else { throw SourceError.invalid }
        let days = dates.map { value -> Day? in
            guard let date = value as? String,
                  let day = UTC.day(date.replacingOccurrences(of: "/", with: "-")),
                  day <= today else { return nil }
            return day
        }
        var result = Archive()
        let table = Markup.captures(#"<table\b[^>]*class="static-data-table"[^>]*>(.*?)</table>"#, html).first?[1] ?? ""
        let rows = Markup.captures(#"<tr\b[^>]*>(.*?)</tr>"#, table).map { row in
            Markup.captures(#"<td\b[^>]*>(.*?)</td>"#, row[1]).map { Markup.plain($0[1]) }
        }

        for (metric, key, label) in [(Metric.subscribers, "U", "登録者数"), (.views, "V", "再生数")] {
            // Malformed or absent V must not discard a complete U (and vice versa).
            guard let column = array(key), column.count == days.count else { continue }
            var series = Series()
            for i in days.indices {
                guard let day = days[i], let value = Markup.count(column[i], allowText: true) else { continue }
                series[day] = Reading(value)
            }
            if let end = days.last ?? nil, end == series.keys.max(), let last = series[end],
               let i = rows.firstIndex(where: { $0.first == label }),
               rows.indices.contains(i + 1), rows[i].count >= 2, rows[i + 1].count >= 2,
               rows[i + 1][0] == "30日増減", Markup.signed(rows[i][1]) == last.value,
               let delta = Markup.signed(rows[i + 1][1]) {
                series[end] = Reading(last.value, monthly: delta)
            }
            result.merge(series, id: id, metric: metric)
        }
        guard !result.records.isEmpty else { throw SourceError.unavailable }
        return result
    }

    /// Map by verified Spotify ID, never by display order or a partial name.
    /// The same artist ID may occur under two aliases. Exclude only conflicting
    /// (artist, metric, day) observations instead of accepting an arbitrary row.
    static func audience(_ data: Data, people: [Artist], today: Day) throws -> Archive {
        guard let rows = try JSONSerialization.jsonObject(with: data) as? [Any] else { throw SourceError.invalid }
        let source = Dictionary(grouping: people.filter { !$0.spotify.isEmpty }, by: \.spotify)
        var records = [String: [[String: Any]]]()
        for case let row as [String: Any] in rows {
            guard let id = row["id"] as? String, let targets = source[id], targets.count == 1,
                  let table = row["stats"] as? [String: Any] else { continue }
            records[targets[0].id, default: []].append(table)
        }
        var knownDates = [String: Day]()
        var result = Archive()
        for (channel, charts) in records {
            for (metric, key) in [(Metric.listeners, "monthlyListeners"), (.followers, "followers")] {
                var series = Series()
                var conflicts = Set<Day>()
                for chart in charts {
                    for (date, raw) in chart {
                        guard let value = (raw as? [String: Any])?[key], let count = Markup.count(value),
                              let day = knownDates[date] ?? UTC.day(date), day <= today, !conflicts.contains(day) else { continue }
                        knownDates[date] = day
                        if let old = series[day], old.value != count {
                            series[day] = nil
                            conflicts.insert(day)
                        } else {
                            series[day] = Reading(count)
                        }
                    }
                }
                result.merge(series, id: channel, metric: metric)
            }
        }
        guard !result.records.isEmpty else { throw SourceError.unavailable }
        return result
    }
}
