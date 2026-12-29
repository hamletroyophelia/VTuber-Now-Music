import Foundation

enum Endpoint: Equatable {
    case channel(String)
    case international(String)
    case spotify
    case songs(Artist, Int)

    var url: URL? {
        let raw: String
        switch self {
        case .channel(let id), .international(let id):
            guard Identifier.isChannel(id) else { return nil }
            let prefix = self == .channel(id) ? "ja/" : ""
            raw = "https://digitalcreators.jp/channel/\(prefix)\(id)/"
        case .spotify:
            raw = "https://kunesj.github.io/holo-spotify-stats/stats.json"
        case .songs(let person, let index):
            guard let path = try? PublicSongs.path(person, page: index) else { return nil }
            raw = PublicSongs.root + path
        }
        return URL(string: raw)
    }

    /// DigitalCreators moves some channels to a language-neutral canonical URL.
    /// Permit that one redirect only, for the same channel and exact HTTPS host.
    func allowsRedirect(to destination: URL) -> Bool {
        guard case .channel(let id) = self else { return false }
        return destination.absoluteString == Endpoint.international(id).url?.absoluteString
    }
}

enum FetchJob: Hashable {
    case channel(Artist)
    case audience
    case songs(Artist)

    var keys: [String] {
        switch self {
        case .channel(let person): return ["subs." + person.id, "views." + person.id]
        case .audience: return ["listeners", "followers"]
        case .songs(let person): return ["songs." + person.id]
        }
    }

    var ttl: TimeInterval { self == .audience ? 86_400 : 43_200 }

    func fresh(_ archive: Archive, at time: TimeInterval) -> Bool {
        keys.allSatisfy { archive.isFresh($0, at: time, ttl: ttl) }
    }

    static func jobs(for person: Artist?, metric: Metric, priority: Set<String>, people: [Artist]) -> [FetchJob] {
        if let person {
            var jobs: [FetchJob] = [.channel(person)]
            if !person.spotify.isEmpty { jobs.append(.audience) }
            if !person.chart.isEmpty { jobs.append(.songs(person)) }
            return jobs
        }
        if metric == .followers || metric == .listeners { return [.audience] }
        let ordered = people.filter { priority.contains($0.id) } + people.filter { !priority.contains($0.id) }
        if metric.isNow { return ordered.map { .channel($0) } }
        return ordered.filter { !$0.chart.isEmpty }.map { .songs($0) }
    }

    func fetch(people: [Artist], time: TimeInterval,
               request: (Endpoint) async throws -> Data) async throws -> Archive {
        let day = Day(floor(time / 86_400))
        var result: Archive
        switch self {
        case .channel(let person):
            let data = try await request(.channel(person.id))
            guard let text = String(data: data, encoding: .utf8) else { throw SourceError.invalid }
            result = try PublicHistory.channel(text, id: person.id, today: day)
            for metric in [Metric.subscribers, .views] where !result.series(person.id, metric).isEmpty {
                result.checked[metric.rawValue + "." + person.id] = time
            }
        case .audience:
            let data = try await request(.spotify)
            result = try PublicHistory.audience(data, people: people, today: day)
            for metric in [Metric.listeners, .followers] where !result.table(metric).isEmpty {
                result.checked[metric.rawValue] = time
            }
        case .songs(let person):
            var pages = [PublicSongs.Page]()
            for index in 0...PublicSongs.maxPages {
                try Task.checkCancellation()
                let data = try await request(.songs(person, index))
                guard let text = String(data: data, encoding: .utf8) else { throw SourceError.invalid }
                let page = try PublicSongs.parse(text, artist: person, page: index, today: day)
                pages.append(page)
                if !page.next { break }
            }
            let catalogue = try PublicSongs.finish(pages)
            result = Archive()
            result.catalogues[person.id] = catalogue.tracks
            if let total = catalogue.total {
                result.merge([day: Reading(total)], id: person.id, metric: .originals)
                result.checked[keys[0]] = time
            }
        }
        return result
    }
}
