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
        let placeholder = Board(.now, Archive(), [])
        t.check(placeholder.population == 0 && placeholder.dates.isEmpty && placeholder.frames.isEmpty &&
                placeholder.latest == nil && placeholder.initial == nil && placeholder.peak == 1,
                "unopened board retains the empty timeline semantics")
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

    static func snapshot(_ data: Archive, progress: (String) async throws -> Void = { _ in }) async throws -> Log {
        var t = Log()
        try await progress("catalogue before history")
        let people = Library.people
        t.check(people.count == 77 && Set(people.map(\.id)).count == people.count, "channel identity")
        let works = try await Library.bootstrap(.works)
        t.check(works.records.isEmpty && works.catalogues == data.catalogues, "open shows without statistical history")
        var reader = Dashboard()
        reader.archive = works
        reader.guide.load(.bundled, archive: works)
        t.check(reader.guide.works.count == 451 && reader.guide.items(.clip).count == 20,
                "all works and translated clips available before any chart")
        if let recording = reader.guide.items(.karaoke).first {
            reader.keepWork(recording)
            reader.toggleBookmark(recording)
        }
        try await progress("deferred history")
        let history = try await Library.bootstrap(.history)
        t.check(history.catalogues.isEmpty && history.count == 11_164, "independent history request")
        try await progress("archive merge")
        reader.archive.addBundledHistory(history)
        t.check(reader.archive == data, "deferred and full archives match")
        t.check(reader.selectedWork != nil && reader.bookmarks.first == reader.selectedWork,
                "opening history preserves the mini bar and saved work")
        let localID = "UC5CwaMl1eIgY8h02uZw7u8A"
        let localDay = UTC.day("2026-12-29")!
        try await progress("device corrections")
        var device = works
        device.merge([localDay: Reading(1), localDay + 1: Reading(0)], id: localID, metric: .views)
        device.checked["views." + localID] = 1234
        device.catalogues[localID] = []
        device.addBundledHistory(history)
        let values = device.series(localID, .views)
        t.check(values[localDay]?.value == 1 && values[localDay + 1]?.value == 0 &&
                values[localDay - 1] == data.series(localID, .views)[localDay - 1],
                "device corrections and new real zeros survive the first chart")
        t.check(device.checked["views." + localID] == 1234 && device.catalogues[localID]?.isEmpty == true,
                "loading history preserves refreshed catalogues and check times")
        t.check(data.count == 11_164 && data.checked.isEmpty, "public historical observations")
        t.check(data.catalogues.values.reduce(0) { $0 + $1.count } == 503, "public works")
        t.check(data.catalogues.values.allSatisfy { Set($0.map(\.id)).count == $0.count }, "unique works per artist")
        if let (id, picks) = data.catalogues.first(where: { $0.value.count > 2 }) {
            var local = Archive(), restored = Archive()
            let cutoff = TimeInterval(FeedSeed.collected)
            restored.catalogues[id] = picks
            local.catalogues[id] = [picks[1]]
            local.checked["songs." + id] = cutoff - 3600
            restored.restoreOverBundle(local, now: cutoff)
            t.check(restored.catalogues[id]?.count == picks.count && restored.checked == local.checked, "restore old catalogue and retain newer picks")
            local.checked["songs." + id] = cutoff + 60
            restored.restoreOverBundle(local, now: cutoff + 60)
            t.check(restored.catalogues[id] == [picks[1]], "complete newer catalogue takes precedence")
            local.catalogues[id] = [Song(id: picks[0].id, title: "動画を見る ›", kind: .cover, day: nil, views: nil)]
            restored.catalogues[id] = picks
            restored.restoreOverBundle(local, now: cutoff + 60)
            t.check(restored.catalogues[id]?.contains(picks[0]) == true && restored.checked.isEmpty, "replace legacy watch labels by video ID")
        } else { t.check(false, "expected artist with three published songs") }
        try await progress("historical coverage")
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
        try await progress("retained Dec 29 guide")
        var menu = Dashboard()
        menu.archive = data
        menu.guide.load(.bundled, archive: data)
        try await Task.sleep(nanoseconds: 25_000_000)
        let guide = menu.guide
        t.check(!menu.isBoard && menu.browse.filter == .home, "content entry")
        t.check(guide.items(.live).count == 7 && guide.items(.planned).count == 16 && guide.items(.archive).count == 17, "schedule coverage")
        t.check(guide.items(.clip).count == 20 && guide.items(.release).count == 5, "curated feeds")
        t.check(guide.works.count == 451 && guide.all.count == 516 && Set(guide.all.map(\.id)).count == 516, "one card per video")
        t.check(guide.items(.original).count == 163 && guide.items(.cover).count == 157 &&
                guide.items(.karaoke).count == 114 && guide.items(.mv).count == 337, "music sections")
        t.check(guide.items(.mv).first?.artistIDs.count == 4 && guide.items(.mv).first?.key == "Y1OdONXfcjo", "credit co-performers")
        t.check(guide.items(.karaoke).first?.id == "noDa7fV9yew", "latest singing video")
        try await Task.sleep(nanoseconds: 25_000_000)
        t.check(guide.all.allSatisfy(\.valid) && guide.all.allSatisfy { !$0.headline.contains("動画を見る") }, "verified program identifiers")
        t.check(Program.time(FeedSeed.collected) == "2026-12-29 22:10", "CST recorded time")
        t.check(guide.items(.planned).first?.key == "HZTWUWq808U" && guide.items(.planned).first?.date == "2026-12-29 23:30", "next stream first")
        t.check(guide.items(.release).first?.destination?.absoluteString == "https://hololive.hololivepro.com/en/music/891/", "publisher release")
        try await Task.sleep(nanoseconds: 25_000_000)
        t.check(guide.search("宵夜烤肉鋪").first?.key == "yCXDwSNGUjU" && guide.search("翻唱").count >= 157, "credit and category search")
        try await progress("credits and translator names")
        try await checkCredits(guide, data, &t)
        try await progress("Jan 1 schedule")
        try await checkCurrentGuide(data, &t, progress: progress)
        try await progress("program destinations and saved work")
        t.check(guide.search("索菲婭").first?.origin == "WzIIgU45u-M" && guide.search("no-match-3745561").isEmpty, "clip original")
        try await Task.sleep(nanoseconds: 25_000_000)
        t.check(guide.search("歌会").contains { $0.key == "noDa7fV9yew" }, "singing synonym")
        try await Task.sleep(nanoseconds: 25_000_000)
        if let work = guide.items(.cover).first, let show = guide.items(.karaoke).first,
           let live = guide.items(.live).first {
            menu.keepWork(work)
            menu.jump(.music)
            menu.jump(.now)
            t.check(menu.selectedWork == work && menu.bookmarks.isEmpty, "selection crosses tabs without bookmarking")
            menu.keepWork(live)
            t.check(menu.selectedWork == work, "a broadcast cannot replace the chosen song")
            menu.keepWork(show)
            let bytes = try JSONEncoder().encode(menu.selectedWork)
            var reopened = Dashboard()
            reopened.keepWork(try JSONDecoder().decode(Program.self, from: bytes))
            t.check(reopened.selectedWork == show && show.destination != nil, "restore the selected singing show")
            var invalid = show
            invalid.title = ""
            reopened.keepWork(invalid)
            t.check(reopened.selectedWork == show, "invalid local entry is ignored")
            menu.toggleBookmark(show)
            menu.keepWork(nil)
            t.check(menu.selectedWork == nil && menu.bookmarks == [show], "clearing selection preserves saved shows")
            menu.toggleBookmark(show)
        } else { t.check(false, "expected a song, a singing show and a broadcast") }
        try await Task.sleep(nanoseconds: 25_000_000)
        if var clip = guide.items(.clip).first {
            menu.toggleBookmark(clip)
            t.check(menu.bookmarks.count == 1 && guide.saved(menu.bookmarks) == [clip], "bookmark")
            menu.toggleBookmark(clip)
            t.check(menu.bookmarks.isEmpty, "remove bookmark")
            t.check(clip.originalURL != clip.destination && clip.articleURL?.absoluteString == "https://holo-clips.com/archives/727135", "three distinct clip destinations")
            clip.origin = clip.key
            t.check(!clip.valid && clip.originalURL == nil, "no circular source")
            clip.origin = "https://example.test/"
            t.check(!clip.valid && clip.originalURL == nil, "refuse foreign source")
        }
        menu.browse.filter = .clip
        menu.jump(.music)
        t.check(!menu.isBoard && menu.browse.filter == .discover, "music content entry")
        menu.browse.filter = .karaoke
        t.check(menu.music.date == nil && menu.now.date == nil && menu.followers.date == nil, "browsing does not precompute charts")
        try await Task.sleep(nanoseconds: 25_000_000)
        menu.showChart(true)
        t.check(menu.isBoard && !menu.music.rows.isEmpty && menu.now.date == nil && menu.followers.date == nil, "load only opted-in chart")
        let previous = menu.music.adjacent(-1)
        menu.active.seek(previous)
        try await Task.sleep(nanoseconds: 25_000_000)
        menu.select(2)
        t.check(!menu.followers.rows.isEmpty && menu.music.date == previous, "followers load independently")
        menu.select(1)
        menu.showChart(false)
        menu.showChart(true)
        t.check(previous != nil && menu.active.date == previous, "return preserves chart position")
        menu.jump(.now)
        t.check(!menu.isBoard && menu.browse.filter == .clip, "preserve Now section")
        menu.jump(.music)
        t.check(!menu.isBoard && menu.browse.filter == .karaoke, "preserve Music section")
        return t
    }

    private static func checkCurrentGuide(_ data: Archive, _ t: inout Log,
                                          progress: (String) async throws -> Void) async throws {
        var menu = Dashboard()
        let feed = Bulletin.offline
        let tick = feed.scheduleAt
        menu.archive = data
        menu.installGuide(feed, archive: data)
        let guide = menu.guide
        t.check(Program.time(tick) == "2027-01-01 09:14", "new observation uses Beijing time")
        t.check(guide.items(.live).count == 9 && guide.items(.planned).count == 29, "only new live and upcoming flags")
        t.check(guide.items(.clip).count == 40 && guide.items(.release).count == 5 &&
                guide.items(.archive).count == 25, "past programs survive an updated bundle")
        t.check(guide.items(.mv).count == 340 && guide.items(.karaoke).count == 120 &&
                guide.works.count == 460, "catalogue plus latest music by exact identity")
        t.check(guide.all.count == 567 && Set(guide.all.map(\.id)).count == 567, "one result per work, episode or clip")
        t.check(guide.all.first { $0.key == "fNng7jK7k7s" }?.kind == .karaoke &&
                guide.items(.archive).contains { $0.key == "fNng7jK7k7s" }, "one searchable singing replay, both categories")
        t.check(guide.items(.clip).first?.artistIDs.count == 4 && guide.search("戌神沁音").contains { $0.id == "rnMjdsdzWKw" },
                "translator's four participants mapped without parsing the title")
        t.check(guide.items(.mv).first?.key == "FPcUV-QbusI" && guide.items(.karaoke).first?.key == "voyC1Tu_NEs",
                "both latest discovery sources visible")
        t.check(guide.items(.mv).first { $0.key == "Y1OdONXfcjo" }?.artistIDs.count == 4,
                "small discovery result never drops collaboration credits")
        t.check(guide.items(.planned).prefix(2).map(\.key) == ["j-9u-4EGz5M", "wJucq5sGT7E"], "ties sorted by stable video id")
        if let replay = guide.items(.archive).first(where: { $0.key == "fNng7jK7k7s" }),
           let recording = guide.items(.karaoke).first(where: { $0.key == replay.key }) {
            t.check(guide.saved([replay, recording]) == [replay, recording], "pins keep the requested surface and timestamp")
        } else { t.check(false, "missing singing replay pair") }
        try await progress("categories and exact identifiers")
        t.check(guide.search("MV").filter { $0.kind.isMV }.count == guide.items(.mv).count, "case insensitive MV label")
        t.check(guide.search("直播").filter { $0.kind == .live }.count == 9, "search live category")
        t.check(guide.search("歌会回").filter { $0.kind == .karaoke }.count == 120, "singing search alias")
        t.check(guide.search("切片").filter { $0.kind == .clip }.count == 40, "translated clip alias")
        t.check(guide.search("回放") == guide.items(.archive), "a singing replay remains searchable by either category")
        t.check(!guide.search("so").contains { $0.key == "HDUqeXNsOhk" } &&
                guide.search(" HDUqeXNsOhk ").map(\.key) == ["HDUqeXNsOhk"] &&
                guide.search("hduqexnsohk").isEmpty, "only full case-sensitive video IDs participate in search")
        try await progress("whole alias words")
        let sora = guide.search("  SoRa ")
        let credited = guide.search("Tokino Sora")
        t.check(sora.first?.id == "voyC1Tu_NEs" && !credited.isEmpty &&
                Array(sora.prefix(credited.count)) == credited, "word in an alias leads, preserving date order")
        t.check(sora.contains { $0.id == "75dQzqpj9_s" } && sora.contains { $0.id == "YEO1yBqIeBw" } &&
                Set(sora.map(\.id)).count == sora.count, "retain substring and title hits once after direct credits")
        try await progress("full artist names")
        t.check(guide.search("Sorashina Sopia").first?.id == "75dQzqpj9_s" &&
                guide.search("ときのそら").first?.id == "voyC1Tu_NEs", "full name in either script")
        try await progress("batched search")
        for term in [" Sora ", "歌会回", "百灯响子", "宵夜烤肉鋪", "fNng7jK7k7s", "nothing-47561", ""] {
            let responsive = try await guide.searchInBatches(term)
            t.check(responsive == guide.search(term), "batched and direct search match for " + term)
        }
        try await progress("search after replacing a guide")
        var copyForSearch = guide
        let keyBeforeUpdate = copyForSearch.revision
        copyForSearch.load(Bulletin.bundled)
        t.check(copyForSearch.revision != keyBeforeUpdate && copyForSearch.search("sora") != sora,
                "a replacement guide invalidates cached matches")
        let earlier = Bulletin.bundled.schedule.first { $0.kind == .live }!
        guard let lead = menu.featured, let next = guide.items(.planned).first,
              let other = guide.items(.live).dropFirst().first, let member = other.artists.first,
              let guest = next.artists.first, let song = guide.items(.mv).first else {
            t.check(false, "missing dated guide samples")
            return
        }
        try await progress("premieres and saved work")
        if let premiere = Bulletin.bundled.schedule.first(where: { $0.key == "FPcUV-QbusI" }) {
            var reopened = Dashboard()
            reopened.toggleBookmark(premiere)
            reopened.open(.program(premiere))
            reopened.installGuide(feed, archive: data)
            t.check(premiere.kind == .planned && song.kind == .cover && song.id == premiere.id &&
                    reopened.bookmarks == [song] && reopened.openProgram == song, "a published MV replaces the old premiere at the same video ID")
            let updated = try JSONEncoder().encode(reopened.bookmarks)
            var restored = Dashboard()
            restored.restorePreferences(channels: [], queue: updated, selected: nil)
            restored.installGuide(Bulletin.bundled, archive: data)
            t.check(restored.bookmarks == [song], "an old schedule cannot demote a selected work")
            let changedID = Program(kind: .planned, key: "CCCCCCCCCCC", stamp: premiere.stamp, artistIDs: premiere.artistIDs,
                                    byline: premiere.byline, title: song.title)
            t.check(guide.saved([changedID]) == [changedID], "a similar artist and title are insufficient to resolve a premiere")
        } else { t.check(false, "expected a scheduled premiere in the previous public guide") }
        let encoded = try JSONEncoder().encode(song)
        let savedJSON = String(decoding: encoded, as: UTF8.self)
        let legacy = Data("[\(savedJSON),null,{},42,\(savedJSON)]".utf8)
        var restored = Dashboard()
        restored.restorePreferences(channels: [member.id, member.id, "not-a-channel"], queue: legacy, selected: encoded)
        t.check(restored.following == [member.id] && restored.bookmarks == [song] &&
                restored.selectedWork == song, "ignore invalid pins, unknown follows and duplicate bookmarks")
        restored.restorePreferences(channels: [], queue: Data("[".utf8), selected: try JSONEncoder().encode(lead))
        t.check(restored.bookmarks == [song] && restored.selectedWork == song, "malformed queue and non-work selection ignored")
        try await progress("recommendations and live status")
        let picks = guide.recommendations(after: song)
        t.check(picks.count == 3 && Set(picks.map(\.id)).count == picks.count && picks.first == song, "three distinct recommendations")
        t.check(lead.listTitle.hasPrefix("2027お正月 · 新年") && lead.headline.hasPrefix("【 2027お正月 】"), "list formatting never mutates the original")
        t.check(lead.listTitle.hasSuffix("よ～！！！") && lead.headline.hasSuffix("【鷹嶺ルイ/ホロライブ】"),
                "skip the repeated credit only on compact program cards")
        var tagged = lead
        tagged.title = "【朝活】一緒にお正月【ゲスト/ホロライブ】"
        t.check(tagged.listTitle == "朝活 · 一緒にお正月【ゲスト/ホロライブ】", "retain a distinct guest or topic")
        tagged.title = "【鷹嶺ルイ】"
        t.check(tagged.listTitle == tagged.title, "do not erase a one-tag title")
        t.check(lead.key == "HDUqeXNsOhk" && menu.airTime(lead).badge(lead) == "采集时在播", "observed live in offline preview")
        t.check(menu.airTime(next).badge(next) == "预告快照", "offline preview never promises a future stream")
        menu.clock = tick + 299
        t.check(menu.airTime(lead).badge(lead) == "正在直播" && menu.airTime(next).badge(next) == "直播预告", "fresh clock")
        t.check(!menu.airTime(earlier).current, "an old bookmark cannot borrow a fresh live badge")
        menu.clock = tick + 300
        t.check(!menu.airTime(lead).current, "freshness expires exactly on boundary")
        menu.clock = next.stamp
        t.check(menu.airTime(next).badge(next) == "原定开播", "past start time is not an observed live signal")
        menu.clock = tick - 1
        t.check(!menu.airTime(lead).current, "future clock ignored")
        let kyoko = "UCSjQDxud2HkAO2DVD3lwxmw"
        t.check(guide.scopes(for: [kyoko], keeping: .home) == [.home, .planned, .clip] &&
                guide.followed([kyoko], in: .planned).map(\.id) == ["Wtue3tEwpIE"] &&
                guide.followed([kyoko], in: .clip).count == 2, "follow filters do not depend on music data")
        t.check(guide.shelfItems(.planned, following: [kyoko]).first?.key == "Wtue3tEwpIE" &&
                guide.items(.planned).first == next, "followed upcoming leads the shelf only")
        let nene = "UCAWSyEs_Io8MtpY3m-zqILA"
        let choices = guide.scopes(for: [nene], keeping: .home)
        t.check(choices.contains(.live) && choices.contains(.mv) && choices.contains(.karaoke) &&
                choices.contains(.release) && guide.followed([nene], in: .release).map(\.key) == ["890"], "music and live in the same followed feed")
        let people = Set(Library.people.map(\.id))
        let followed = guide.followed(people, in: .home)
        t.check(Set(followed.map(\.id)).count == followed.count &&
                guide.followed(people, in: .archive).contains { $0.key == "fNng7jK7k7s" } &&
                guide.followed(people, in: .karaoke).contains { $0.key == "fNng7jK7k7s" }, "one followed recording, full credit in each category")
        try await progress("follow filters and pin recovery")
        var savedScope = Dashboard()
        savedScope.toggleFollow(guest)
        savedScope.jump(.following)
        savedScope.browse = BrowseState(filter: .planned, page: 2)
        savedScope.jump(.music)
        savedScope.toggleFollow(guest)
        savedScope.jump(.following)
        t.check(savedScope.browse.filter == .home && savedScope.browse.page == 0 &&
                guide.scopes(for: [], keeping: .planned).isEmpty, "last unfollow resets only the activity cursor")
        menu.toggleFollow(guest)
        t.check(menu.featured?.key == next.key &&
                guide.shelves(music: false, lead: next).contains(.live), "followed upcoming show leads without hiding live shows")
        menu.toggleFollow(member)
        t.check(menu.featured?.key == other.key, "followed live ahead of followed upcoming")
        menu.toggleFollow(member)
        menu.toggleFollow(guest)
        t.check(menu.featured == lead, "unfollow restores chronological lead")
        try await Task.sleep(nanoseconds: 30_000_000)

        menu.keepWork(song)
        menu.toggleBookmark(next)
        menu.toggleBookmark(song)
        menu.open(.program(next))
        var copy = feed
        var renamed = song
        renamed.title = "Updated title"
        copy.videos = [renamed]
        copy.schedule = [Program(kind: .live, key: next.key, stamp: next.stamp, artistIDs: next.artistIDs,
                                 byline: next.byline, title: "Broadcast started")]
        copy.scheduleAt = next.stamp!
        menu.clock = copy.scheduleAt
        menu.installGuide(copy)
        t.check(menu.selectedWork == renamed && menu.bookmarks.first == renamed, "mini and pins update by identity")
        t.check(menu.bookmarks.last?.kind == .live && menu.bookmarks.last?.title == "Broadcast started", "planned bookmark becomes live")
        if case let .program(current) = menu.route {
            t.check(current.kind == .live && menu.airTime(current).current, "open detail follows a new schedule result")
        } else { t.check(false, "detail closed on background refresh") }
        copy.schedule = []
        copy.videos = []
        menu.installGuide(copy)
        t.check(menu.selectedWork == renamed && menu.bookmarks.count == 2 &&
                !menu.airTime(menu.bookmarks.last!).current, "missing shows keep saved details without promoting stale flags")
        let empty = Guide()
        t.check(empty.feature(music: true, following: []) == nil && empty.feature(music: false, following: []) == nil, "both feeds can be empty")
        try await Task.sleep(nanoseconds: 30_000_000)
    }

    private static func checkRestore(_ t: inout Log, live: String, rss: String) async throws {
        let baseline = Bulletin.offline
        let current = FeedSeed.latestAt + 500
        let original = Bulletin.bundled
        let encoder = JSONEncoder()
        let identical = try GuideCache.recover(encoder.encode(baseline), now: current, over: baseline)
        t.check(identical.feed == baseline && identical.rejected.isEmpty, "an unchanged persisted guide round-trips exactly")
        let previous = try GuideCache.recover(encoder.encode(original), now: current, over: baseline)
        t.check(previous.rejected.isEmpty && previous.feed.scheduleAt == baseline.scheduleAt &&
                previous.feed.clips.count == 40, "old local data never replaces the newer bundle")
        let oldFormat = #"{"schedule":[],"clips":[],"releases":[],"scheduleAt":0,"clipsAt":0,"releasesAt":0}"#
        let legacy = try GuideCache.recover(Data(oldFormat.utf8), now: current, over: baseline)
        t.check(legacy.feed == baseline && legacy.rejected == ["schedule", "clips", "releases"], "older file and missing discovery clocks")
        var bad = baseline
        bad.scheduleAt = current + 1
        bad.releasesAt = current
        bad.clipsAt = current
        bad.clips[0].origin = bad.clips[0].key
        bad.videosAt = current
        bad.videos[0].title = "Restored title"
        bad.singing.append(bad.singing[0])
        let repair = try GuideCache.recover(encoder.encode(bad), now: current, over: baseline)
        t.check(repair.rejected == ["schedule", "clips", "singing"], "bad clock, unsafe URL and duplicate isolated")
        t.check(repair.feed.clips == baseline.clips && repair.feed.releasesAt == current &&
                repair.feed.videos.first?.title == "Restored title" && repair.feed.singing == baseline.singing, "valid sections survive rejected neighbors")
        let damaged = #"{"schedule":"bad","clips":123,"releases":[],"singing":null,"videos":[]}"#
        let typed = try GuideCache.recover(Data(damaged.utf8), now: current, over: baseline)
        t.check(typed.feed == baseline && typed.rejected == ["schedule", "clips", "releases", "singing"],
                "malformed discovery fields are not a missing legacy field")
        let noClock = #"{"videos":{},"videosAt":"yesterday","singing":[],"singingAt":false}"#
        let broken = try GuideCache.recover(Data(noClock.utf8), now: current, over: baseline)
        t.check(broken.rejected.suffix(2) == ["videos", "singing"] && broken.feed == baseline,
                "backup required even when both discovery clocks are unreadable")
        var duplicateCredit = baseline
        duplicateCredit.clipsAt = current
        let repeated = duplicateCredit.clips[0].artistIDs[0]
        duplicateCredit.clips[0].artistIDs.append(repeated)
        let duplicate = try GuideCache.recover(encoder.encode(duplicateCredit), now: current, over: baseline)
        t.check(duplicate.rejected == ["clips"] && duplicate.feed == baseline,
                "duplicate contributor cannot create repeated SwiftUI row identities")
        t.check((try? GuideCache.recover(Data("{".utf8), now: current, over: baseline)) == nil, "truncated JSON is not a cache")
        try await Task.sleep(nanoseconds: 25_000_000)
        t.check(!GuideRefresh.needsUpdate(baseline, at: baseline.scheduleAt + 299) &&
                GuideRefresh.needsUpdate(baseline, at: baseline.scheduleAt + 300), "skip the spinner for fresh content")
        let at = baseline.scheduleAt
        t.check(!baseline.isCurrent(.home, at: at + 300) && baseline.isCurrent(.clip, at: at + 1799) &&
                !baseline.isCurrent(.clip, at: at + 1800), "independent freshness of clips and calendar")
        t.check(baseline.isCurrent(.release, at: at + 43199) && !baseline.isCurrent(.release, at: at + 43200) &&
                baseline.isCurrent(.karaoke, at: at + 3599) && !baseline.isCurrent(.discover, at: at + 3600),
                "shelf expiry follows each provider's retry policy")
        var skewed = baseline
        skewed.singingAt = at + 100
        t.check(!skewed.isCurrent(.discover, at: at) && !skewed.isCurrent(.mv, at: nil) &&
                skewed.isCurrent(.original, at: at), "a future or offline timestamp cannot make discovery fresh")
        let oldTick = FeedSeed.collected
        var events = [Bulletin]()
        var calls = [GuideSource]()
        let more = await GuideRefresh.execute(from: original, at: oldTick + 1800, force: false,
            publish: { events.append($0) }) { source in
            calls.append(source)
            if source == .schedule { throw SourceError.restricted }
            if source == .clips { return rss }
            throw SourceError.unavailable
        }
        t.check(calls == [.schedule, .clips, .moreClips] && more.failures == ["直播日程"] &&
                more.partial == ["烤肉第二页"], "partial RSS and independent schedule failure")
        t.check(events.count == 1 && events.last?.clipsAt == oldTick + 1800 && more.feed.scheduleAt == oldTick &&
                more.feed.clips.count == original.clips.count + 1, "keep clips and publish successful sections independently")
        let resumed = await GuideRefresh.execute(from: more.feed, at: oldTick + 1801, force: false) { source in
            if source == .schedule { return live }
            throw SourceError.unavailable
        }
        t.check(resumed.feed.clipsAt == more.feed.clipsAt && resumed.feed.scheduleAt == oldTick + 1801 &&
                resumed.updated == 1, "retry just the failed source")
        calls = []
        let cancelled = await GuideRefresh.execute(from: original, at: oldTick + 5000, force: true) { source in
            calls.append(source)
            if source == .schedule { return live }
            if source == .clips { throw CancellationError() }
            throw SourceError.unavailable
        }
        t.check(cancelled.interrupted && cancelled.failures.isEmpty && cancelled.updated == 1 &&
                calls.last == .clips && cancelled.feed.clipsAt == oldTick, "cancelled source stops requests and keeps committed sections")
    }

    private static func checkCredits(_ guide: Guide, _ data: Archive, _ t: inout Log) async throws {
        let kyoko = "UCSjQDxud2HkAO2DVD3lwxmw"
        let expected = ["iuu8t8oJDaQ", "vzaTGNEhTAU", "yCXDwSNGUjU"]
        let items = guide.all.filter { $0.artistIDs.contains(kyoko) }
        t.check(items.map(\.key).sorted() == expected && data.available(for: kyoko).isEmpty,
                "show and clip credits do not require chart history")
        for term in ["百灯キョーコ", "Hyakuto Kyoko", "百灯响子", "百燈響子"] {
            try await Task.sleep(nanoseconds: 25_000_000)
            t.check(guide.search(term).map(\.key).sorted() == expected, "guide search " + term)
        }
        var older = Bulletin.bundled
        guard let current = older.clips.first, current.artistIDs.count == 4,
              let index = older.schedule.firstIndex(where: { $0.key == "vzaTGNEhTAU" }) else {
            t.check(false, "four credited creators")
            return
        }
        t.check(current.artists[2].id == kyoko && current.origin == "WzIIgU45u-M", "source and credit order")
        older.schedule[index].artistIDs = []
        older.clips[0].artistIDs.remove(at: 2)
        let repaired = older.clips[0].restoringCredits()
        t.check(repaired == current && repaired.restoringCredits() == repaired, "recover an old bookmark once")
        var unrelated = older.clips[0]
        unrelated.byline = "ときのそら"
        unrelated.artistIDs = []
        unrelated.title = "百灯キョーコ"
        t.check(unrelated.restoringCredits().artistIDs == ["UCp6993wxpyDPHUpavwDFqgg"], "no title inference")
        let bytes = try JSONEncoder().encode(older)
        let restored = try GuideRefresh.decode(bytes, now: FeedSeed.collected)
        t.check(restored.clips[0] == current && restored.schedule[index].artistIDs == [kyoko]
                && restored.scheduleAt == older.scheduleAt, "retain source dates when repairing cached credits")
    }

    /// VSTATS can be unavailable even when the channel's official schedule
    /// refreshes successfully. Only reuse a title for the same YouTube ID.
    private static func scheduleContinuity(_ t: inout Log, prior: Bulletin, live: String) async throws {
        let tick = FeedSeed.collected
        let normal = live.replacingOccurrences(of: "border:3px red solid", with: "color:blue")
        let next = normal.replacingOccurrences(of: "abcdefghijk", with: "n1234567890")
            .replacingOccurrences(of: "23:01:13", with: "23:55:00")
        let past = normal.replacingOccurrences(of: "abcdefghijk", with: "p1234567890")
            .replacingOccurrences(of: "23:01:13", with: "21:00:00")

        var requests = [GuideSource]()
        let degraded = await GuideRefresh.execute(from: prior, at: tick + 600, force: false) { source in
            requests.append(source)
            guard source == .schedule else { throw SourceError.unavailable }
            return live + live + next + past
        }
        var suppressed = [GuideSource]()
        let limited = await GuideRefresh.execute(from: prior, at: tick + 600, force: false) { source in
            suppressed.append(source)
            if source == .schedule { return live + next + past }
            throw SourceError.throttled
        }
        t.check(suppressed == [.schedule, .current] && limited.updated == 1 && limited.partial == ["部分节目标题"],
                "respect provider throttling across all title requests")
        let rows = degraded.feed.schedule
        let onAir = rows.filter { $0.kind == .live }
        let upcoming = rows.first { $0.key == "n1234567890" }
        t.check(requests == [.schedule, .current, .next, .recent], "only request relevant title pages")
        t.check(degraded.updated == 1 && degraded.feed.scheduleAt == tick + 600, "official schedule survives title outage")
        t.check(onAir.count == 1 && onAir.first?.key == "abcdefghijk" && onAir.first?.title == "A & B",
                "repeated live card keeps its cached title once")
        t.check(upcoming?.kind == .planned && upcoming?.title == "" && upcoming?.headline == "ときのそら · 直播日程",
                "a different show from the same channel never inherits a cached title")
        t.check(!rows.contains { $0.key == "p1234567890" }, "omit past broadcasts without an identified title")

        let ended = await GuideRefresh.execute(from: degraded.feed, at: tick + 900, force: false) { source in
            guard source == .schedule else { throw SourceError.unavailable }
            return normal + next
        }
        let replay = ended.feed.schedule.first { $0.key == "abcdefghijk" }
        t.check(replay?.kind == .archive && replay?.title == "A & B" && replay?.stamp == onAir.first?.stamp,
                "new schedule changes an old live card into a titled archive")
        t.check(!ended.feed.schedule.contains { $0.kind == .live }, "cached titles cannot revive a live badge")
        let corrected = await GuideRefresh.execute(from: ended.feed, at: tick + 1200, force: false) { source in
            if source == .schedule { return normal + next }
            if source == .recent { return #"<a href="/video/abcdefghijk" title="Retitled">Replay</a>"# }
            throw SourceError.unavailable
        }
        t.check(corrected.feed.schedule.first { $0.key == "abcdefghijk" }?.title == "Retitled",
                "new title for an exact match takes precedence over the cache")
        let removed = await GuideRefresh.execute(from: corrected.feed, at: tick + 1500, force: false) { source in
            guard source == .schedule else { throw SourceError.unavailable }
            return next
        }
        let retained = removed.feed.schedule.filter { $0.key == "abcdefghijk" }
        t.check(retained.count == 1 && retained.first?.kind == .archive && retained.first?.title == "Retitled",
                "a verified archive remains after leaving the schedule")
        let bytes = try JSONEncoder().encode(removed.feed)
        let restored = try GuideRefresh.decode(bytes, now: tick + 1500)
        t.check(restored == removed.feed && restored.clipsAt == prior.clipsAt, "title continuity survives cache restore")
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
        let button = page1.replacingOccurrences(of: ">Cover</a>", with: #">動画を見る ›</a><a href="/covers/first/">Title &amp; music</a>"#)
        let named = try await PublicSongs.parse(button, artist: a, page: 1, today: now)
        t.check(named.tracks[1].title == "Title & music" && named.tracks[1].id == "B1234567890", "resolve /covers/ title")
        let absent = page1.replacingOccurrences(of: ">Cover</a>", with: ">動画を見る ›</a>")
        t.check((try? await PublicSongs.parse(absent, artist: a, page: 1, today: now)) == nil, "reject watch CTA")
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
        let tick = FeedSeed.collected
        let feedDoc = #"<div class="schedule-card"><a href="https://www.youtube.com/watch?v=abcdefghijk" style="border:3px red solid"><span data-start-time="2026-12-29T23:01:13+09:00"></span><div class="col name">ときのそら</div></a></div>"#
        let namesDoc = #"<a href="/video/abcdefghijk" title="A　&amp;  B">title</a><a href="/video/01234567890" title="Ignore">other</a>"#
        let live = try await ProgramSource.schedule(feedDoc, at: tick)
        t.check(live.count == 1 && live[0].stamp == 1_798_552_873 && live[0].kind == .live, "schedule time zone and label")
        t.check(ProgramSource.titles(namesDoc, ids: ["abcdefghijk"]) == ["abcdefghijk":"A & B"], "match exact schedule video")
        t.check(Markup.plain("歌回&#8230; &#x1F3A4; &amp; &#39;Encore&apos;") == "歌回… 🎤 & 'Encore'", "numeric title references")
        t.check(Markup.plain("&amp;#8230; &#xD800; &#0; &unknown;") == "&#8230; &#xD800; &#0; &unknown;", "no double decoding or invalid scalar")
        let feedXML = """
        <rss><channel><atom:link href="https://holo-clips.com/feed/"/><item>
        <title>Translation &amp; clip</title><link>https://holo-clips.com/archives/123</link>
        <category><![CDATA[字幕组]]></category><category><![CDATA[兎田ぺこら]]></category>
        <pubDate>Tue, 29 Dec 2026 11:00:13 +0000</pubDate>
        <content:encoded><![CDATA[元動画：<iframe src="https://www.youtube.com/embed/zyxwvutsrqp"></iframe>]]></content:encoded>
        <media:content url="https://img.youtube.com/vi/W1234567890/mqdefault.jpg"/>
        </item></channel></rss>
        """
        let clip = try await ProgramSource.rss(feedXML, source: .clips, at: tick)
        t.check(clip.count == 1 && clip[0].key == "W1234567890" && clip[0].origin == "zyxwvutsrqp", "MRSS instead of embed")
        t.check(clip[0].title == "Translation & clip" && clip[0].credit == "字幕组" && clip[0].artistIDs.count == 1, "clip credit")
        let ambiguous = feedXML.replacingOccurrences(of: "元動画：", with: "元動画：https://youtu.be/B1234567890 ")
        t.check((try? await ProgramSource.rss(ambiguous, source: .clips, at: tick).first?.origin) == "", "ambiguous original suppressed")
        t.check((try? await ProgramSource.rss(feedXML, source: .releases, at: tick)) == nil, "wrong RSS origin")
        t.check((try? await ProgramSource.schedule("<html>loading</html>", at: tick)) == nil, "schedule parse fail closed")
        t.check(ProgramSource.rssDate("Tue, 29 Dec 2026 20:00:13 +0900") == 1_798_542_013, "RSS timezone")
        t.check(ProgramSource.rssDate("Tue, 29 Dec 2026 27:00:13 +0000") == nil, "invalid clock rejected")
        var requested = [GuideSource]()
        let fresh = await GuideRefresh.execute(from: .bundled, at: tick+299, force: false) { source in
            requested.append(source)
            throw SourceError.unavailable
        }
        t.check(requested.isEmpty && fresh.updated == 0 && fresh.feed == .bundled, "five minute live TTL")
        let partialFeed = await GuideRefresh.execute(from: .bundled, at: tick+300, force: false) { source in
            requested.append(source)
            return source == .schedule ? feedDoc : namesDoc
        }
        t.check(requested == [.schedule, .current] && partialFeed.feed.schedule.first?.title == "A & B", "schedule-only refresh")
        t.check(partialFeed.feed.clipsAt == tick && partialFeed.feed.releasesAt == tick, "independent clock")
        try await scheduleContinuity(&t, prior: partialFeed.feed, live: feedDoc)
        try await checkRestore(&t, live: feedDoc, rss: feedXML)
        var attempts = [GuideSource]()
        let offlineGuide = await GuideRefresh.execute(from: .bundled, at: tick+43200, force: false) { source in
            attempts.append(source)
            throw SourceError.restricted
        }
        t.check(attempts == [.schedule, .clips, .releases, .videos], "skip a second request to a restricted host")
        t.check(offlineGuide.feed == .bundled && offlineGuide.failures.count == 5, "access restrictions retain age and rows")
        let encodedGuide = try JSONEncoder().encode(partialFeed.feed)
        t.check((try? GuideRefresh.decode(encodedGuide, now: tick+300)) == partialFeed.feed, "program cache roundtrip")
        t.check((try? GuideRefresh.decode(encodedGuide, now: tick-999)) == nil, "future schedule clock")
        try await Task.sleep(nanoseconds: 25_000_000)
        let moviePage = """
        <link rel="canonical" href="https://vtuber.lunaety.com/new/"><main>
        <div data-kind="original"><a href="/mv/abcdefghijk/">2023年10月2日 • Concert &amp; Me</a>
        <a href="/v/tokino-sora/">Sora</a><a href="/v/tokino-sora/">duplicate</a>
        <p>2026年12月28日公開</p><span>3.5万</span></div>
        <div data-kind="cover"><a href="/mv/Abcdefghijk/">Other</a>
        <a href="/v/unknown/">Unknown</a><p>2026年12月29日公開</p></div></main>
        """
        let singingPage = """
        <link rel="canonical" href="https://vtuber.lunaety.com/singing/"><main>
        <div class="min-w-0"><iframe src="https://www.youtube.com/embed/kjihgfedcba?playsinline=1" title="Live session"></iframe>
        <a href="/v/tokino-sora/">Sora</a><p>2026年12月27日<!-- -->公開</p></div></main>
        """
        let currentDay = Int(tick / 86_400)
        let recent = try await NewMusic.parse(moviePage, source: .videos, today: currentDay)
        t.check(recent.count == 1 && recent.first?.artistIDs == ["UCp6993wxpyDPHUpavwDFqgg"], "only unique member slug")
        t.check(recent.first?.stamp == Int64(currentDay - 1) * 86_400, "publication date over title date")
        t.check(recent.first?.title == "2023年10月2日 • Concert & Me" && recent.first?.kind == .original, "movie caption and category")
        for changed in [moviePage.replacingOccurrences(of: "2026", with: "2027"),
                        moviePage.replacingOccurrences(of: "/new/", with: "/other/"),
                        moviePage.replacingOccurrences(of: "tokino-sora", with: "unknown")] {
            t.check((try? await NewMusic.parse(changed, source: .videos, today: currentDay)) == nil, "reject invalid discovery")
        }
        let concerts = try await NewMusic.parse(singingPage, source: .singing, today: currentDay)
        t.check(concerts.first?.kind == .karaoke && concerts.first?.key == "kjihgfedcba", "karaoke exact video ID")
        let badFrame = singingPage.replacingOccurrences(of: "www.youtube.com", with: "example.com")
        t.check((try? await NewMusic.parse(badFrame, source: .singing, today: currentDay)) == nil, "unknown iframe source")
        requested.removeAll()
        var freshNow = Bulletin.bundled
        freshNow.scheduleAt = tick + 3599
        freshNow.clipsAt = tick + 3599
        let additions = await GuideRefresh.execute(from: freshNow, at: tick + 3600, force: false) { source in
            requested.append(source)
            return source == .videos ? moviePage : singingPage
        }
        t.check(requested == [.videos, .singing] && additions.updated == 2, "hourly independent music check")
        var guide = Guide()
        guide.load(additions.feed, archive: Archive())
        let newWorks = guide.catalogue(for: "UCp6993wxpyDPHUpavwDFqgg", archive: Archive())
        t.check(newWorks.map(\.id) == ["abcdefghijk", "kjihgfedcba"] && newWorks.allSatisfy { $0.views == nil },
                "partial discoveries without inferred plays")
        let freshHits = try await SongMatch.search(Archive(), people: Library.people, term: "Concert", category: .original, guide: guide)
        t.check(freshHits.count == 1 && freshHits.first?.song.id == "abcdefghijk", "category search includes fresh music")
        let offlineMusic = await GuideRefresh.execute(from: additions.feed, at: tick + 7200, force: false) { _ in "" }
        t.check(offlineMusic.feed == additions.feed, "empty discovery retains earlier music")
        return t
    }
}
