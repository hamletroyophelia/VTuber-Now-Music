import Foundation

/// Only explicitly selected files enter the app. Never read another app's
/// container, credentials, or playback state. Ignore unknown keys and IDs.
enum HistoryExchange {
    static let byteLimit = 24 * 1024 * 1024

    static func export(_ archive: Archive) throws -> Data {
        var seriesOnly = Archive()
        for field in Metric.allCases {
            for (id, points) in archive.table(field) {
                seriesOnly.merge(points, id: id, metric: field)
            }
        }
        return try JSONEncoder().encode(CacheEnvelope(archive: seriesOnly))
    }

    static func imported(_ data: Data, existing: Archive, people: [Artist], today: Day) throws -> Archive {
        guard data.count <= byteLimit else { throw SourceError.tooLarge }
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SourceError.invalid
        }
        let input: Archive
        if root["version"] != nil, root["archive"] != nil {
            input = try CacheEnvelope.decode(data, people: people, today: today)
        } else {
            input = try legacy(root, people: people, today: today)
        }
        var delta = Archive()
        for metric in Metric.allCases {
            for (id, samples) in input.table(metric) {
                let local = existing.series(id, metric)
                let additions = samples.filter { day, sample in
                    guard let prior = local[day] else { return true }
                    return prior.value == sample.value && prior.monthly == nil && sample.monthly != nil
                }
                delta.merge(additions, id: id, metric: metric)
            }
        }
        return delta
    }

    private static func legacy(_ root: [String: Any], people: [Artist], today: Day) throws -> Archive {
        var out = Archive()
        let channels = root["now_channel_days_v1"] as? [String: Any] ?? root
        let audience = root["hm_listener_history_v1"] as? [String: Any] ?? root
        let listeners = audience["series"] as? [String: Any] ?? [:]

        func date(_ cell: Any) -> Day? {
            guard let day = Markup.count(cell), day <= Count(today) else { return nil }
            return Day(day)
        }

        func music(_ rows: Any?, id: String, metric: Metric) {
            guard let rows = rows as? [Any] else { return }
            var series = Series()
            for case let row as [Any] in rows {
                guard row.count >= 2, let d = date(row[0]), let n = Markup.count(row[1]) else { continue }
                series[d] = Reading(n)
            }
            out.merge(series, id: id, metric: metric)
        }

        for artist in people {
            let id = artist.id
            if let rows = channels[id] as? [Any] {
                var subs = Series(), views = Series()
                for case let row as [Any] in rows {
                    guard row.count >= 3, let d = date(row[0]) else { continue }
                    let report = row.count > 3 ? row[3] as? [String: Any] : nil
                    func sample(_ position: Int, _ field: String) -> Reading? {
                        guard let n = Markup.count(row[position], allowText: true) else { return nil }
                        guard let pair = report?[field] as? [Any], pair.count == 2,
                              let total = Markup.count(pair[0]), let change = pair[1] as? NSNumber,
                              !["c", "B"].contains(String(cString: change.objCType)),
                              let delta = Count(change.stringValue) else { return Reading(n) }
                        return Reading(n, monthly: delta, reportedTotal: total)
                    }
                    if let s = sample(1, "subs") { subs[d] = s }
                    if let v = sample(2, "views") { views[d] = v }
                }
                out.merge(subs, id: id, metric: .subscribers)
                out.merge(views, id: id, metric: .views)
            }
            if !artist.spotify.isEmpty {
                music(listeners[artist.spotify], id: id, metric: .listeners)
            }
            if !artist.chart.isEmpty, let item = root["music_original_" + artist.chart] as? [String: Any] {
                music(item["points"], id: id, metric: .originals)
            }
        }
        guard !out.records.isEmpty else { throw SourceError.invalid }
        return out
    }
}

extension Archive {
    var count: Int {
        records.values.reduce(0) { total, table in total + table.values.reduce(0) { $0 + $1.count } }
    }
}
