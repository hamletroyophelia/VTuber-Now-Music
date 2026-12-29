import Foundation
#if canImport(VTuberKit)
@testable import VTuberKit
#endif

/// Shared by Swift Package tests and the isolated Cloud verification target.
/// Response fixtures below are synthetic. The snapshot checks read the app's
/// actual public archive. The application target never imports this file.
enum Checks {
    static let a = Artist(id: "UCaaaaaaaaaaaaaaaaaaaaaa", name: "A", alias: "Test A", official: "a",
                          chart: "a", spotify: "aaaaaaaaaaaaaaaaaaaaaa", color: "123456", avatar: "")
    static let b = Artist(id: "UCbbbbbbbbbbbbbbbbbbbbbb", name: "B", alias: "Test B", official: "b",
                          chart: "b", spotify: "bbbbbbbbbbbbbbbbbbbbbb", color: "654321", avatar: "")
    static let now = UTC.day("2026-12-29")!
    static let channelURL = "https://digitalcreators.jp/channel/ja/" + a.id + "/"
    static let channelHeader = "<link rel=\"canonical\" href=\"\(channelURL)\">"
    static let dates = #"var D=["2026\/12\/22","2026\/12\/29","2026\/12\/30"];"#
    static let profile = """
    <link rel="canonical" href="https://vtuber.lunaety.com/v/a/">
    <a href="https://www.youtube.com/channel/\(a.id)">A</a>
    <section id="sing"><iframe src="https://www.youtube.com/embed/Z1234567890?playsinline=1" title="Sing"></iframe></section>
    "rows":[{"id":"Z1234567890","title":"Sing [1]","day":"2026年1月3日"},{"id":"Z1234567891","title":"Sing 2","day":"2026年1月4日"}]
    <a href="/v/a/songs/">Songs</a>
    """
    static let page1 = """
    <link rel="canonical" href="https://vtuber.lunaety.com/v/a/songs/">
    <div data-kind="original"><a href="/mv/A1234567890/"><img alt=""/></a><a href="/mv/A1234567890/">A &amp; B</a>2026年3月22日</div>
    <div data-kind="cover"><a href="/mv/B1234567890/">Cover</a></div>
    <div data-kind="special"><a href="/mv/C1234567890/">Other</a></div>
    {"id":"A1234567890","initial":100},{"id":"B1234567890","initial":99}
    <a href="/v/a/songs/2/">2</a>
    """
    static let page2 = """
    <link rel="canonical" href="https://vtuber.lunaety.com/v/a/songs/2/">
    <div data-kind="original"><a href="/mv/A1234567890/">A &amp; B</a>2026年3月22日</div>
    <div data-kind="original"><a href="/mv/D1234567890/">Final</a></div>
    {"id":"A1234567890","initial":103},{"id":"D1234567890","initial":29}
    """
    static let spotify = """
    [
      {"id":"\(a.spotify)","stats":{"2026-12-29":{"monthlyListeners":11,"followers":99},"2026-12-28":{"monthlyListeners":12}}},
      {"id":"\(a.spotify)","stats":{"2026-12-29":{"monthlyListeners":11,"followers":78},"2026-12-27":{"followers":0}}},
      {"id":"\(b.spotify)","stats":{"2026-12-29":{"followers":45},"2026-12-30":{"monthlyListeners":1},"2026-02-29":{"followers":2}}}
    ]
    """

    struct Log {
        var total = 0
        var failures = [String]()
        mutating func check(_ ok: Bool, _ name: String) {
            total += 1
            if !ok { failures.append(name) }
        }
    }

