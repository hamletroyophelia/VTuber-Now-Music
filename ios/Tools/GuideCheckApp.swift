import Foundation
import SwiftUI

/// Replay only. Excluded from VTuber, the Xcode bundle and the interactive preview.
@main
struct GuideCheckApp: App {
    var body: some Scene { WindowGroup { GuideCheckReport() } }
}

private struct GuideCheckReport: View {
    @State private var result = "Reading public responses"
    var body: some View {
        VStack(spacing: 12) {
            Text("Swift · program sources").font(.headline)
            Text(result).font(.footnote)
        }
        .padding()
        .task {
            do { try await replay() }
            catch { result += "\nERROR \(error)" }
        }
    }

    private func replay() async throws {
        let seed = PublicInputs.latest ? Bulletin.latest : Bulletin.bundled
        let empty = Bulletin(schedule: [], clips: [], releases: [], scheduleAt: 0, clipsAt: 0, releasesAt: 0)
        var seen = [GuideSource]()
        var captured = [GuideSource: String]()
        let output = await GuideRefresh.execute(from: empty, at: seed.scheduleAt, force: true) { source in
            seen.append(source)
            result = "\(seen.count) of 9 · \(source.rawValue)"
            try await Task.sleep(nanoseconds: 75_000_000)
            let chunks: [String]
            switch source {
            case .schedule: chunks = PublicInputs.schedule
            case .current: chunks = PublicInputs.current
            case .next: chunks = PublicInputs.next
            case .recent: chunks = PublicInputs.recent
            case .clips: chunks = PublicInputs.clips
            case .moreClips: chunks = PublicInputs.moreClips
            case .releases: chunks = PublicInputs.releases
            case .videos: chunks = PublicInputs.videos
            case .singing: chunks = PublicInputs.singing
            }
            var data = Data()
            for chunk in chunks {
                guard let decoded = Data(base64Encoded: chunk) else { throw SourceError.invalid }
                data.append(decoded)
                try await Task.sleep(nanoseconds: 3_000_000)
            }
            let page = String(decoding: data, as: UTF8.self)
            if PublicInputs.latest { captured[source] = page }
            result = "Parsing \(seen.count) · \(source.rawValue) · \(data.count) bytes"
            try await Task.sleep(nanoseconds: 100_000_000)
            return page
        }
        result = "\(seen.count) sources, \(output.updated) sections\n" + output.message
        try await Task.sleep(nanoseconds: 80_000_000)
        let feed = output.feed
        var expected = seed.schedule + seed.clips + seed.releases
        var actual = feed.schedule + feed.clips + feed.releases
        if PublicInputs.latest {
            expected += seed.videos + seed.singing
            actual += feed.videos + feed.singing
        }
        let byID = Dictionary(grouping: actual, by: \.id)
        var differences = [String]()
        for item in expected {
            guard let match = byID[item.id], match.count == 1, var row = match.first else {
                differences.append("missing " + item.id)
                continue
            }
            // The PSV delimiter is escaped when bundling the release snapshot.
            row.title = row.title.replacingOccurrences(of: "|", with: "｜")
            row.credit = row.credit.replacingOccurrences(of: "|", with: "｜")
            row.byline = row.byline.replacingOccurrences(of: "|", with: "｜")
            if row != item { differences.append(item.id + " differs") }
        }
        result += "\n\(actual.count) rows, \(differences.count) mismatches"
        if !differences.isEmpty { result += "\n" + differences.prefix(4).joined(separator: ", ") }
        guard seen == GuideSource.allCases, output.updated == 5, output.failures.isEmpty, output.partial.isEmpty,
              actual.count == expected.count, differences.isEmpty else { throw SourceError.invalid }
        result += "\n\(feed.videos.count) MVs, \(feed.singing.count) singing shows"
        if PublicInputs.latest {
            guard feed.videos.count == 10, feed.singing.count == 23,
                  feed.schedule.filter({ $0.kind == .live }).count == 9 else { throw SourceError.invalid }
        } else {
            guard feed.videos.count == 14, feed.singing.count == 24,
                  feed.videos.contains(where: { $0.key == "Y1OdONXfcjo" && $0.kind == .cover }),
                  feed.singing.contains(where: { $0.key == "Acda1E6qjyc" }) else { throw SourceError.invalid }
        }
        let copy = try GuideRefresh.decode(JSONEncoder().encode(feed), now: seed.scheduleAt)
        guard copy == feed else { throw SourceError.invalid }
        if PublicInputs.latest {
            try await checkRecovery(captured, at: seed.scheduleAt)
        }
        result += "\nPASS · schedule, titles, clips, releases and cache"
    }

