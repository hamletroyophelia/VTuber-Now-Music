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
        let seed = Bulletin.bundled
        let empty = Bulletin(schedule: [], clips: [], releases: [], scheduleAt: 0, clipsAt: 0, releasesAt: 0)
        var seen = [GuideSource]()
        let output = await GuideRefresh.execute(from: empty, at: FeedSeed.collected, force: true) { source in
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
            result = "Parsing \(seen.count) · \(source.rawValue) · \(data.count) bytes"
            try await Task.sleep(nanoseconds: 100_000_000)
            return page
        }
        result = "\(seen.count) sources, \(output.updated) sections\n" + output.message
        try await Task.sleep(nanoseconds: 80_000_000)
        let feed = output.feed
        let expected = seed.schedule + seed.clips + seed.releases
        let actual = feed.schedule + feed.clips + feed.releases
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
        guard seen == GuideSource.allCases, output.updated == 5, output.failures.isEmpty,
              actual.count == expected.count, differences.isEmpty else { throw SourceError.invalid }
        result += "\n\(feed.videos.count) MVs, \(feed.singing.count) singing shows"
        guard feed.videos.count == 14, feed.singing.count == 24,
              feed.videos.contains(where: { $0.key == "Y1OdONXfcjo" && $0.kind == .cover }),
              feed.singing.contains(where: { $0.key == "Acda1E6qjyc" }) else { throw SourceError.invalid }
        let copy = try GuideRefresh.decode(JSONEncoder().encode(feed), now: FeedSeed.collected)
        guard copy == feed else { throw SourceError.invalid }
        result += "\nPASS · schedule, titles, clips, releases and cache"
    }
}
