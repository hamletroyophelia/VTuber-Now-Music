import SwiftUI
import Foundation

struct DiscoverView: View {
    @Binding var app: Dashboard
    let ready: Bool
    let catalogueRevision: Int
    let artwork: CGFloat?
    let visit: (Artist, Metric) -> Void
    let follow: (Artist) -> Void
    let chooseSong: (Song) -> Void
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var music: Bool { app.tab == .music }
    private var main: Bool { music || app.tab == .now }
    private var tint: Color { music || app.tab == .following ? palette.music : palette.now }
    private var current: Guide.Filter { app.browse.filter }
    private var scope: [Guide.Filter] { music ? Guide.Filter.music : Guide.Filter.now }
    private var titles: [String] { app.tab == .following ? ["关注动态", "稍后看", "已关注"] : ["节目和音乐", "艺人和作品"] }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if main {
                PillPicker(labels: scope.map(\.rawValue), selected: scope.firstIndex(of: current) ?? 0, tint: tint) { index in
                    choose(scope[index])
                }
                if ready {
                    if current.mixed {
                        highlights
                    } else {
                        rows(app.guide.items(current), empty: "暂无" + current.section, hint: "可以切换分类查看其他节目与作品。")
                    }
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
                        rows(app.guide.all.filter { !app.following.isDisjoint(with: $0.artistIDs) },
                             empty: app.following.isEmpty ? "还没有关注的成员" : "暂时没有相关节目",
                             hint: "从直播、烤肉或音乐打开详情，轻点艺人旁的爱心，在这里看他们的动态。")
                    } else {
                        rows(app.guide.saved(app.bookmarks), empty: "还没有收藏",
                             hint: "在节目和作品里轻点「收藏到稍后看」，把想看的内容留在这里。")
                    }
                } else {
                    SearchBox(placeholder: "节目、歌名、艺人或烤肉组", text: $app.browse.term)
                        .onChange(of: app.browse.term) { _, _ in app.browse.page = 0 }
                    rows(app.guide.search(app.browse.term), empty: "没有匹配的内容", hint: "试试艺人名、歌名、翻唱、歌回或烤肉。")
                        .id(app.browse.page)
                }
            }
        }
        .padding(.bottom, 12)
    }

    private func choose(_ filter: Guide.Filter) {
        app.browse = BrowseState(filter: filter)
    }

    private var highlights: some View {
        let sections = app.guide.highlights(music: music)
        let lead = sections.first.flatMap { app.guide.items($0).first }
        return LazyVStack(alignment: .leading, spacing: 6) {
            if let lead {
                ProgramCard(item: lead, featured: true, artwork: artwork) { app.open(.program(lead)) }
                #if os(iOS)
                ForEach(Array(sections.dropFirst())) { section in
                    shelf(section, excluding: lead.id)
                }
                #else
                // The lead needs to respond even while the rest of the guide
                // is still being laid out by the single web worker.
                PreviewSection(title: "正在载入节目…", height: 100, delay: 480) {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(sections.dropFirst())) { section in
                            let index = sections.firstIndex(of: section) ?? 1
                            PreviewSection(title: section.section, height: 130, delay: UInt64(index * 640 - 350)) {
                                shelf(section, excluding: lead.id)
                            }
                        }
                    }
                }
                #endif
            } else {
                EmptyNote(icon: "calendar", title: "暂无内容", detail: "请稍后再试。")
            }
        }
    }

    private func shelf(_ section: Guide.Filter, excluding id: String) -> some View {
        let limit = section == .clip || section == .karaoke ? 2 : 1
        let slice = Array(app.guide.items(section).lazy.filter { $0.id != id }.prefix(limit))
        return VStack(alignment: .leading, spacing: 6) {
            if !slice.isEmpty {
                Button { choose(section) } label: {
                    HStack {
                        Text(section.section).font(.system(.title3, design: .rounded, weight: .bold))
                        Spacer()
                        Text("查看全部").font(.subheadline).foregroundStyle(tint)
                        Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(tint)
                    }.padding(.horizontal, 4).frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("查看全部" + section.section)
                ForEach(slice) { item in
                    #if os(iOS)
                    ProgramCard(item: item) { app.open(.program(item)) }
                    #else
                    // Allow the first clip or song to accept taps before
                    // rendering the second card on the same preview worker.
                    if item.id == slice.first?.id {
                        ProgramCard(item: item) { app.open(.program(item)) }
                    } else {
                        PreviewSection(title: "正在载入节目…", height: 86, delay: 340) {
                            ProgramCard(item: item) { app.open(.program(item)) }
                        }
                    }
                    #endif
                }
            }
        }
    }

    private func rows(_ values: [Program], empty: String, hint: String) -> some View {
        let page = app.browse.page
        return LazyVStack(alignment: .leading, spacing: 8) {
            if values.isEmpty {
                EmptyNote(icon: "bookmark", title: empty, detail: hint)
            } else {
                #if os(iOS)
                ForEach(values) { item in
                    ProgramCard(item: item) { app.open(.program(item)) }
                }
                #else
                let slice = Pages.slice(values, page: page)
                ForEach(slice.prefix(1)) { item in
                    ProgramCard(item: item) { app.open(.program(item)) }
                }
                ForEach(slice.dropFirst()) { item in
                    let offset = slice.firstIndex { $0.id == item.id } ?? slice.startIndex
                    PreviewSection(title: "正在载入节目…", height: 97,
                                   delay: UInt64(max(1, offset - slice.startIndex) * 310)) {
                        ProgramCard(item: item) { app.open(.program(item)) }
                    }
                }
                #endif
                PageLinks(page: page, count: values.count, tint: tint) { app.browse.page = $0 }
            }
        }
    }
}
