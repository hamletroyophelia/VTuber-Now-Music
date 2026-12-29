import Foundation

struct CacheEnvelope: Codable {
    let version: Int
    let archive: Archive

    init(archive: Archive) {
        version = 1
        self.archive = archive
    }

    static func decode(_ data: Data, people: [Artist], today: Day) throws -> Archive {
        let envelope = try JSONDecoder().decode(Self.self, from: data)
        guard envelope.version == 1 else { throw SourceError.invalid }
        let allowed = Set(people.map(\.id))
        let archive = envelope.archive
        guard archive.records.keys.allSatisfy({ Metric(rawValue: $0) != nil }) else { throw SourceError.invalid }
        for metric in Metric.allCases {
            for (channel, values) in archive.table(metric) {
                guard allowed.contains(channel), values.allSatisfy({ day, sample in
                    day >= 0 && day <= today && sample.valid && (metric.isNow || sample.monthly == nil)
                }) else { throw SourceError.invalid }
            }
        }
        for (id, songs) in archive.catalogues {
            guard allowed.contains(id), Set(songs.map(\.id)).count == songs.count,
                  songs.allSatisfy({ song in
                      Identifier.isVideo(song.id) && !song.title.isEmpty && song.title.count <= 400
                      && (song.day.map { $0 >= 0 && $0 <= today } ?? true)
                      && (song.views.map { (0...Reading.limit).contains($0) } ?? true)
                  }) else { throw SourceError.invalid }
        }
        return archive
    }
}

struct UpdateResult {
    var update = Archive()
    var message = ""
}

/// Commit only whole responses. Partial failures must not roll back completed
/// artists or erase earlier observations. Callers store data and timestamps in
/// the same atomic write.
enum Refresh {
    static func execute(jobs: [FetchJob], cached: Archive, people: [Artist],
                        now: () -> TimeInterval,
                        progress: (Int, Int) async -> Void,
                        request: (Endpoint) async throws -> Data) async -> UpdateResult {
        var result = UpdateResult()
        var failed = 0, skipped = 0, completed = 0, partial = 0
        var unavailable = Set<String>()
        var limited = false
        var failures = [String: Int]()
        for (index, job) in jobs.enumerated() {
            if Task.isCancelled { break }
            await progress(index + 1, jobs.count)
            let time = now()
            if job.fresh(cached, at: time) { skipped += 1; continue }
            let host: String
            switch job {
            case .audience: host = "spotify"
            case .channel: host = "channel"
            case .songs: host = "songs"
            }
            if unavailable.contains(host) { failed += 1; continue }
            do {
                // A channel job can return one verified series even if the
                // overview request failed. Observe access limits at the request
                // boundary so that a partial result never reopens the host.
                let update = try await job.fetch(people: people, time: time) { endpoint in
                    do {
                        return try await request(endpoint)
                    } catch let error as SourceError where error == .throttled || error == .restricted {
                        unavailable.insert(host)
                        limited = true
                        throw error
                    }
                }
                result.update.merge(update)
                if job.keys.contains(where: { update.checked[$0] == nil }) { partial += 1 }
                completed += 1
                failures[host] = 0
            } catch {
                if Task.isCancelled || error is CancellationError { break }
                failed += 1
                failures[host, default: 0] += 1
                if failures[host, default: 0] >= 3 { unavailable.insert(host) }
            }
        }
        var parts = [String]()
        if Task.isCancelled { parts.append("已停止") }
        if completed > 0 { parts.append("更新 \(completed) 项") }
        if partial > 0 { parts.append("其中 \(partial) 项仅部分指标可用") }
        if skipped > 0 { parts.append("\(skipped) 项仍在缓存期") }
        if limited { parts.append("已暂停本轮对受限来源的请求") }
        if failed > 0 { parts.append("\(failed) 项未能更新，已保留原记录") }
        result.message = parts.isEmpty ? "暂无可更新记录" : parts.joined(separator: " · ")
        return result
    }
}
