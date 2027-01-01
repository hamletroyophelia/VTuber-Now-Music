import Foundation

/// Keep source age independent. A successful RSS request must never promote
/// yesterday's live badge to a current observation.
struct GuideUpdate {
    var feed: Bulletin
    var updated = 0
    var failures = [String]()
    var partial = [String]()
    var interrupted = false
    var cacheFailure = false
    var message: String {
        var notes = [String]()
        if interrupted { notes.append("已停止，已更新的内容仍可查看。") }
        if !failures.isEmpty { notes.append(failures.joined(separator: "、") + "更新失败，保留原内容。") }
        if !partial.isEmpty { notes.append(partial.joined(separator: "、") + "暂缺。") }
        if cacheFailure { notes.append("未能写入节目缓存。") }
        if !notes.isEmpty { return notes.joined() }
        return updated == 0 ? "已是最近一次获取的内容。" : ""
    }
}

/// Disk data is untrusted. Decode the five sections independently so that an
/// older installation or a damaged clips array cannot erase valid song picks.
/// The existing v1 representation and the strict whole-file check are retained.
struct GuideCache {
    var feed: Bulletin
    var rejected = [String]()

    private struct Fields: Decodable {
        enum Key: String, CodingKey {
            case schedule, scheduleAt, clips, clipsAt, releases, releasesAt
            case videos, videosAt, singing, singingAt
        }
        var rows = [Key: [Program]]()
        var dates = [Key: Int64]()
        var malformed = Set<Key>()
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: Key.self)
            for key in [Key.schedule, .clips, .releases, .videos, .singing] where container.contains(key) {
                do { rows[key] = try container.decode([Program].self, forKey: key) }
                catch { malformed.insert(key) }
            }
            for key in [Key.scheduleAt, .clipsAt, .releasesAt, .videosAt, .singingAt] where container.contains(key) {
                do { dates[key] = try container.decode(Int64.self, forKey: key) }
                catch { malformed.insert(key) }
            }
        }
    }

    static let byteLimit = 3 * 1024 * 1024

    static func recover(_ bytes: Data, now: Int64, over baseline: Bulletin) throws -> GuideCache {
        guard bytes.count <= byteLimit else { throw SourceError.tooLarge }
        let fields = try JSONDecoder().decode(Fields.self, from: bytes)
        var out = GuideCache(feed: baseline)
        func read(_ key: Fields.Key, _ date: Fields.Key, _ limit: Int, _ accepts: (Program.Kind) -> Bool)
            -> (items: [Program], stamp: Int64)? {
            guard let stamp = fields.dates[date], Program.safe(stamp), stamp <= now,
                  let items = fields.rows[key], !items.isEmpty, items.count <= limit,
                  items.allSatisfy({ $0.valid && accepts($0.kind) }),
                  Set(items.map(\.id)).count == items.count else {
                // A v1 file may predate discovery. No rows and no clock
                // simply means there was never a successful download.
                // Explicit nulls and wrong types are damage, even when the
                // other half of a discovery field is absent or also corrupt.
                let clock = fields.dates[date] ?? 0
                let legacy = (key == .videos || key == .singing) &&
                    !fields.malformed.contains(key) && !fields.malformed.contains(date) &&
                    fields.rows[key]?.isEmpty != false && (clock == 0 || clock == FeedSeed.collected)
                if !legacy { out.rejected.append(key.rawValue) }
                return nil
            }
            return (items, stamp)
        }
        if let data = read(.schedule, .scheduleAt, 600, { $0.scheduled }) {
            let local = data.items.map { $0.restoringCredits() }
            let newer = data.stamp > baseline.scheduleAt
            let current = newer ? local : baseline.schedule
            let past = (newer ? baseline.schedule : local).filter { $0.kind == .archive }
            out.feed.schedule = Array(Program.unique(current + past).prefix(600))
            if newer { out.feed.scheduleAt = data.stamp }
        }
        // Retain older verified items when upgrading a bundled guide. Only
        // a newer observation may replace metadata or advance the clock.
        func combine(_ local: (items: [Program], stamp: Int64), _ items: [Program],
                     _ stamp: Int64, _ limit: Int) -> [Program] {
            // Loading an unchanged snapshot must not reorder equal-date
            // releases or invalidate an artist catalogue on the next launch.
            if local.items == items { return items }
            let source = local.stamp > stamp ? local.items + items : items + local.items
            return Array(Program.unique(source).sorted(by: Program.newest).prefix(limit))
        }
        if let data = read(.clips, .clipsAt, 200, { $0 == .clip }) {
            out.feed.clips = combine(data, baseline.clips, baseline.clipsAt, 200).map { $0.restoringCredits() }
            out.feed.clipsAt = max(data.stamp, baseline.clipsAt)
        }
        if let data = read(.releases, .releasesAt, 100, { $0 == .release }) {
            out.feed.releases = combine(data, baseline.releases, baseline.releasesAt, 100)
            out.feed.releasesAt = max(data.stamp, baseline.releasesAt)
        }
        if let data = read(.videos, .videosAt, 240, { $0.isMV }) {
            out.feed.videos = combine(data, baseline.videos, baseline.videosAt, 240)
            out.feed.videosAt = max(data.stamp, baseline.videosAt)
        }
        if let data = read(.singing, .singingAt, 120, { $0 == .karaoke }) {
            out.feed.singing = combine(data, baseline.singing, baseline.singingAt, 120)
            out.feed.singingAt = max(data.stamp, baseline.singingAt)
        }
        return out
    }
}

