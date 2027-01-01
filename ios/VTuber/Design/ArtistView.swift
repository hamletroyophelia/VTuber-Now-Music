import SwiftUI

struct SheetHeader: View {
    let title: String
    let close: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack {
            Text(title).font(.title2.bold()).lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 2)
            IconButton(icon: "xmark", title: "关闭", color: Palette(scheme).secondary, filled: true, perform: close)
        }.padding(.top, 12).padding(.bottom, 6)
    }
}

struct ArtistView: View {
    let artist: Artist
    let initial: Metric
    let archive: Archive
    let requestHistory: (() -> Void)?
    let songs: [Song]
    let programs: [Program]
    let airTime: AirTime
    let showProgram: (Program) -> Void
    let chooseSong: (Song) -> Void
    let followed: Bool
    let syncing: Bool
    let notice: String
    let follow: () -> Void
    let refresh: () -> Void
    let close: () -> Void
    @State private var choice: Metric?
    @State private var selectedPanel: Int?
    @State private var programsPage = 0
    @State private var worksPage = 0
    private var panel: Int { selectedPanel ?? (initial.isNow && !programs.isEmpty ? 0 : 1) }
    @State private var recent = true
    @State private var category = Category.all
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var selected: Metric {
        if let choice { return choice }
        let fields = archive.available(for: artist.id)
        if fields.contains(initial) { return initial }
        return fields.first { $0.isNow == initial.isNow } ?? fields.first ?? initial
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: initial.isNow ? "成员主页" : "艺人主页", close: close)
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 12) {
                    heading
                    PillPicker(labels: ["节目", "作品", "个人趋势"], selected: panel,
                               tint: palette.accent(initial)) { selectedPanel = $0 }
                    if panel == 2 {
                        if let requestHistory {
                            Text("正在绘制趋势…").font(.footnote).foregroundStyle(palette.secondary)
                                .task { requestHistory() }
                        } else {
                            trends
                        }
                    } else if panel == 0 {
                        if programs.isEmpty {
                            EmptyNote(icon: "calendar", title: "暂未收录相关节目", detail: "可以查看作品或前往官方频道。")
                        } else {
                            ForEach(Pages.slice(programs, page: programsPage)) { item in
                                ProgramCard(item: item, airTime: airTime) { showProgram(item) }
                            }
                            PageLinks(page: programsPage, count: programs.count, tint: palette.now) { programsPage = $0 }
                        }
                        destinations
                    } else {
                        #if os(iOS)
                        if !notice.isEmpty { Text(notice).font(.caption).foregroundStyle(palette.secondary) }
                        catalogue
                        destinations
                        #else
                        PreviewSection(title: "正在整理作品…", height: 48, delay: 430) {
                            VStack(alignment: .leading, spacing: 12) {
                                catalogue
                                destinations
                            }
                        }
                        #endif
                    }
                }
                .padding(.bottom, 22)
            }
        }
        .padding(.horizontal, 16).frame(maxWidth: 700)
    }

    private var heading: some View {
        HStack(spacing: 10) {
            Portrait(artist: artist, size: 60)
            VStack(alignment: .leading, spacing: 3) {
                Text(artist.name).font(.title3.bold()).lineLimit(2).minimumScaleFactor(0.72)
                Text(artist.alias).font(.subheadline).foregroundStyle(palette.secondary).lineLimit(2)
            }
            Spacer(minLength: 2)
            #if os(iOS)
            IconButton(icon: syncing ? "stop.fill" : "arrow.clockwise",
                       title: syncing ? "停止更新" : "更新此成员", color: palette.secondary, perform: refresh)
            #endif
            IconButton(icon: followed ? "heart.fill" : "heart", title: followed ? "取消关注" : "关注",
                       color: palette.music, filled: true, perform: follow)
        }
        .padding(.horizontal, 12).padding(.vertical, 14).panel(palette.paper)
    }

    private var trends: some View {
        let metric = selected
        let accent = palette.accent(metric)
        let available = archive.available(for: artist.id)
        let options: [Metric] = metric.isNow ? [.subscribers, .views] : [.listeners, .originals, .followers]
        let series = archive.series(artist.id, metric)
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text("个人趋势").font(.headline).lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength: 2)
                PillPicker(labels: ["近 30 天", "全部"], selected: recent ? 0 : 1, tint: accent) { recent = $0 == 0 }
                    .frame(width: 142)
            }
            PillPicker(labels: ["Now", "Music"], selected: metric.isNow ? 0 : 1, tint: accent) { index in
                let now = index == 0
                choice = available.first { $0.isNow == now } ?? (now ? .views : .listeners)
            }
            HStack(spacing: 5) {
                ForEach(options) { field in
                    let samples = archive.series(artist.id, field)
                    let latest = samples.keys.max()
                    let value = latest.flatMap { samples[$0]?.value }
                    Button { choice = field } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(field.label).font(.caption.weight(.semibold))
                                .foregroundStyle(field == metric ? accent : palette.secondary)
                            Text(value.map { Format.compact($0) } ?? "—")
                                .font(.system(.headline, design: .rounded, weight: .bold))
                                .monospacedDigit()
                            Text(latest.map { String(UTC.iso($0).suffix(5)) } ?? "无记录")
                                .font(.caption2).foregroundStyle(palette.secondary)
                        }
                        .lineLimit(1).minimumScaleFactor(0.65)
                        .padding(.horizontal, 6).padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .panel(field == metric ? accent.opacity(0.095) : Color.clear, radius: 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(field == metric ? .isSelected : [])
                }
            }
            if series.isEmpty {
                EmptyNote(icon: "chart.bar", title: "暂无" + metric.label, detail: "其他指标可单独查看。")
            } else {
                TrendView(trend: Trend(series, through: nil, recent: recent), artist: artist, metric: metric)
                    .id(metric.rawValue + String(recent))
            }
            Text(metric.source + " · UTC").font(.caption).foregroundStyle(palette.secondary)
        }
        .padding(10).panel(palette.paper, radius: 19)
    }

    @ViewBuilder private var catalogue: some View {
        let works = self.songs
        let songs = works.filter { category.includes($0) }
        HStack {
            Text("作品").font(.title3.bold())
            Spacer()
            if !works.isEmpty {
                Text(archive.checked["songs." + artist.id] == nil ? "历史选录" : "已更新")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }.padding(.horizontal, 3)
        if works.isEmpty {
            EmptyNote(icon: "music.note", title: "暂无作品选录", detail: "可以在下方查看这位成员的官方频道。")
        } else {
            CategoryPicker(category: $category).onChange(of: category) { _, _ in worksPage = 0 }
            if songs.isEmpty {
                EmptyNote(icon: "music.note", title: "该分类暂无记录", detail: "切换到「全部」查看其他已收录的作品。")
            } else {
                ForEach(Pages.slice(songs, page: worksPage)) { song in
                    SongRow(song: song, keep: { chooseSong(song) })
                }
                PageLinks(page: worksPage, count: songs.count, tint: palette.music) { worksPage = $0 }
            }
        }
    }

    private var destinations: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("官方主页").font(.headline)
            if let url = URL(string: "https://www.youtube.com/channel/" + artist.id) {
                OfficialLink(title: "YouTube 频道", url: url, tint: palette.now)
            }
            if !artist.spotify.isEmpty, let url = URL(string: "https://open.spotify.com/artist/" + artist.spotify) {
                OfficialLink(title: "Spotify 艺人主页", url: url, tint: palette.music)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(14).panel(palette.paper)
    }
}
