import Foundation

struct Filter: Equatable {
    var metric: Metric
    var growth = false
    var recent = true
    var weekly = false
    var period: Int { metric.isNow && weekly ? 7 : 30 }

    static let now = Filter(metric: .views, growth: true, weekly: true)
    static let music = Filter(metric: .listeners)
    static let followers = Filter(metric: .followers)
}

struct Standing: Identifiable, Equatable {
    let artist: Artist
    let observed: Day
    let total: Count
    let change: Count?
    let score: Count
    let pending: Bool
    var id: String { artist.id }
}

struct Placed: Identifiable {
    let row: Standing
    let rank: Int
    let movement: Int
    var id: String { row.id }
}

/// A leaderboard over actual observations. The manual timeline and the more
/// selective animation sequence deliberately have different coverage rules.
struct Board {
    let selection: Filter
    let dates: [Day]
    let frames: [Day]
    let peak: Count
    let latest: Day?
    let population: Int
    private let entries: [Entry]

    private struct Entry {
        let artist: Artist
        let points: Series

        func row(_ filter: Filter, at date: Day, allowPending: Bool) -> Standing? {
            let pending = allowPending && points[date] == nil
            let observed = pending ? date - 1 : date
            guard let sample = points[observed] else { return nil }
            let report = filter.metric.isNow && filter.period == 30 ? sample.monthly : nil
            let total = report == nil ? sample.value : (sample.reportedTotal ?? sample.value)
            let change = pending ? nil : report ?? points[date - filter.period].map { sample.value - $0.value }
            guard !filter.growth || change != nil else { return nil }
            return Standing(artist: artist, observed: observed, total: total, change: change,
                            score: filter.growth ? (change ?? total) : total, pending: pending)
        }
    }

    init(_ filter: Filter, _ archive: Archive, _ people: [Artist]) {
        selection = filter
        population = people.count
        // A cold content session has three empty board slots. Do not load
        // locale data or prepare a playback timeline for an unopened board.
        guard !people.isEmpty else {
            entries = []
            dates = []
            frames = []
            latest = nil
            peak = 1
            return
        }
        let table = archive.table(filter.metric)
        // Stable ordering is done once. Equal scores retain the same tiebreak as JS localeCompare.
        let locale = Locale(identifier: "en_US")
        let available = people.compactMap { person -> Entry? in
            guard let series = table[person.id], !series.isEmpty else { return nil }
            return Entry(artist: person, points: series)
        }.sorted {
            $0.artist.orderKey(filter.metric).compare($1.artist.orderKey(filter.metric), locale: locale) == .orderedAscending
        }
        entries = available
        var observed = Set<Day>()
        var coverage = [Day: Int]()
        var high = [Day: Count]()
        for entry in available {
            for d in entry.points.keys {
                observed.insert(d)
                guard let row = entry.row(filter, at: d, allowPending: false) else { continue }
                coverage[d, default: 0] += 1
                high[d] = max(high[d] ?? 1, abs(row.score))
            }
        }
        let last = observed.max()
        latest = last
        let visible = coverage.keys.filter { !filter.recent || $0 > (last ?? 0) - 30 }.sorted()
        dates = visible
        let samples = visible.count <= 31 ? visible : (0...30).map {
            visible[($0 * (visible.count - 1) + 15) / 30]
        }
        let maximum = samples.compactMap { coverage[$0] }.max() ?? 0
        let threshold = filter.metric.isNow ? maximum : min(8, maximum)
        let keepLast = !filter.metric.isNow || !filter.growth
        let dense = samples.filter {
            (keepLast && $0 == samples.last) || (coverage[$0] ?? 0) * 5 >= threshold * 3
        }
        let plan = keepLast && dense.count < 2 ? samples : dense
        frames = plan
        peak = plan.compactMap { high[$0] }.max() ?? 1
    }

    /// Prefer a populated frame on first open. Sparse later dates are still reachable.
    var initial: Day? {
        guard let end = dates.last else { return nil }
        let latestCount = standings(on: end).count
        if latestCount * 2 >= entries.count { return end }
        return dates.reversed().first { standings(on: $0).count * 2 >= entries.count } ?? end
    }

    func standings(on date: Day) -> [Standing] {
        let allowPending = selection.metric == .originals && !selection.growth && date == latest
        return entries.compactMap { $0.row(selection, at: date, allowPending: allowPending) }
            .sorted { $0.score > $1.score }
    }

    /// Measure rank movement within the common cohort, excluding arrivals and exits.
    func placed(on date: Day, after previous: Day?) -> [Placed] {
        let rows = standings(on: date)
        let prior = previous.map(standings(on:)) ?? []
        let active = Set(rows.map(\.id))
        var old = [String: Int]()
        for item in prior where active.contains(item.id) { old[item.id] = old.count }
        var slot = 0
        return rows.enumerated().map { index, row in
            let movement = old[row.id].map { $0 - slot } ?? 0
            if old[row.id] != nil { slot += 1 }
            return Placed(row: row, rank: index + 1, movement: movement)
        }
    }
}

struct Playback {
    private(set) var board: Board
    private(set) var date: Day?
    private(set) var previous: Day?
    private(set) var running = false
    private(set) var canResume = false
    private(set) var expanded: String?
    var filter: Filter { board.selection }
    private(set) var rows = [Placed]()
    private(set) var page = 0
    private(set) var pagePeak: Count = 1
    private mutating func recalculate() {
        rows = date.map { board.placed(on: $0, after: previous) } ?? []
        pagePeak = max(1, rows.map { abs($0.row.score) }.max() ?? 1)
    }

    mutating func go(to index: Int) {
        pause()
        expanded = nil
        page = max(0, index)
    }

    init(_ board: Board) {
        self.board = board
        seek(board.initial)
    }

    mutating func reload(_ updated: Board, preserve: Bool) {
        let keep = preserve && filter == updated.selection && !running && (expanded != nil || date != board.initial)
        let old = date
        let opened = expanded
        board = updated
        if keep, let old, updated.dates.contains(old) {
            seek(old)
            if let opened, rows.contains(where: { $0.id == opened }) { expanded = opened }
        } else {
            seek(updated.initial)
        }
    }

    func adjacent(_ offset: Int) -> Day? {
        guard let date, let i = board.dates.firstIndex(of: date),
              board.dates.indices.contains(i + offset) else { return nil }
        return board.dates[i + offset]
    }

    mutating func seek(_ day: Day?) {
        guard day == nil || day.map(board.dates.contains) == true else { return }
        running = false
        canResume = false
        expanded = nil
        date = day
        previous = adjacent(-1)
        page = 0
        recalculate()
    }

    mutating func toggle(_ id: String) {
        pause()
        expanded = expanded == id ? nil : id
    }

    mutating func start() {
        guard board.frames.count > 1 else { return }
        seek(board.frames.first)
        running = true
    }

    mutating func pause() {
        if running { canResume = true }
        running = false
    }

    mutating func play() {
        if canResume, let date, date != board.frames.last, board.frames.contains(date) {
            canResume = false
            expanded = nil
            page = 0
            running = true
        } else {
            start()
        }
    }

    mutating func tick() {
        guard running, let date, let i = board.frames.firstIndex(of: date),
              board.frames.indices.contains(i + 1) else { running = false; return }
        previous = date
        self.date = board.frames[i + 1]
        running = i + 2 < board.frames.count
        recalculate()
    }
}
