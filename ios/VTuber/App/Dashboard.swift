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
        case .now: return "chart.bar.fill"
        case .music: return "music.note"
        case .following: return "heart.fill"
        case .search: return "magnifyingglass"
        }
    }
}

enum Sheet: Identifiable {
    case profile(Artist, Metric)
    case sources
    var id: String {
        switch self {
        case .sources: return "sources"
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
    var following = Set<String>()
    var tab = SectionTab.now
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
    var isBoard: Bool { (tab == .now && page == 1) || (tab == .music && page != 0) }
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
        now.reload(Board(now.filter, archive, Library.people), preserve: true)
        music.reload(Board(music.filter, archive, Library.people), preserve: true)
        followers.reload(Board(followers.filter, archive, Library.people), preserve: true)
    }

    mutating func select(_ index: Int) {
        active.pause()
        if tab == .music { artists = index } else { members = index }
    }

    mutating func jump(_ next: SectionTab) {
        active.pause()
        route = nil
        tab = next
    }

    mutating func open(_ sheet: Sheet) {
        active.pause()
        route = sheet
    }

    mutating func toggleFollow(_ person: Artist) {
        if !following.insert(person.id).inserted { following.remove(person.id) }
    }
}
