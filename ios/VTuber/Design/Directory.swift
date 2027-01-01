import SwiftUI
import Foundation

struct SearchBox: View {
    let placeholder: String
    @Binding var text: String
    @FocusState private var editing: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Palette(scheme).secondary)
            TextField(placeholder, text: $text)
                .font(.body)
                .autocorrectionDisabled()
                .focused($editing)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                #endif
                .onSubmit { editing = false }
                .accessibilityLabel(placeholder)
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Palette(scheme).secondary)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("清除搜索")
            }
        }
        .padding(.leading, 15).padding(.trailing, 5)
        .frame(minHeight: 44)
        .background(Palette(scheme).track, in: Capsule())
    }
}

struct Directory: View {
    let tab: SectionTab
    let archive: Archive
    let guide: Guide
    let following: Set<String>
    @Binding var position: DirectoryPosition
    let insideScroll: Bool
    let catalogueRevision: Int
    let visit: (Artist, Metric) -> Void
    let follow: (Artist) -> Void
    let chooseSong: (Song) -> Void
    @State private var found = [SongMatch]()
    @State private var showing: String?
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var term: String { position.term }
    private var category: Category { position.category }
    private var songsOnly: Bool { tab == .search && position.songsOnly }
    private var page: Int { position.page }
    private var query: String { (songsOnly ? category.rawValue + String(catalogueRevision) : "") + ":" + term }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if tab != .following || !following.isEmpty {
                SearchBox(placeholder: songsOnly ? "艺人或作品名" : "姓名或英文名",
                          text: $position.term)
            }
            if tab == .search {
                PillPicker(labels: ["艺人", "作品"], selected: songsOnly ? 1 : 0, tint: palette.now) {
                    position.songsOnly = $0 == 1
                }
                if songsOnly { CategoryPicker(category: $position.category) }
            }
            Group {
                if songsOnly {
                    works
                } else {
                    people
                }
            }
            .frame(maxWidth: .infinity)
            .scrollIf(!insideScroll)
            .id(String(page) + query)
        }
        .onChange(of: query) { _, _ in position.page = 0 }
        .task(id: query) {
            guard songsOnly else { return }
            // Coalesce keystrokes. Find, sort and deduplicate once per query.
            let current = query
            do {
                try await Task.sleep(nanoseconds: 155_000_000)
                let matches = try await SongMatch.search(archive, people: Library.people,
                                                         term: term, category: category, guide: guide)
                try Task.checkCancellation()
                if current == query { found = matches; showing = current }
            } catch { /* Superseded query. */ }
        }
    }

    private var people: some View {
        let displayed = Library.people.filter { (tab != .following || following.contains($0.id)) && $0.matches(term) }
        return LazyVStack(alignment: .leading, spacing: 5) {
            if tab == .following && following.isEmpty {
                EmptyNote(icon: "heart", title: "还没有关注的成员", detail: "在节目或作品详情里轻点成员的爱心。Now 和 Music 共用这份名单。")
            } else if displayed.isEmpty {
                EmptyNote(icon: "magnifyingglass", title: "没有匹配的结果", detail: tab == .search ? "可以切换到作品搜索。" : "请试试英文名或日文名。")
            } else {
                ForEach(Pages.slice(displayed, page: page)) { artist in
                    ArtistRow(artist: artist, saved: following.contains(artist.id),
                              open: { visit(artist, tab == .music || tab == .search ? .listeners : .views) },
                              save: { follow(artist) })
                }
                PageLinks(page: page, count: displayed.count, tint: palette.now) { position.page = $0 }
            }
        }.padding(.bottom, 12)
    }

    private var works: some View {
        LazyVStack(alignment: .leading, spacing: 5) {
            if showing != query {
                ProgressView("正在查找作品…").frame(maxWidth: .infinity).padding()
            } else if found.isEmpty {
                EmptyNote(icon: "magnifyingglass", title: "没有找到作品", detail: "试试其他关键词或分类。")
            } else {
                ForEach(Pages.slice(found, page: page)) { match in
                    SongRow(song: match.song, person: match.artist, visit: { visit(match.artist, .originals) },
                            keep: { chooseSong(match.song) })
                }
                PageLinks(page: page, count: found.count, tint: palette.music) { position.page = $0 }
            }
        }.padding(.bottom, 12)
    }
}

