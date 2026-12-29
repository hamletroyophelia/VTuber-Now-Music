import Foundation
import SwiftUI

/// Independent regression check for the recorded 2026-12-29 public responses.
/// prepare_public.py supplies Excerpts. Never include this entry in VTuber.
@main
struct PublicCheckApp: App {
    var body: some Scene { WindowGroup { PublicReport() } }
}

private struct PublicReport: View {
    @State private var result = "Checking"
    var body: some View {
        VStack(spacing: 12) {
            Text("Swift · public metadata").font(.headline)
            Text(result).font(.footnote)
        }
        .padding()
        .task {
            do { try await replay() }
            catch { result += "\nERROR \(error)" }
        }
    }

    private func replay() async throws {
        let id = "UC5CwaMl1eIgY8h02uZw7u8A"
        guard let artist = Library.byID[id], let day = UTC.day("2026-12-29") else {
            throw SourceError.identity
        }
        let overview = try PublicHistory.channel(Excerpts.channel, id: id, today: day)
        guard overview.series(id, .views).keys.max() == day - 1 else { throw SourceError.invalid }
        result = "\(artist.name) · UTC 2026-12-29\nOverview through 12-28"
        try await Task.sleep(nanoseconds: 100_000_000)

        // The network boundary is the only substitution. Use the application's
        // job order, parser, rate/expiry logic, merge and cache envelope.
        let stamp = Double(day) * 86_400 + 12_000
        let jobs = FetchJob.jobs(for: artist, metric: .listeners, priority: [], people: [artist])
        let pages = [Excerpts.profile, Excerpts.songs1, Excerpts.songs2]
        var order = [String]()
        let refreshed = await Refresh.execute(jobs: jobs, cached: Archive(), people: [artist],
                                              now: { stamp }, progress: { _, _ in }) { endpoint in
            try await Task.sleep(nanoseconds: 90_000_000)
            switch endpoint {
            case .videos(let channel) where channel == id:
                order.append("videos")
                return Data(Excerpts.videos.utf8)
            case .spotify:
                order.append("audience")
                return Data(Excerpts.audience.utf8)
            case .songs(let current, let n) where current.id == id && pages.indices.contains(n):
                order.append("songs\(n)")
                return Data(pages[n].utf8)
            default:
                throw SourceError.unavailable
            }
        }
        guard order == ["videos", "audience", "songs0", "songs1", "songs2"],
              jobs.count == 3, refreshed.update.checked.count == 5 else {
            result += "\n\(refreshed.message)\n\(order)"
            throw SourceError.unavailable
        }
        let bytes = try JSONEncoder().encode(CacheEnvelope(archive: refreshed.update))
        let archive = try CacheEnvelope.decode(bytes, people: [artist], today: day)
        let expected: [(Metric, Day, Count)] = [
            (.subscribers, day, 2_940_000), (.views, day, 1_879_650_441),
            (.listeners, day - 2, 1_018_525), (.followers, day - 2, 700_038),
            (.originals, day, 604_556_198)
        ]
        for (field, date, value) in expected {
            guard archive.series(id, field)[date]?.value == value else { throw SourceError.invalid }
            result += "\n\(UTC.iso(date).suffix(5))  \(field.label)  \(Format.full(value))"
        }
        guard let songs = archive.catalogues[id], songs.count == 156,
              songs.filter({ $0.kind == .original }).count == 46 else { throw SourceError.invalid }
        result += "\n156 works · 46 originals · 5 source fields"

        var calls = 0
        let second = await Refresh.execute(jobs: jobs, cached: archive, people: [artist],
                                           now: { stamp + 30 }, progress: { _, _ in }) { _ in
            calls += 1
            throw SourceError.unavailable
        }
        guard calls == 0, second.update.count == 0 else { throw SourceError.invalid }
        result += "\nJSON round trip · 0 repeat requests"

        var history = try await Library.bootstrap()
        let before = history.count
        history.merge(archive)
        guard history.count >= before else { throw SourceError.invalid }
        for (field, date, value) in expected {
            let board = Board(Filter(metric: field), history, Library.people)
            guard board.standings(on: date).first(where: { $0.id == id })?.total == value else {
                result += "\nUnexpected total for \(field.label)"
                throw SourceError.invalid
            }
            let trend = Trend(history.series(id, field), through: date, recent: true)
            guard trend.points.last?.total == value else { throw SourceError.invalid }
            try await Task.sleep(nanoseconds: 75_000_000)
        }
        result += "\n\(before) → \(history.count) stored observations\n5 boards and trends · PASS"
    }
}
