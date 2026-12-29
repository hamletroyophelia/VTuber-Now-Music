import Foundation

/// Keep source age independent. A successful RSS request must never promote
/// yesterday’s live badge to a current observation.
struct GuideUpdate {
    var feed: Bulletin
    var updated = 0
    var failures = [String]()
    var message: String {
        if !failures.isEmpty { return failures.joined(separator: "、") + "更新失败，保留已有内容。" }
        return updated == 0 ? "已是最近一次获取的内容。" : ""
    }
}

enum GuideRefresh {
    static let scheduleTTL: Int64 = 300
    static let clipsTTL: Int64 = 1800
    static let releasesTTL: Int64 = 12 * 3600
    static let songsTTL: Int64 = 3600

    static func decode(_ bytes: Data, now: Int64) throws -> Bulletin {
        guard bytes.count <= 3 * 1024 * 1024 else { throw SourceError.tooLarge }
        var feed = try JSONDecoder().decode(Bulletin.self, from: bytes)
        guard [feed.scheduleAt, feed.clipsAt, feed.releasesAt, feed.videosAt, feed.singingAt].allSatisfy({ Program.safe($0) && $0 <= now + 300 }),
              feed.schedule.count <= 600, feed.clips.count <= 200, feed.releases.count <= 100,
              feed.videos.count <= 240, feed.singing.count <= 120,
              feed.videos.allSatisfy({ $0.valid && $0.kind.isMV }),
              feed.singing.allSatisfy({ $0.valid && $0.kind == .karaoke }),
              feed.schedule.allSatisfy({ $0.valid && $0.kind.scheduled }),
              feed.clips.allSatisfy({ $0.valid && $0.kind == .clip }),
              feed.releases.allSatisfy({ $0.valid && $0.kind == .release }) else { throw SourceError.invalid }
        feed.clips = feed.clips.map { $0.restoringCredits() }
        feed.schedule = feed.schedule.map { $0.restoringCredits() }
        return feed
    }

    static func execute(from prior: Bulletin, at now: Int64, force: Bool,
                        request: (GuideSource) async throws -> String) async -> GuideUpdate {
        var output = GuideUpdate(feed: prior)
        func due(_ last: Int64, _ ttl: Int64) -> Bool {
            !Task.isCancelled && (force || last > now || now - last >= ttl)
        }
        if due(prior.scheduleAt, scheduleTTL) {
            do {
                let html = try await request(.schedule)
                let rows = try await ProgramSource.schedule(html, at: now)
                let ids = Set(rows.map(\.id))
                var names = [String: String]()
                for old in prior.schedule where !old.title.isEmpty { names[old.key] = old.title }
                for pair: (GuideSource, Program.Kind) in [(.current, .live), (.next, .planned), (.recent, .archive)] {
                    guard rows.contains(where: { $0.kind == pair.1 }) else { continue }
                    try Task.checkCancellation()
                    if let page = try? await request(pair.0) {
                        names.merge(ProgramSource.titles(page, ids: ids), uniquingKeysWith: { _, new in new })
                    }
                }
                try Task.checkCancellation()
                let schedule = rows.compactMap { row -> Program? in
                    var item = row
                    item.title = names[row.key] ?? ""
                    return row.kind == .archive && item.title.isEmpty ? nil : item
                }
                // Retain known past episodes with a verified title, even if
                // the schedule no longer lists them. Never retain old live flags.
                let past = prior.schedule.filter { $0.kind == .archive && !ids.contains($0.id) }
                guard !schedule.isEmpty else { throw SourceError.unavailable }
                output.feed.schedule = Array((schedule + past).prefix(600))
                output.feed.scheduleAt = now
                output.updated += 1
            } catch { output.failures.append("直播日程") }
        }
        if due(prior.clipsAt, clipsTTL) {
            do {
                let body = try await request(.clips)
                let first = try await ProgramSource.rss(body, source: .clips, at: now)
                var second = [Program]()
                if let next = try? await request(.moreClips),
                   let rows = try? await ProgramSource.rss(next, source: .moreClips, at: now) {
                    second = rows
                }
                try Task.checkCancellation()
                let joined = Program.unique(first + second + prior.clips).sorted(by: Program.newest)
                output.feed.clips = Array(joined.prefix(200))
                output.feed.clipsAt = now
                output.updated += 1
            } catch { output.failures.append("烤肉") }
        }
        if due(prior.releasesAt, releasesTTL) {
            do {
                let body = try await request(.releases)
                let rows = try await ProgramSource.rss(body, source: .releases, at: now)
                try Task.checkCancellation()
                output.feed.releases = Array(Program.unique(rows + prior.releases).sorted(by: Program.newest).prefix(100))
                output.feed.releasesAt = now
                output.updated += 1
            } catch { output.failures.append("音乐发行") }
        }
        for source in [GuideSource.videos, .singing] {
            let mv = source == .videos
            if !due(mv ? prior.videosAt : prior.singingAt, songsTTL) { continue }
            do {
                let page = try await request(source)
                let rows = try await NewMusic.parse(page, source: source, today: Int(now / 86_400))
                try Task.checkCancellation()
                if mv {
                    output.feed.videos = Array(Program.unique(rows + prior.videos).sorted(by: Program.newest).prefix(240))
                    output.feed.videosAt = now
                } else {
                    output.feed.singing = Array(Program.unique(rows + prior.singing).sorted(by: Program.newest).prefix(120))
                    output.feed.singingAt = now
                }
                output.updated += 1
            } catch { output.failures.append(mv ? "新曲" : "歌回") }
        }
        return output
    }
}