    static func math() -> Log {
        var t = Log()
        t.check(UTC.day("1970-01-01") == 0 && UTC.iso(0) == "1970-01-01", "epoch")
        t.check(UTC.day("2000-02-29").map(UTC.iso) == "2000-02-29", "leap")
        t.check(UTC.day("2100-02-29") == nil && UTC.day("2026-02-29") == nil, "invalid leap")
        t.check(UTC.day("2026-13-01") == nil && UTC.day("2026-2-01") == nil, "invalid date")
        t.check(UTC.iso(now) == "2026-12-29" && now == 20816, "utc")
        // UTC days independently computed from Python's datetime.date.
        let boundaries = [(789, "1972-02-29"), (10956, "1999-12-31"), (11016, "2000-02-29"),
                          (11017, "2000-03-01"), (19782, "2024-02-29"), (24855, "2038-01-19"),
                          (47481, "2099-12-31"), (47540, "2100-02-28"), (47541, "2100-03-01"),
                          (84065, "2200-03-01"), (120589, "2300-03-01"), (157113, "2400-02-29"),
                          (157114, "2400-03-01"), (2932896, "9999-12-31")]
        for (day, iso) in boundaries {
            t.check(UTC.iso(day) == iso && UTC.day(iso) == day, "civil day " + iso)
        }
        t.check(UTC.iso(-1) == "1969-12-31" && UTC.iso(Int.max) == "—", "formatting boundaries")
        t.check(Format.full(2_906_563_168) == "2,906,563,168", "64-bit value")
        t.check(Format.compact(-15000) == "−1.5 万" && Format.compact(100_000_000) == "1 亿", "compact")
        t.check(Format.compact(0, signed: true) == "0", "true zero")
        t.check(Identifier.isChannel(a.id) && !Identifier.isChannel("UC../malicious"), "strict channel")
        t.check(!Identifier.isSlug("../abc") && !Identifier.isVideo("ABCDEFGHIJ?"), "strict URL")
        t.check(Endpoint.channel(a.id).allowsRedirect(to: Endpoint.international(a.id).url!), "allowed redirect")
        t.check(!Endpoint.channel(a.id).allowsRedirect(to: Endpoint.international(b.id).url!), "wrong artist redirect")
        t.check(!Endpoint.channel(a.id).allowsRedirect(to: URL(string: "https://example.com")!), "foreign redirect")
        t.check(Endpoint.channel("bad").url == nil && Endpoint.songs(a, 11).url == nil, "invalid endpoint")
        var data = Archive()
        data.merge([1: Reading(0), 8: Reading(4), 31: Reading(9, monthly: 7)], id: a.id, metric: .views)
        data.merge([8: Reading(0), 31: Reading(11)], id: a.id, metric: .views)
        data.merge([7: Reading(5)], id: b.id, metric: .subscribers)
        let history = data.series(a.id, .views)
        t.check(history.count == 3 && history[8]?.value == 0, "historical merge")
        t.check(data.available(for: a.id) == [.views] && data.available(for: b.id) == [.subscribers], "independent fields")
        t.check(Board(.now, data, [a, b]).dates == [8], "exact weekly pair")
        let month = Board(Filter(metric: .views, growth: true), data, [a, b])
        t.check(month.standings(on: 31).first?.total == 9 && month.standings(on: 31).first?.score == 7, "report pair")
        t.check(history[31]?.value == 11, "latest point kept")
        let sample = Trend(history, through: 31, recent: true)
        t.check(sample.points.map(\.day) == [1, 8, 31], "inclusive window")
        t.check(sample.nearest(to: -.infinity) == nil && sample.nearest(to: 2) == 31, "cursor bounds")
        let split = Trend([1: Reading(10), 3: Reading(0), 4: Reading(30)], through: nil, recent: true)
        t.check(split.hasReportedDrop(.views) && split.hasReportedDrop(.originals), "retained cumulative drop")
        t.check(!split.hasReportedDrop(.listeners) && !split.hasReportedDrop(.followers), "audience is not a view counter")
        t.check(!sample.hasReportedDrop(.views), "gaps do not imply a drop")
        let chart = split.plot(selected: 3, relative: true)
        t.check(chart.low == -10 && chart.high == 20 && abs(chart.axis - 2.0 / 3.0) < 0.0001, "diverging axis")
        t.check(chart.bars.map(\.id) == [0, 2, 3] && chart.bars.map(\.opacity) == [0.54, 1, 0.23], "gap geometry")
        t.check(split.nearest(to: 0.3) == 3, "later tie")
        let dense = Trend([0: Reading(5), 1: Reading(7), 190: Reading(0)], through: nil, recent: false)
        t.check(dense.plot(selected: 0, relative: false).bars.first?.day == 0, "selected bucket")
        let pair = Comparison(history, [1: Reading(3), 3: Reading(4), 31: Reading(10)], recent: true)
        t.check(pair.points == [Point(day: 1, total: -3), Point(day: 31, total: 1)], "comparison intersection")
        let missing = Comparison(history, [:], recent: false)
        t.check(missing.points.isEmpty, "empty intersection")
        data.merge([2: Reading(30), 32: Reading(40)], id: a.id, metric: .originals)
        data.merge([1: Reading(20), 31: Reading(30)], id: b.id, metric: .originals)
        let all = Board(Filter(metric: .originals), data, [a,b])
        let last = all.standings(on: 32).last
        t.check(last?.pending == true && last?.observed == 31 && last?.change == nil, "yesterday label")
        let increase = Board(Filter(metric: .originals, growth: true), data, [a,b])
        t.check(increase.standings(on: 32).map(\.id) == [a.id], "never infer growth")
        t.check(all.standings(on: 3).isEmpty, "no historical fallback")
        var playback = Playback(all)
        playback.start()
        t.check(playback.date == 31 && playback.running, "replay start")
        playback.tick()
        t.check(playback.date == 32 && !playback.running && playback.previous == 31, "replay end")
        playback.start()
        playback.toggle(b.id)
        playback.tick()
        t.check(playback.date == 31 && playback.expanded == b.id && !playback.running, "expand pauses")
        playback.play()
        t.check(playback.running && !playback.canResume && playback.expanded == nil, "resume")
        playback.pause()
        t.check(playback.canResume && !playback.running, "pause")
        playback.seek(0)
        t.check(playback.date == 31 && playback.adjacent(-1) == nil, "invalid manual date")
        var app = Dashboard()
        app.jump(.search)
        let search = DirectoryPosition(term: "Suisei", page: 1, category: .karaoke, songsOnly: true)
        app.directory = search
        app.open(.profile(a, .originals))
        app.route = nil
        t.check(app.directory == search, "restore work category on return")
        app.jump(.now)
        t.check(app.directory == DirectoryPosition(), "search does not filter Now")
        app.directory.term = "a"
        let pairView = ComparisonPosition(field: .followers, first: b, second: a, recent: false, selected: 8)
        app.comparison = pairView
        app.open(.profile(b, .followers))
        app.jump(.search)
        t.check(app.directory == search, "independent directory positions")
        app.jump(.now)
        t.check(app.comparison == pairView && app.directory.term == "a", "restore pair, date and directory")
        data.checked["channel"] = 100
        t.check(!data.isFresh("channel", at: 99, ttl: 10), "future timestamp")
        t.check(data.isFresh("channel", at: 109, ttl: 10) && !data.isFresh("channel", at: 110, ttl: 10), "cache boundary")
        var corrected = Archive()
        corrected.checked["channel"] = 90
        data.merge(corrected)
        t.check(data.isFresh("channel", at: 91, ttl: 10) && !data.isFresh("channel", at: 100, ttl: 10),
                "successful update repairs a future timestamp after a clock correction")
        t.check(Reading(9, monthly: 10).monthly == nil, "impossible report")
        t.check(artistJobs() == [.channel(b), .channel(a)], "priority order")
        return t
    }