struct ArtistRow: View {
    let artist: Artist
    let saved: Bool
    let open: () -> Void
    let save: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette(scheme)
        HStack(spacing: 4) {
            Button(action: open) {
                HStack(spacing: 10) {
                    Portrait(artist: artist, size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(artist.name).font(.headline)
                        Text(artist.alias).font(.subheadline).foregroundStyle(palette.secondary)
                    }.lineLimit(1).minimumScaleFactor(0.72)
                    Spacer(minLength: 1)
                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(palette.secondary)
                }
                .padding(.vertical, 10).padding(.leading, 12)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(artist.name + "，查看主页")
            IconButton(icon: saved ? "heart.fill" : "heart",
                       title: (saved ? "取消关注" : "关注") + artist.name,
                       color: saved ? palette.music : palette.secondary, perform: save)
        }
        .buttonStyle(.plain).padding(.trailing, 4).panel(palette.paper)
    }
}

struct CategoryPicker: View {
    @Binding var category: Category
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let values = Category.allCases
        PillPicker(labels: values.map(\.rawValue), selected: values.firstIndex(of: category) ?? 0,
                   tint: Palette(scheme).music) { category = values[$0] }
    }
}

struct SongRow: View {
    let song: Song
    var person: Artist?
    var visit: (() -> Void)?
    let keep: () -> Void
    @State private var details = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette(scheme)
        VStack(alignment: .leading, spacing: 0) {
            Button { details.toggle() } label: {
                HStack(spacing: 10) {
                    Image(systemName: song.kind == .karaoke ? "mic.fill" : "music.note")
                        .font(.title3).foregroundStyle(palette.music)
                        .frame(width: 42, height: 42).panel(palette.music.opacity(0.09), radius: 12)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(song.title).font(.subheadline.weight(.semibold)).lineLimit(details ? nil : 2)
                        Text([person?.name, song.kind.label, song.day.map(UTC.iso)]
                            .compactMap { $0 }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(palette.secondary).lineLimit(2)
                    }
                    Spacer(minLength: 2)
                    Image(systemName: details ? "chevron.up" : "chevron.down")
                        .font(.caption.bold()).foregroundStyle(palette.secondary)
                }.padding(12).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityHint("显示作品信息和官方链接")
            if details {
                VStack(alignment: .leading, spacing: 4) {
                    if let views = song.views {
                        Text("视频播放数  " + Format.full(views))
                            .font(.subheadline.weight(.medium)).monospacedDigit()
                    }
                    if let artist = person, let visit {
                        Button(artist.name + " · 艺人主页", action: visit)
                            .font(.subheadline.bold()).foregroundStyle(palette.music)
                            .frame(minHeight: 44)
                    }
                    if let url = song.youtube {
                        Button("收至迷你栏", action: keep)
                            .font(.subheadline.bold()).foregroundStyle(palette.music)
                            .frame(minHeight: 44)
                        OfficialLink(title: "在 YouTube 打开", url: url, tint: palette.music)
                    }
                }
                .padding(.horizontal, 12).padding(.bottom, 12)
            }
        }.frame(maxWidth: .infinity, alignment: .leading).panel(palette.paper)
    }
}

struct OfficialLink: View {
    let title: String
    let url: URL
    let tint: Color
    var explainPreview = true

    var body: some View {
        #if os(iOS)
        Link(destination: url) {
            HStack(spacing: 5) {
                Text(title)
                Image(systemName: "arrow.up.right")
            }.font(.subheadline.bold()).frame(minHeight: 44).contentShape(Rectangle())
        }.foregroundStyle(tint)
        #else
        // The private preview is sandboxed. Show the verified destination
        // instead of displaying an inoperative playback or external-link button.
        VStack(alignment: .leading, spacing: 4) {
            Text(title + (explainPreview ? " · 预览中仅显示地址" : "")).font(.caption.weight(.semibold))
            Text(url.absoluteString).font(.caption).foregroundStyle(tint).textSelection(.enabled)
        }
        #endif
    }
}