    /// Replay the same public responses against an older guide. Only the
    /// interruption is simulated. No network, fake video or invented URL.
    private func checkRecovery(_ pages: [GuideSource: String], at tick: Int64) async throws {
        let prior = Bulletin.bundled
        var progress = [Bulletin]()
        var lastCall = [GuideSource]()
        let summary = result
        let partial = await GuideRefresh.execute(from: prior, at: tick, force: false,
            publish: { progress.append($0) }) { source in
                lastCall.append(source)
                result = summary + "\nSimulated clip outage · request \(lastCall.count)"
                try await Task.sleep(nanoseconds: 70_000_000)
                if source == .clips { throw SourceError.unavailable }
                guard let page = pages[source] else { throw SourceError.invalid }
                return page
            }
        guard lastCall == GuideSource.allCases.filter({ $0 != .moreClips }),
              partial.updated == 4, partial.failures == ["烤肉"], partial.partial.isEmpty,
              progress.count == 4, progress.first?.scheduleAt == tick,
              progress.last == partial.feed, partial.feed.clips == prior.clips,
              partial.feed.clipsAt == prior.clipsAt else { throw SourceError.invalid }
        result = summary + "\nSimulated clip outage · 4 of 5 updated"
        try await Task.sleep(nanoseconds: 150_000_000)
        let encoder = JSONEncoder()
        let disk = try encoder.encode(partial.feed)
        let recovered = try GuideCache.recover(disk, now: tick + 1, over: prior)
        guard recovered.rejected.isEmpty, recovered.feed == partial.feed else { throw SourceError.invalid }
        lastCall = []
        let resumed = await GuideRefresh.execute(from: recovered.feed, at: tick + 1, force: false) { source in
            lastCall.append(source)
            try await Task.sleep(nanoseconds: 70_000_000)
            guard let page = pages[source] else { throw SourceError.invalid }
            return page
        }
        guard lastCall == [.clips, .moreClips], resumed.updated == 1,
              resumed.failures.isEmpty, resumed.partial.isEmpty, resumed.feed.clips.count == 40,
              resumed.feed.scheduleAt == tick, resumed.feed.clipsAt == tick + 1,
              !GuideRefresh.needsUpdate(resumed.feed, at: tick + 1) else { throw SourceError.invalid }
        result += "\nRestored · retried only 2 RSS pages · 40 unique clips"
        try await Task.sleep(nanoseconds: 120_000_000)
        let upgraded = try GuideCache.recover(encoder.encode(resumed.feed), now: tick + 1, over: .offline)
        var guide = Guide()
        guide.load(upgraded.feed)
        guard upgraded.rejected.isEmpty, Set(guide.items(.clip).map(\.id)).count == 40,
              guide.items(.live).first?.key == "HDUqeXNsOhk",
              let pin = prior.schedule.first(where: { $0.key == "FPcUV-QbusI" && $0.kind == .planned }),
              let song = guide.saved([pin]).first, song.key == pin.key, song.kind == .cover else {
            throw SourceError.invalid
        }
        result += "\nUpgraded premiere → cover · " + song.key
    }
}
