import Foundation

enum Library {
    static let people: [Artist] = Snapshot.people.split(separator: "\n").compactMap { row in
        let f = row.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard f.count == 8, Identifier.isChannel(f[0]) else { return nil }
        return Artist(id: f[0], name: f[1], alias: f[2], official: f[3], chart: f[4],
                      spotify: f[5], color: f[6], avatar: f[7])
    }

    static let byID = Dictionary(uniqueKeysWithValues: people.map { ($0.id, $0) })

    enum Contents { case full, works, history }

    /// Yield between small batches on single-threaded preview hosts. The same
    /// decoder runs on device. No synthetic days, no zero for missing counts.
    static func bootstrap(_ part: Contents = .full, progress: (Int) -> Void = { _ in }) async throws -> Archive {
        var data = Archive()
        let rows = part == .works ? [] : Snapshot.observations.utf8.split(separator: 10)
        let songs = part == .history ? [] : Snapshot.songs.utf8.split(separator: 10)
        let total = rows.count + songs.count
        for (index, line) in rows.enumerated() {
            if index % 14 == 0 {
                progress(index * 100 / total)
                try await Task.sleep(nanoseconds: 3_000_000)
            }
            let parts = line.split(separator: 124)
            guard parts.count == 5, let metric = Metric(rawValue: utf8(parts[1])),
                  let start = UTC.day(utf8(parts[2])), let step = Int(utf8(parts[3])), step > 0 else { continue }
            let id = utf8(parts[0])
            guard byID[id] != nil else { continue }
            let values = parts[4].split(separator: 44, omittingEmptySubsequences: false)
            var samples = Series(minimumCapacity: values.count)
            for (i, item) in values.enumerated() {
                let pair = item.split(separator: 47)
                guard let raw = pair.first, let value = Count(utf8(raw)), (0...Reading.limit).contains(value) else { continue }
                samples[start + i * step] = Reading(value, monthly: pair.count == 2 ? Count(utf8(pair[1])) : nil)
            }
            data.merge(samples, id: id, metric: metric)
        }
        for (index, line) in songs.enumerated() {
            if index % 32 == 0 {
                progress((rows.count + index) * 100 / total)
                try await Task.sleep(nanoseconds: 3_000_000)
            }
            let f = line.split(separator: 124, omittingEmptySubsequences: false).map(utf8)
            guard f.count == 6, byID[f[0]] != nil, Identifier.isVideo(f[1]),
                  let kind = Song.Kind(rawValue: f[2]) else { continue }
            let song = Song(id: f[1], title: f[5], kind: kind, day: UTC.day(f[3]), views: Count(f[4]))
            data.catalogues[f[0], default: []].append(song)
        }
        progress(100)
        return data
    }

    private static func utf8<C: Collection>(_ bytes: C) -> String where C.Element == UInt8 {
        String(decoding: bytes, as: UTF8.self)
    }
}

struct Comparison {
    let left: Trend
    let right: Trend

    init(_ a: Series, _ b: Series, recent: Bool) {
        let common = Set(a.keys).intersection(b.keys)
        let last = common.max()
        left = Trend(a.filter { common.contains($0.key) }, through: last, recent: recent)
        right = Trend(b.filter { common.contains($0.key) }, through: last, recent: recent)
    }

    var points: [Point] {
        zip(left.points, right.points).map { Point(day: $0.day, total: $0.total - $1.total) }
    }
}

struct SongMatch: Identifiable {
    let artist: Artist
    let song: Song
    var id: String { song.id }

    static func search(_ archive: Archive, people: [Artist], term: String, category: Category, guide: Guide? = nil) async throws -> [SongMatch] {
        let term = term.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var seen = Set<String>()
        var results = [SongMatch]()
        for (index, artist) in people.enumerated() {
            if index % 16 == 0 {
                try Task.checkCancellation()
                await Task.yield()
            }
            let artistMatches = artist.matches(term)
            let catalogue: [Song]
            if let guide, !guide.feed.videos.isEmpty || !guide.feed.singing.isEmpty {
                catalogue = guide.catalogue(for: artist.id, archive: archive)
            } else {
                catalogue = archive.catalogues[artist.id] ?? []
            }
            for song in catalogue where category.includes(song) {
                if (artistMatches || song.title.lowercased().contains(term)) && seen.insert(song.id).inserted {
                    results.append(SongMatch(artist: artist, song: song))
                }
            }
        }
        return results.sorted { ($0.song.day ?? 0) > ($1.song.day ?? 0) }
    }
}
