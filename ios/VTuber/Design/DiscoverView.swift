import SwiftUI
import Foundation

struct DiscoverView: View {
    @Binding var app: Dashboard
    let catalogueRevision: Int
    let artwork: CGFloat?
    let availableWidth: CGFloat
    let accessible: Bool
    let visit: (Artist, Metric) -> Void
    let follow: (Artist) -> Void
    let chooseSong: (Song) -> Void
    @Environment(\.colorScheme) private var scheme
    private struct SearchResult {
        let key: String
        let rows: [Program]
    }
    @State private var result: SearchResult?
    private var queryKey: String { String(app.guide.revision) + ":" + app.browse.term }
    private var palette: Palette { Palette(scheme) }
    private var music: Bool { app.tab == .music }
    private var main: Bool { music || app.tab == .now }
    private var tint: Color { music || app.tab == .following ? palette.music : palette.now }
    private var current: Guide.Filter { app.browse.filter }
    private var titles: [String] { app.tab == .following ? ["关注动态", "稍后看", "已关注"] : ["节目和音乐", "艺人和作品"] }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if main {
                if current.mixed {
                    #if os(iOS)
                    highlights
                    #else
                    // A cold browser first mounts tappable navigation. Only
                    // this child redraws when the first program is ready.
                    PreviewSection(title: "正在载入节目…", height: 176, delay: 245) {
                        highlights
                    }
                    #endif
                } else {
                    if current == .live && !accessible { liveRail }
                    rows(app.guide.items(current), empty: "暂无" + current.section, hint: emptyHint)
                }
            } else {
                PillPicker(labels: titles, selected: app.browse.section, tint: tint) { index in
                    app.browse.section = index
                    app.browse.page = 0
                }
                if app.browse.section == titles.count - 1 {
                    Directory(tab: app.tab, archive: app.archive, guide: app.guide, following: app.following, position: $app.directory,
                              insideScroll: true, catalogueRevision: catalogueRevision, visit: visit, follow: follow,
                              chooseSong: chooseSong)
                        .id(app.tab.rawValue)
                } else if app.tab == .following {
                    if app.browse.section == 0 {
                        followedFeed
                        if app.following.isEmpty {
                            Button { app.jump(.now); app.browse = BrowseState(filter: .live) } label: {
                                Text("去看直播").font(.subheadline.bold()).foregroundStyle(tint)
                                    .frame(maxWidth: .infinity, minHeight: 44).panel(palette.paper)
                            }.buttonStyle(.plain)
                        }
                    } else {
                        rows(app.guide.saved(app.bookmarks), empty: "还没有收藏",
                             hint: "在节目和作品里轻点「收藏到稍后看」，把想看的内容留在这里。")
                    }
                } else {
                    programSearch
                }
            }
        }
        .padding(.bottom, 12)
    }

    @ViewBuilder private var programSearch: some View {
        let key = queryKey
        let term = app.browse.term
        SearchBox(placeholder: "节目、歌名、艺人或烤肉组", text: $app.browse.term)
            .onChange(of: term) { _, _ in app.browse.page = 0 }
            .task(id: key) {
                guard !term.isEmpty, key != result?.key else { return }
                do {
                    // Avoid scanning the guide on every layout or presenting
                    // stale matches after clearing, switching or refreshing.
                    try await Task.sleep(nanoseconds: 180_000_000)
                    let matches = try await app.guide.searchInBatches(term)
                    try Task.checkCancellation()
                    guard key == queryKey else { return }
                    result = SearchResult(key: key, rows: matches)
                } catch { /* A newer query superseded this one. */ }
            }
        if term.isEmpty || key == result?.key {
            rows(term.isEmpty ? app.guide.all : (result?.rows ?? []), empty: "没有匹配的内容",
                 hint: "试试艺人名、歌名、翻唱、歌回或烤肉。")
                .id(app.browse.page)
        } else {
            Text("正在搜索节目…").font(.footnote).foregroundStyle(palette.secondary)
                .frame(maxWidth: .infinity, minHeight: 64)
        }
    }

    @ViewBuilder private var followedFeed: some View {
        let scopes = app.guide.scopes(for: app.following, keeping: current)
        if scopes.count > 1 {
            ContentTabs(filters: scopes, selection: current, follows: true,
                        scroll: CGFloat(scopes.count * 46) > availableWidth) { scope in
                app.browse = BrowseState(filter: scope)
            }
        }
        let hint = app.following.isEmpty ? "在直播卡片或作品详情里点爱心，就能在这里看到他们的新节目。"
            : (current == .home ? "关注的成员有新节目时会在这里显示。" : "切换到全部，查看他们的其他节目和作品。")
        rows(app.guide.followed(app.following, in: current),
             empty: app.following.isEmpty ? "还没有关注的成员" : "暂时没有相关节目", hint: hint)
            .id(current)
    }

    private var emptyHint: String {
        if current == .live { return "看看直播预告，或从往期节目里找回放。" }
        return music ? "可以切换到精选，看看其他作品。" : "可以切换分类查看其他节目。"
    }

    /// One shortcut per channel, in the schedule's order. A broadcaster with
    /// multiple videos still has just one member destination.
    private var liveRail: some View {
        var seen = Set<String>()
        let members = app.guide.items(.live).compactMap { $0.artists.first }.filter { seen.insert($0.id).inserted }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(members) { member in
                    Button { visit(member, .views) } label: {
                        VStack(spacing: 4) {
                            Portrait(artist: member, size: 38)
                                .padding(2).background(palette.paper, in: Circle())
                                .padding(2).background(palette.now, in: Circle())
                            Text(member.name).font(.caption2).lineLimit(1)
                        }.frame(width: 62).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("打开直播成员 " + member.name)
                }
            }.padding(.vertical, 3)
        }
    }

    @ViewBuilder private var highlights: some View {
        if let lead = app.featured {
            let sections = app.guide.shelves(music: music, lead: lead)
            let picks = music && !accessible ? app.guide.recommendations(after: lead) : [lead]
            let excluded = Set(picks.map(\.id))
            LazyVStack(alignment: .leading, spacing: 4) {
                if music && !accessible {
                    recommendations(picks)
                } else {
                    card(lead, featured: true)
                }
                #if os(iOS)
                ForEach(sections) { section in shelf(section, excluding: excluded) }
                #else
                PreviewShelves(sections: sections, paused: app.route != nil) { section in
                    shelf(section, excluding: excluded)
                }
                #endif
            }
        } else {
            EmptyNote(icon: "calendar", title: music ? "暂未收录作品" : "暂未收录节目",
                      detail: "可以稍后刷新，或查看已收藏的内容。")
        }
    }

    private func recommendations(_ picks: [Program]) -> some View {
        let width = min(365, max(246, availableWidth - 24))
        let size = min(118, max(86, width * 0.33))
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(picks) { item in
                    MusicSpotlight(item: item, size: size) { app.open(.program(item)) }
                        .frame(width: width)
                }
            }
        }
    }

    private func shelf(_ section: Guide.Filter, excluding ids: Set<String>) -> some View {
        #if os(iOS)
        let limit = section == .clip || section == .karaoke ? 2 : 1
        #else
        let limit = 1
        #endif
        let candidates = app.guide.shelfItems(section, following: app.following)
        let slice = Array(candidates.lazy.filter { !ids.contains($0.id) }.prefix(limit))
        return VStack(alignment: .leading, spacing: 4) {
            if !slice.isEmpty {
                Button { app.browse = BrowseState(filter: section) } label: {
                    HStack {
                        Text(section.section).font(.system(.headline, design: .rounded, weight: .bold))
                        Spacer()
                        Text("查看全部").font(.subheadline).foregroundStyle(tint)
                        Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(tint)
                    }.padding(.horizontal, 4).frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("查看全部" + section.section)
                ForEach(slice) { item in card(item) }
            }
        }
    }

    private func card(_ item: Program, featured: Bool = false) -> some View {
        ProgramCard(item: item, airTime: app.airTime(item), featured: featured,
                    availableWidth: availableWidth, artwork: artwork,
                    followed: !app.following.isDisjoint(with: item.artistIDs),
                    follow: item.kind.scheduled ? follow : nil) { app.open(.program(item)) }
    }

    private func rows(_ values: [Program], empty: String, hint: String) -> some View {
        let page = app.browse.page
        return LazyVStack(alignment: .leading, spacing: 7) {
            if values.isEmpty {
                EmptyNote(icon: app.tab == .search ? "magnifyingglass" :
                            (app.tab == .following && app.browse.section == 0 ? "heart" : "bookmark"),
                          title: empty, detail: hint)
            } else {
                #if os(iOS)
                ForEach(values) { item in card(item) }
                #else
                let slice = Pages.slice(values, page: page)
                ForEach(slice.prefix(1)) { item in card(item) }
                ForEach(slice.dropFirst()) { item in
                    let offset = slice.firstIndex { $0.id == item.id } ?? slice.startIndex
                    PreviewSection(title: "正在载入节目…", height: 95,
                                   delay: UInt64(max(1, offset - slice.startIndex) * 225)) {
                        card(item)
                    }
                }
                #endif
                PageLinks(page: page, count: values.count, tint: tint) { app.browse.page = $0 }
            }
        }
    }
}

#if !os(iOS)
/// Each mounted row owns only its successor. Appending the last shelf must
/// not recreate the program card and earlier shelves on a single UI worker.
/// Pause hidden work while showing a detail, preserving the scroll height.
private struct PreviewShelves<Row: View>: View {
    let sections: [Guide.Filter]
    let paused: Bool
    var index = 0
    let row: (Guide.Filter) -> Row
    @State private var mounted = false

    var body: some View {
        if index < sections.count {
            VStack(alignment: .leading, spacing: 4) {
                if mounted {
                    row(sections[index])
                    if index + 1 < sections.count {
                        PreviewShelves<Row>(sections: sections, paused: paused,
                                             index: index + 1, row: row)
                    }
                } else {
                    Text(paused ? "" : "正在载入节目…")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity).padding(.top, 20)
                        .frame(height: CGFloat(sections.count - index) * 148, alignment: .top)
                        .task(id: paused) {
                            guard !paused else { return }
                            do {
                                try await Task.sleep(nanoseconds: 245_000_000)
                                try Task.checkCancellation()
                                mounted = true
                            } catch { /* Replaced, dismissed or paused. */ }
                        }
                }
            }
        }
    }
}
#endif