    private static func artistJobs() -> [FetchJob] {
        FetchJob.jobs(for: nil, metric: .views, priority: [b.id], people: [a,b])
    }

    static func snapshot(_ data: Archive) -> Log {
        var t = Log()
        let people = Library.people
        t.check(people.count == 76 && Set(people.map(\.id)).count == people.count, "channel identity")
        t.check(data.count == 11_164 && data.checked.isEmpty, "public historical observations")
        t.check(data.catalogues.values.reduce(0) { $0 + $1.count } == 503, "public works")
        t.check(data.catalogues.values.allSatisfy { Set($0.map(\.id)).count == $0.count }, "unique works per artist")
        for (metric, total, day, coverage) in [(Metric.subscribers, 2569, now, 56), (.views, 2569, now, 56),
                                               (.listeners, 2920, now - 2, 73), (.followers, 2920, now - 2, 73),
                                               (.originals, 186, now, 62)] {
            let table = data.table(metric).values
            t.check(table.reduce(0) { $0 + $1.count } == total && table.filter { $0[day] != nil }.count == coverage,
                    "actual observation coverage for " + metric.rawValue)
        }
        let star = "UC5CwaMl1eIgY8h02uZw7u8A"
        t.check(data.series(star, .listeners)[now-2]?.value == 1_018_525
                && data.series(star, .followers)[now-2]?.value == 700_038, "dated Spotify values")
        t.check(data.series(star, .originals)[now-2]?.value == 603_843_398
                && data.series(star, .originals)[now-1] == nil
                && data.series(star, .originals)[now]?.value == 604_556_198, "no interpolated original-song day")
        t.check(data.series(star, .views)[now-4]?.value == 1_450_327_216
                && data.series(star, .views)[now]?.value == 1_879_650_441, "keep the reported dip")
        let gura = "UCoSrY_IQQVpmIRZ9Xf-y93g"
        t.check(data.series(gura, .listeners)[now-2]?.value == 167_202 && data.series(gura, .originals).isEmpty,
                "unavailable original songs do not mask listeners")
        t.check(data.available(for: "UC8eitCE9Z6EwUCs-VUi1blg") == [.subscribers, .views], "channel only")
        return t
    }

