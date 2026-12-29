import Foundation

enum SectionTab: String, CaseIterable, Identifiable {
    case now = "Now", music = "Music", following = "关注", search = "搜索"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .now: return "成员"
        case .music: return "艺人"
        case .following: return "我的关注"
        case .search: return "搜索"
        }
    }
    var symbol: String {
        switch self {
        case .now: return "house.fill"
        case .music: return "music.note"
        case .following: return "heart.fill"
        case .search: return "magnifyingglass"
        }
    }
}

enum Sheet: Identifiable {
    case profile(Artist, Metric)
    case sources
    case program(Program)
    var id: String {
        switch self {
        case .sources: return "sources"
        case .program(let item): return "program." + item.id
        case .profile(let member, _): return member.id
        }
    }
}

/// Only session navigation belongs here. Never put a search term in an
/// exported archive or persist it in the user's statistics cache.
struct DirectoryPosition: Equatable {
    var term = ""
    var page = 0
    var category = Category.all
    var songsOnly = false
}

struct ComparisonPosition: Equatable {
    var field: Metric?
    var first: Artist?
    var second: Artist?
    var recent = true
    var selected: Day?
}

/// Keep Now, Music and followers cursors independent. A selection on one
/// board never advances a hidden replay or clears another board's history.
struct Dashboard {
    var archive = Archive()
    var now = Playback(Board(.now, Archive(), []))
    var music = Playback(Board(.music, Archive(), []))
    var followers = Playback(Board(.followers, Archive(), []))
    private enum BoardSlot: Hashable { case now, music, followers }
    private var prepared = Set<BoardSlot>()
    var following = Set<String>()
    var tab = SectionTab.now
    var guide = Guide()
    var bookmarks = [Program]()
    private(set) var selectedWork: Program?
    var ranking = false
    var browsing = [SectionTab: BrowseState]()
    var browse: BrowseState {
        get { browsing[tab] ?? BrowseState(filter: tab == .music ? .discover : .home) }
        set { browsing[tab] = newValue }
    }
    var members = 1
    var artists = 1
    var route: Sheet?
    var comparison = ComparisonPosition()
    private var directories: [SectionTab: DirectoryPosition] = [:]
    var directory: DirectoryPosition {
        get { directories[tab] ?? DirectoryPosition() }
        set { directories[tab] = newValue }
    }
    var page: Int { tab == .music ? artists : members }
    var isBoard: Bool { ranking && ((tab == .now && page == 1) || (tab == .music && page != 0)) }
    var choices: [String] { tab == .music ? ["名单", "音乐榜", "关注者"] : ["名单", "增长", "趋势对比"] }

    var active: Playback {
        get { tab == .music ? (artists == 2 ? followers : music) : now }
        set {
            if tab != .music { now = newValue }
            else if artists == 2 { followers = newValue }
            else { music = newValue }
        }
    }

    mutating func install(_ data: Archive) {
        archive = data
        guide.load(guide.feed, archive: data)
        if prepared.contains(.now) { now.reload(Board(now.filter, archive, Library.people), preserve: true) }
        if prepared.contains(.music) { music.reload(Board(music.filter, archive, Library.people), preserve: true) }
        if prepared.contains(.followers) { followers.reload(Board(followers.filter, archive, Library.people), preserve: true) }
    }

    /// A reader can spend the whole session watching shows and finding songs
    /// without opening a chart. Compute each timeline only on first entry.
    private mutating func prepareActiveBoard() {
        guard isBoard else { return }
        let slot: BoardSlot = tab == .music ? (artists == 2 ? .followers : .music) : .now
        guard prepared.insert(slot).inserted else { return }
        active = Playback(Board(active.filter, archive, Library.people))
    }

    mutating func select(_ index: Int) {
        active.pause()
        if tab == .music { artists = index } else { members = index }
        prepareActiveBoard()
    }

    mutating func jump(_ next: SectionTab) {
        active.pause()
        route = nil
        ranking = false
        tab = next
    }

    mutating func toggleBookmark(_ program: Program) {
        if bookmarks.contains(where: { $0.id == program.id }) {
            bookmarks.removeAll { $0.id == program.id }
        } else {
            bookmarks.insert(program, at: 0)
        }
    }

    /// This is a pointer to a work, independent of the watch-later list.
    /// There is no local player or inferred progress on an external service.
    mutating func keepWork(_ item: Program?) {
        if let item, !item.kind.isWork || !item.valid { return }
        selectedWork = item
    }

    mutating func showChart(_ show: Bool) {
        active.pause()
        ranking = show && (tab == .now || tab == .music)
        prepareActiveBoard()
    }

    mutating func open(_ sheet: Sheet) {
        active.pause()
        route = sheet
    }

    mutating func toggleFollow(_ person: Artist) {
        if !following.insert(person.id).inserted { following.remove(person.id) }
    }
}
