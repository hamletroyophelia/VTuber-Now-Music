import Foundation
import SwiftUI

/// Isolated test target. A real channel had a second broadcast by lunchtime.
/// The only simulated event is the first attempt to read its schedule failing.
@main
struct RefreshCheckApp: App {
    var body: some Scene { WindowGroup { RefreshReport() } }
}

private struct RefreshReport: View {
    @State private var report = "Preparing the Jan 1 observation"
    private let tick: Int64 = 1_798_779_103

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Swift · refresh replay").font(.headline)
            Text(report).font(.footnote)
        }
        .padding()
        .task {
            do { try await verify() }
            catch { report += "\nERROR \(error)" }
        }
    }

    private func response(_ source: GuideSource) async throws -> String {
        let chunks: [String]
        switch source {
        case .schedule: chunks = PublicInputs.schedule
        case .current: chunks = PublicInputs.current
        case .next: chunks = PublicInputs.next
        case .recent: chunks = PublicInputs.recent
        case .clips: chunks = PublicInputs.clips
        case .moreClips: chunks = PublicInputs.moreClips
        case .videos: chunks = PublicInputs.videos
        case .singing: chunks = PublicInputs.singing
        case .releases: throw SourceError.invalid  // Not due at 12:51.
        }
        var data = Data()
        for chunk in chunks {
            guard let bytes = Data(base64Encoded: chunk) else { throw SourceError.invalid }
            data.append(bytes)
            try await Task.sleep(nanoseconds: 3_000_000)
        }
        return String(decoding: data, as: UTF8.self)
    }

    private func verify() async throws {
        let seed = Bulletin.offline
        guard let morning = seed.schedule.first(where: { $0.key == "HDUqeXNsOhk" }),
              let later = seed.schedule.first(where: { $0.key == "wJucq5sGT7E" }),
              let member = morning.artists.first, later.artistIDs == morning.artistIDs,
              let selection = seed.videos.first(where: { $0.key == "FPcUV-QbusI" }) else {
            throw SourceError.invalid
        }
        var app = Dashboard()
        app.installGuide(seed)
        app.clock = seed.scheduleAt
        app.toggleFollow(member)
        app.toggleBookmark(morning)
        app.toggleBookmark(later)
        app.keepWork(selection)
        app.open(.program(morning))
        guard app.airTime(morning).badge(morning) == "正在直播",
              app.airTime(later).badge(later) == "直播预告" else { throw SourceError.invalid }
        let start = "09:14 · \(member.name) · live + scheduled"
        report = start
        try await Task.sleep(nanoseconds: 100_000_000)

        var requests = [GuideSource]()
        var published = [Bulletin]()
        app.clock = tick
        let partial = await GuideRefresh.execute(from: seed, at: tick, force: false,
            publish: { published.append($0) }) { source in
                requests.append(source)
                report = start + "\n12:51 · simulating schedule outage · \(requests.count)"
                try await Task.sleep(nanoseconds: 70_000_000)
                if source == .schedule { throw SourceError.unavailable }
                return try await response(source)
            }
        guard requests == [.schedule, .clips, .moreClips, .videos, .singing],
              partial.updated == 3, partial.failures == ["直播日程"], partial.partial.isEmpty,
              published.count == 3, published.last == partial.feed,
              published.allSatisfy({ $0.scheduleAt == seed.scheduleAt && $0.schedule == seed.schedule }),
              partial.feed.clips.count == 40, partial.feed.releasesAt == seed.releasesAt,
              partial.feed.clipsAt == tick, partial.feed.singingAt == tick, partial.feed.videosAt == tick else {
            throw SourceError.invalid
        }
        let encoder = JSONEncoder()
        let disk = try GuideCache.recover(encoder.encode(partial.feed), now: tick, over: seed)
        app.installGuide(disk.feed)
        guard disk.rejected.isEmpty, disk.feed == partial.feed,
              app.airTime(morning).badge(morning) == "采集时在播",
              app.airTime(later).badge(later) == "原定开播",
              app.openProgram == morning, app.selectedWork?.key == selection.key else { throw SourceError.invalid }
        let middle = start + "\n12:51 · schedule outage · 3 updated\n40 clips · 2 stale badges · saved cache reread"
        report = middle
        try await Task.sleep(nanoseconds: 100_000_000)

        requests = []
        let retry = await GuideRefresh.execute(from: disk.feed, at: tick, force: false) { source in
            requests.append(source)
            report = middle + "\nRetry · schedule and titles · \(requests.count)"
            try await Task.sleep(nanoseconds: 70_000_000)
            return try await response(source)
        }
        let feed = retry.feed
        guard requests == [.schedule, .current, .next, .recent], retry.updated == 1,
              retry.failures.isEmpty, retry.partial.isEmpty, feed.scheduleAt == tick,
              feed.releases == seed.releases, feed.releasesAt == seed.releasesAt,
              !GuideRefresh.needsUpdate(feed, at: tick) else { throw SourceError.invalid }
        let actual = feed.schedule.map { "\($0.key)|\($0.kind.rawValue)|\($0.stamp ?? -1)" }
        let difference = Set(actual).symmetricDifference(PublicInputs.expected)
        report = middle + "\n\(actual.count) shows · \(difference.count) differences"
        guard difference.isEmpty, actual.count == PublicInputs.expected.count,
              Set(feed.schedule.map(\.id)).count == actual.count else { throw SourceError.invalid }
        try await Task.sleep(nanoseconds: 110_000_000)

        app.installGuide(feed)
        let old = Dictionary(uniqueKeysWithValues: seed.schedule.map { ($0.key, $0.kind) })
        let changes = feed.schedule.filter { item in old[item.key].map { $0 != item.kind } ?? false }
        let full = try GuideCache.recover(encoder.encode(feed), now: tick, over: seed)
        guard let finished = app.openProgram, finished.key == morning.key, finished.kind == .archive,
              app.airTime(finished).badge(finished) == "往期节目",
              let current = app.bookmarks.first, current.key == later.key, current.stamp != later.stamp,
              app.airTime(current).badge(current) == "正在直播", app.bookmarks == [current, finished],
              app.featured?.key == current.key, app.following == [member.id],
              app.selectedWork?.key == selection.key, !app.airTime(morning).current,
              changes.count == 17, full.feed == feed, full.rejected.isEmpty else { throw SourceError.invalid }

        app.clock = tick + 299
        guard !GuideRefresh.needsUpdate(feed, at: tick + 299), app.airTime(current).current else {
            throw SourceError.invalid
        }
        app.clock = tick + 300
        guard GuideRefresh.needsUpdate(feed, at: tick + 300),
              app.airTime(current).badge(current) == "采集时在播",
              app.airTime(finished).badge(finished) == "往期节目" else { throw SourceError.invalid }

        var restarted = Dashboard()
        restarted.restorePreferences(channels: Array(app.following), queue: try encoder.encode(app.bookmarks),
                                     selected: try encoder.encode(app.selectedWork))
        restarted.installGuide(full.feed)
        guard restarted.bookmarks == app.bookmarks, restarted.selectedWork == app.selectedWork,
              restarted.featured == app.featured else { throw SourceError.invalid }
        report += "\n17 status changes · \(requests.count) retry requests"
        report += "\n\(finished.key) → archive\n\(current.key) → live"
        report += "\n300 s · badge expired"
        report += "\nPASS · 2 saves, follow, detail, selection and restore"
    }
}