    static func sources() async throws -> Log {
        var t = Log()
        let partial = channelHeader + dates + "var U=[9,10,20];var V=[92];"
        let subs = try PublicHistory.channel(partial, id: a.id, today: now)
        t.check(subs.available(for: a.id) == [.subscribers] && subs.series(a.id, .subscribers).count == 2, "only subs")
        let onlyViews = channelHeader + dates + #"var U=[null,-2,120];var V=["0",2345678987,null];"#
        let views = try PublicHistory.channel(onlyViews, id: a.id, today: now)
        t.check(views.available(for: a.id) == [.views] && views.series(a.id, .views)[now]?.value == 2_345_678_987, "only views")
        let unknown = channelHeader + dates + #"var V=[true,9007199254740992,0];"#
        t.check((try? PublicHistory.channel(unknown, id: a.id, today: now)) == nil, "reject booleans and overflow")
        t.check((try? PublicHistory.channel(partial, id: b.id, today: now)) == nil, "verify canonical")
        let report = channelHeader + """
        var D=["2026/12/29"];var U=[1000];var V=[1500];
        <table class="static-data-table">
        <tr><td>登録者数</td><td>1,000</td></tr><tr><td>　30日増減</td><td>−90</td></tr>
        <tr><td>再生数</td><td>1,501</td></tr><tr><td>30日増減</td><td>9</td></tr></table>
        """
        let published = try PublicHistory.channel(report, id: a.id, today: now)
        t.check(published.series(a.id, .subscribers)[now]?.monthly == -90, "published decrease")
        t.check(published.series(a.id, .views)[now]?.monthly == nil, "report mismatch")
        let audience = try PublicHistory.audience(Data(spotify.utf8), people: [a,b], today: now)
        t.check(audience.series(a.id, .listeners).count == 2 && audience.series(a.id, .followers)[now] == nil, "duplicate metric conflict")
        t.check(audience.series(a.id, .followers)[now-2]?.value == 0, "explicit follower zero")
        t.check(audience.available(for: b.id) == [.followers] && audience.series(b.id, .followers).count == 1, "independent followers")
        let profileResult = try await PublicSongs.parse(profile, artist: a, page: 0, today: now)
        let first = try await PublicSongs.parse(page1, artist: a, page: 1, today: now)
        let second = try await PublicSongs.parse(page2, artist: a, page: 2, today: now)
        t.check(profileResult.next && profileResult.tracks.count == 2, "sing anchor")
        t.check(first.next && !second.next && first.tracks.count == 3, "catalogue pagination")
        t.check(first.tracks.first?.title == "A & B" && first.tracks.first?.day == UTC.day("2026-03-22"), "song title and day")
        t.check((try? await PublicSongs.parse(profile, artist: b, page: 0, today: now)) == nil, "artist identity")
        t.check((try? PublicSongs.finish([profileResult, first])) == nil, "no partial total")
        let catalogue = try PublicSongs.finish([profileResult, first, second])
        t.check(catalogue.tracks.count == 6 && catalogue.total == 132, "deduplicate overlap")
        t.check(catalogue.tracks.filter(Category.karaoke.includes).count == 2 && catalogue.tracks.filter(Category.cover.includes).count == 1, "categories")
        t.check(catalogue.tracks.filter(Category.all.includes).count == 6 && catalogue.tracks.filter(Category.original.includes).count == 2, "unknown only in all")
        let missing = page2.replacingOccurrences(of: #""initial":29"#, with: #""initial":null"#)
        let missingPage = try await PublicSongs.parse(missing, artist: a, page: 2, today: now)
        let noTotal = try PublicSongs.finish([profileResult, first, missingPage])
        t.check(noTotal.total == nil && noTotal.tracks.count == 6, "missing count")
        let conflict = page2.replacingOccurrences(of: "data-kind=\"original\"", with: "data-kind=\"cover\"")
        let wrong = try await PublicSongs.parse(conflict, artist: a, page: 2, today: now)
        t.check((try? PublicSongs.finish([profileResult, first, wrong])) == nil, "conflicting category")
        let end = page2.replacingOccurrences(of: "/songs/2/", with: "/songs/10/") + "<a href=\"/v/a/songs/11/\">next</a>"
        t.check((try? await PublicSongs.parse(end, artist: a, page: 10, today: now)) == nil, "page cap")
        let time = Double(now) * 86_400 + 327
        let jobs = FetchJob.jobs(for: a, metric: .views, priority: [], people: [a,b])
        let result = await Refresh.execute(jobs: jobs, cached: Archive(), people: [a,b],
                                           now: { time }, progress: { _, _ in }) { endpoint in
            switch endpoint {
            case .channel, .videos: return Data(partial.utf8)
            case .spotify: throw SourceError.unavailable
            case .songs(_, 0): return Data(profile.utf8)
            case .songs(_, 1): return Data(page1.utf8)
            case .songs(_, 2): return Data(page2.utf8)
            default: throw SourceError.invalid
            }
        }
        t.check(result.update.series(a.id, .originals)[now]?.value == 132 && result.update.catalogues[a.id]?.count == 6, "completed fetch")
        t.check(result.update.available(for: a.id) == [.subscribers, .originals], "isolated failure")
        t.check(result.update.checked["listeners"] == nil && result.update.checked["views." + a.id] == nil, "no failed markers")
        t.check(!FetchJob.channel(a).fresh(result.update, at: time + 10), "retry missing half")
        t.check(FetchJob.songs(a).fresh(result.update, at: time + 43199) && !FetchJob.songs(a).fresh(result.update, at: time + 43200), "song expiry")
        let encoded = try JSONEncoder().encode(CacheEnvelope(archive: result.update))
        let decoded = try CacheEnvelope.decode(encoded, people: [a,b], today: now)
        t.check(decoded == result.update, "persistent roundtrip")
        t.check((try? CacheEnvelope.decode(encoded, people: [b], today: now)) == nil, "unknown cached artist")
        t.check((try? CacheEnvelope.decode(encoded, people: [a,b], today: now-1)) == nil, "future archive")
        var earlier = published
        let failures = await Refresh.execute(jobs: jobs, cached: published, people: [a,b],
                                             now: { time }, progress: { _, _ in }) { _ in throw SourceError.throttled }
        earlier.merge(failures.update)
        t.check(earlier == published && !failures.message.isEmpty, "offline retains data")
        let combined = try await FetchJob.channel(a).fetch(people: [a,b], time: time) { endpoint in
            switch endpoint {
            case .videos: return Data(onlyViews.utf8)
            case .channel: return Data(partial.utf8)
            default: throw SourceError.invalid
            }
        }
        t.check(combined.available(for: a.id) == [.subscribers, .views], "separate page metrics")
        t.check(combined.series(a.id, .views)[now]?.value == 2_345_678_987, "fallback preserves primary")
        let proper = URL(string: "https://digitalcreators.jp/channel/\(a.id)/videos")!
        t.check(Endpoint.videos(a.id).allowsRedirect(to: proper) && !Endpoint.videos(b.id).allowsRedirect(to: proper), "typed video redirect")
        var requests = [Endpoint]()
        let blocked = await Refresh.execute(jobs: [.channel(a), .channel(b), .audience], cached: Archive(),
                                            people: [a,b], now: { time }, progress: { _, _ in }) { endpoint in
            requests.append(endpoint)
            if endpoint == .spotify { return Data(spotify.utf8) }
            throw SourceError.throttled
        }
        t.check(requests == [.videos(a.id), .spotify] && blocked.update.available(for: a.id).contains(.listeners), "one host limited")
        t.check(blocked.message.contains("受限来源"), "explain rate limit to the user")
        t.check(FetchJob.audience.fresh(blocked.update, at: time + 86_399) && !FetchJob.audience.fresh(blocked.update, at: time + 86_400), "audience expiry")
        for reason in [SourceError.throttled, .restricted] {
            requests.removeAll()
            let limited = await Refresh.execute(jobs: [.channel(a), .channel(b), .audience], cached: Archive(),
                                                people: [a,b], now: { time }, progress: { _, _ in }) { endpoint in
                requests.append(endpoint)
                switch endpoint {
                case .videos(let id) where id == a.id: return Data(onlyViews.utf8)
                case .channel(let id) where id == a.id: throw reason
                case .spotify: return Data(spotify.utf8)
                default: throw SourceError.invalid
                }
            }
            t.check(requests == [.videos(a.id), .channel(a.id), .spotify], "limited fallback stops this host")
            t.check(limited.update.series(a.id, .views)[now]?.value == 2_345_678_987
                    && limited.update.checked["subs." + a.id] == nil
                    && limited.update.available(for: a.id).contains(.listeners), "keep available fields after limited fallback")
        }

        let backup = """
        {"now_channel_days_v1":{"\(a.id)":[[\(now-1),123,null],[\(now),456,500,{"views":[500,-8]}],[\(now+1),900,10]]},
        "hm_listener_history_v1":{"series":{"\(a.spotify)":[[\(now),40],[\(now-1),30]]}},
        "music_original_a":{"points":[[\(now),70],[\(now-1),90]]},"unrelated_key":"ignored"}
        """
        let recovered = try HistoryExchange.imported(Data(backup.utf8), existing: subs, people: [a,b], today: now)
        t.check(recovered.series(a.id, .subscribers).count == 1 && recovered.series(a.id, .subscribers)[now-1]?.value == 123, "non-destructive import")
        t.check(recovered.series(a.id, .views)[now-1] == nil && recovered.series(a.id, .views)[now]?.monthly == -8, "null and report import")
        t.check(recovered.series(a.id, .listeners)[now]?.value == 40 && recovered.series(a.id, .originals)[now]?.value == 70, "legacy IDs")
        t.check(recovered.count == 6 && recovered.checked.isEmpty, "no extra import")
        let backupData = try HistoryExchange.export(result.update)
        let restored = try HistoryExchange.imported(backupData, existing: Archive(), people: [a,b], today: now)
        t.check(restored.records == result.update.records && restored.catalogues.isEmpty && restored.checked.isEmpty, "export is history only")
        let duplicate = try HistoryExchange.imported(backupData, existing: restored, people: [a,b], today: now)
        t.check(duplicate.count == 0, "repeated import")
        let bad = Data("{}".utf8)
        t.check((try? HistoryExchange.imported(bad, existing: Archive(), people: [a,b], today: now)) == nil, "unknown backup")
        var library = result.update
        library.catalogues[b.id] = catalogue.tracks
        let hits = try await SongMatch.search(library, people: [a,b], term: "", category: .all)
        t.check(hits.count == 6, "collaboration search dedup")
        let filtered = try await SongMatch.search(library, people: [a,b], term: "Test B", category: .karaoke)
        t.check(filtered.count == 2 && filtered.allSatisfy { $0.artist == b }, "match aliases then dedup")
        let query = try await SongMatch.search(library, people: [a,b], term: "final", category: .cover)
        t.check(query.isEmpty, "category exclusion")

        var hub = Dashboard()
        hub.install(library)
        hub.toggleFollow(a)
        hub.jump(.music)
        hub.select(2)
        t.check(hub.following == [a.id] && hub.active.filter.metric == .followers, "shared follow and independent boards")
        hub.jump(.now)
        t.check(hub.active.filter == .now && hub.artists == 2, "restore tabs")
        hub.toggleFollow(a)
        t.check(hub.following.isEmpty, "unfollow")
        return t
    }
}