enum GuideRefresh {
    static let scheduleTTL: Int64 = 300
    static let clipsTTL: Int64 = 1800
    static let releasesTTL: Int64 = 12 * 3600
    static let songsTTL: Int64 = 3600

    static func needsUpdate(_ feed: Bulletin, at now: Int64) -> Bool {
        [(feed.scheduleAt, scheduleTTL), (feed.clipsAt, clipsTTL), (feed.releasesAt, releasesTTL),
         (feed.videosAt, songsTTL), (feed.singingAt, songsTTL)].contains { stamp, ttl in
            due(stamp, ttl, now: now)
        }
    }

    static func fresh(_ last: Int64, at now: Int64?, ttl: Int64) -> Bool {
        guard let now, Program.safe(last), last <= now else { return false }
        return now - last < ttl
    }

    private static func due(_ last: Int64, _ ttl: Int64, now: Int64) -> Bool {
        !fresh(last, at: now, ttl: ttl)
    }

    static func decode(_ bytes: Data, now: Int64) throws -> Bulletin {
        guard bytes.count <= GuideCache.byteLimit else { throw SourceError.tooLarge }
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

    /// Publish complete sections as they finish. Cancelling a slow site keeps
    /// earlier completed sections; it must not advance the interrupted clock.
    static func execute(from prior: Bulletin, at now: Int64, force: Bool,
                        publish: (Bulletin) async -> Void = { _ in },
                        request: (GuideSource) async throws -> String) async -> GuideUpdate {
        var output = GuideUpdate(feed: prior)
        // Several feeds share a host. Stop a restricted host for this pass,
        // while still allowing unrelated sources to refresh independently.
        var blocked = [String: SourceError]()
        func fetch(_ source: GuideSource) async throws -> String {
            try Task.checkCancellation()
            guard let host = URL(string: source.rawValue)?.host else { throw SourceError.invalid }
            if let reason = blocked[host] { throw reason }
            do { return try await request(source) }
            catch let error as SourceError where error == .restricted || error == .throttled {
                blocked[host] = error
                throw error
            }
        }
        func shouldFetch(_ last: Int64, _ ttl: Int64) -> Bool {
            !Task.isCancelled && !output.interrupted && (force || due(last, ttl, now: now))
        }
        func failed(_ name: String, _ error: Error) {
            if Task.isCancelled || error is CancellationError { output.interrupted = true }
            else { output.failures.append(name) }
        }
        if shouldFetch(prior.scheduleAt, scheduleTTL) {
            do {
                let html = try await fetch(.schedule)
                let rows = try await ProgramSource.schedule(html, at: now)
                let ids = Set(rows.map(\.id))
                var names = [String: String]()
                for old in prior.schedule where !old.title.isEmpty { names[old.key] = old.title }
                var unavailable = false
                for pair: (GuideSource, Program.Kind) in [(.current, .live), (.next, .planned), (.recent, .archive)] {
                    guard rows.contains(where: { $0.kind == pair.1 }) else { continue }
                    try Task.checkCancellation()
                    do {
                        let page = try await fetch(pair.0)
                        names.merge(ProgramSource.titles(page, ids: ids), uniquingKeysWith: { _, new in new })
                    } catch is CancellationError { throw CancellationError() }
                    catch { unavailable = true }
                }
                try Task.checkCancellation()
                let schedule = rows.compactMap { row -> Program? in
                    var item = row
                    item.title = names[row.key] ?? ""
                    return row.kind == .archive && item.title.isEmpty ? nil : item
                }
                let past = prior.schedule.filter { $0.kind == .archive && !ids.contains($0.id) }
                guard !schedule.isEmpty else { throw SourceError.unavailable }
                output.feed.schedule = Array((schedule + past).prefix(600))
                output.feed.scheduleAt = now
                output.updated += 1
                if unavailable && rows.contains(where: { names[$0.key] == nil }) { output.partial.append("部分节目标题") }
                await publish(output.feed)
            } catch { failed("直播日程", error) }
        }
        if shouldFetch(prior.clipsAt, clipsTTL) {
            do {
                let body = try await fetch(.clips)
                let first = try await ProgramSource.rss(body, source: .clips, at: now)
                var second = [Program]()
                try Task.checkCancellation()
                do {
                    let next = try await fetch(.moreClips)
                    second = try await ProgramSource.rss(next, source: .moreClips, at: now)
                } catch is CancellationError { throw CancellationError() }
                catch { output.partial.append("烤肉第二页") }
                try Task.checkCancellation()
                let joined = Program.unique(first + second + prior.clips).sorted(by: Program.newest)
                output.feed.clips = Array(joined.prefix(200))
                output.feed.clipsAt = now
                output.updated += 1
                await publish(output.feed)
            } catch { failed("烤肉", error) }
        }
        if shouldFetch(prior.releasesAt, releasesTTL) {
            do {
                let body = try await fetch(.releases)
                let rows = try await ProgramSource.rss(body, source: .releases, at: now)
                try Task.checkCancellation()
                output.feed.releases = Array(Program.unique(rows + prior.releases).sorted(by: Program.newest).prefix(100))
                output.feed.releasesAt = now
                output.updated += 1
                await publish(output.feed)
            } catch { failed("音乐发行", error) }
        }
        for source in [GuideSource.videos, .singing] {
            let mv = source == .videos
            if !shouldFetch(mv ? prior.videosAt : prior.singingAt, songsTTL) { continue }
            do {
                let page = try await fetch(source)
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
                await publish(output.feed)
            } catch { failed(mv ? "新曲" : "歌回", error) }
        }
        if Task.isCancelled { output.interrupted = true }
        return output
    }
}
