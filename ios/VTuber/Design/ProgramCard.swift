import SwiftUI
import Foundation

/// A small printed sleeve for each program when a publisher image is
/// unavailable. No imitation play controls or manufactured video frames.
struct ProgramArt: View {
    let item: Program
    var featured = false
    private var mark: String {
        switch item.kind {
        case .clip: return "译"
        case .archive: return "回"
        case .planned: return "预"
        case .live: return "播"
        case .karaoke: return "唱"
        case .release: return "新"
        case .original: return "原"
        case .cover: return "翻"
        case .mv: return "MV"
        }
    }

    private var coverLine: String {
        if item.kind == .clip && !item.credit.isEmpty { return item.credit }
        if item.artistIDs.count > 1 && item.kind.isWork { return item.headline }
        return item.byline
    }

    private var ink: [Color] {
        let options: [[String]]
        if item.kind.isMusic {
            options = [["442153","BC2C68","FF9465"], ["291C51","7E3EC3","EF679D"], ["5A2143","C5414D","FFA970"]]
        } else if item.kind == .clip {
            options = [["302965","5955BE","FF88BE"], ["33315D","217B96","4CD8C3"], ["293963","8E4994","FF9886"]]
        } else {
            options = [["102B5F","1968A7","53DACA"], ["28265B","465EC2","7FC1FB"], ["12365C","3666C3","7AA9FA"]]
        }
        var colors = options[item.key.utf8.reduce(0) { ($0 + Int($1)) % 3 }]
        if let first = item.artistIDs.first, let member = Library.byID[first], member.color.utf8.count == 6 {
            colors[2] = member.color
        }
        return colors.map { Color(hex: $0) }
    }

    var body: some View {
        ZStack {
            if featured {
                sleeve
            } else {
                let colors = ink
                LinearGradient(colors: colors, startPoint: .bottomLeading, endPoint: .topTrailing)
                Text(mark).font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 47, height: 47).background(Color.white.opacity(0.17), in: Circle())
            }
            #if os(iOS)
            if let url = item.artwork {
                GeometryReader { geo in
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill().frame(width: geo.size.width, height: geo.size.height).clipped()
                        }
                    }
                }
            }
            #endif
        }
        .clipShape(RoundedRectangle(cornerRadius: featured ? 16 : 11, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var sleeve: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let x = w * 0.78
            let y = h * 0.53
            let r = h * 0.59
            let colors = ink
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: colors, startPoint: .bottomLeading, endPoint: .topTrailing)
                Circle().fill(Color.white.opacity(0.16)).frame(width: r * 2, height: r * 2)
                    .position(x: x, y: y)
                SleevePrint(width: w, height: h, x: x, y: y, radius: r)
                Circle().fill(Color.white.opacity(0.94)).frame(width: r * 0.8, height: r * 0.8)
                    .position(x: x, y: y)
                Text(mark).font(.system(size: r * (mark.count == 1 ? 0.37 : 0.24), weight: .heavy, design: .rounded))
                    .foregroundStyle(colors[1])
                    .position(x: x, y: y)
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.kind == .clip ? "CLIP" : (item.kind.isMusic ? item.kind.label : "VTUBER NOW"))
                        .font(.system(.caption2, design: .rounded, weight: .bold))
                    Text(coverLine).font(.system(w < 225 ? .subheadline : .title2, design: .rounded, weight: .bold))
                        .lineLimit(2).minimumScaleFactor(0.7)
                }
                .foregroundStyle(Color.white)
                .frame(width: w * 0.53, alignment: .leading)
                .position(x: w * 0.32, y: h * 0.39)
            }.frame(width: w, height: h).clipped()
        }
    }
}

/// Print the decorative lines independently of the title and tap target.
/// iOS draws everything immediately. The preview defers just these two paths.
private struct SleevePrint: View {
    let width: CGFloat
    let height: CGFloat
    let x: CGFloat
    let y: CGFloat
    let radius: CGFloat
    #if os(iOS)
    private let visible = true
    #else
    @State private var visible = false
    #endif

    var body: some View {
        ZStack {
            Color.clear
            if visible {
                let w = width
                let h = height
                let r = radius
                Path { path in
                    for i in 1...6 {
                        let d = r * (0.44 + CGFloat(i) * 0.08)
                        path.addEllipse(in: CGRect(x: x - d, y: y - d, width: 2 * d, height: 2 * d))
                    }
                }.stroke(Color.white.opacity(0.23), lineWidth: 1)
                Path { path in
                    for i in 0..<21 {
                        let h2 = h * CGFloat(1 + (i * i + i * 11 + 3) % 17) / 90
                        let bar = w / 111
                        let xx = w * 0.06 + CGFloat(i) * bar * 2.2
                        #if os(iOS)
                        path.addRoundedRect(in: CGRect(x: xx, y: h * 0.76 - h2 / 2, width: bar, height: h2),
                                            cornerSize: CGSize(width: bar / 2, height: bar / 2))
                        #else
                        // Keep the same envelope with fewer path segments on the
                        // WebAssembly renderer. Only this decoration changes.
                        path.addRect(CGRect(x: xx, y: h * 0.76 - h2 / 2, width: bar, height: h2))
                        #endif
                    }
                }.fill(Color.white.opacity(0.6))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        #if !os(iOS)
        .task {
            guard !visible else { return }
            do {
                try await Task.sleep(nanoseconds: 230_000_000)
                try Task.checkCancellation()
                visible = true
            } catch { /* The user opened a program immediately. */ }
        }
        #endif
    }
}

struct ProgramCard: View {
    let item: Program
    var featured = false
    var artwork: CGFloat? = nil
    let open: () -> Void
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var tint: Color { item.kind.isMusic ? palette.music : palette.now }

    var body: some View {
        Button(action: open) {
            Group {
                if featured, let artwork {
                    HStack(spacing: 14) {
                        ProgramArt(item: item, featured: true)
                            .frame(width: artwork, height: artwork * 9 / 16)
                        caption.padding(.trailing, 6)
                    }
                } else if featured {
                    VStack(alignment: .leading, spacing: 9) {
                        ProgramArt(item: item, featured: true).aspectRatio(2.15, contentMode: .fit)
                        caption.padding(.horizontal, 7).padding(.bottom, 6)
                    }
                } else {
                    HStack(spacing: 11) {
                        ProgramArt(item: item)
                            .frame(width: item.kind == .release ? 78 : 108, height: item.kind == .release ? 78 : 66)
                        caption
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(featured ? 7 : 10)
            .panel(palette.paper, radius: featured ? 22 : 17)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("查看" + item.kind.label + " " + item.headline + " " + item.byline + " " + item.date)
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Text(item.kind.label).foregroundStyle(tint).fontWeight(.semibold)
                Text(item.dateShort).foregroundStyle(palette.secondary).monospacedDigit()
            }.font(.caption).lineLimit(1).minimumScaleFactor(0.78)
            Text(item.headline)
                .font(featured ? .headline : .subheadline.weight(.semibold))
                .lineLimit(2).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(item.kind == .clip ? item.credit : item.byline)
                .font(featured ? .subheadline : .caption)
                .foregroundStyle(palette.secondary).lineLimit(1)
        }
    }
}

/// A shortcut to the selected work. The official provider controls playback.
struct WorkBar: View {
    let item: Program
    let open: () -> Void
    let clear: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette(scheme)
        HStack(spacing: 0) {
            Button(action: open) {
                HStack(spacing: 9) {
                    ProgramArt(item: item).frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.headline).font(.subheadline.weight(.semibold)).lineLimit(1)
                        Text(item.kind.label + " · " + item.byline)
                            .font(.caption).foregroundStyle(palette.secondary).lineLimit(1)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.up").font(.subheadline.bold()).foregroundStyle(palette.music)
                }.frame(minHeight: 52).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("打开已选作品 " + item.headline + " " + item.byline)
            IconButton(icon: "xmark", title: "清除迷你栏", color: palette.secondary, perform: clear)
        }
        .padding(.leading, 6).padding(.vertical, 5)
        .panel(palette.paper, radius: 18)
        .shadow(color: .black.opacity(0.06), radius: 6, y: 1)
        .frame(maxWidth: 520)
    }
}

struct ProgramSheet: View {
    let item: Program
    let saved: Bool
    let following: Set<String>
    let wide: Bool
    let bookmark: () -> Void
    let keep: () -> Void
    let follow: (Artist) -> Void
    let visit: (Artist, Metric) -> Void
    let close: () -> Void
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var tint: Color { item.kind.isMusic ? palette.music : palette.now }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: item.kind.label, close: close)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    if wide {
                        HStack(alignment: .top, spacing: 14) {
                            ProgramArt(item: item, featured: true)
                                .frame(width: item.kind == .release ? 126 : 208,
                                       height: item.kind == .release ? 126 : 117)
                            descriptionBlock.frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        ProgramArt(item: item, featured: true)
                            .aspectRatio(item.kind == .release ? 1 : 16.0 / 9.0, contentMode: .fit)
                            .frame(maxWidth: item.kind == .release ? 290 : 540)
                            .frame(maxWidth: .infinity)
                        descriptionBlock
                    }
                    HStack(spacing: 8) {
                        Button(action: bookmark) {
                            HStack(spacing: 4) {
                                Image(systemName: saved ? "bookmark.fill" : "bookmark")
                                Text(saved ? "已收藏" : (item.kind.isWork ? "稍后看" : "收藏到稍后看"))
                                    .fontWeight(.semibold)
                            }.frame(maxWidth: .infinity, minHeight: 44).panel(tint.opacity(0.12))
                        }.buttonStyle(.plain).foregroundStyle(tint).accessibilityLabel(saved ? "取消收藏" : "收藏到稍后看")
                        if item.kind.isWork {
                            Button(action: keep) {
                                Text("收至迷你栏").font(.subheadline.bold())
                                    .foregroundStyle(tint)
                                    .frame(maxWidth: .infinity, minHeight: 44).panel(tint.opacity(0.12))
                            }.buttonStyle(.plain)
                        }
                    }
                    #if os(iOS)
                    links
                    ForEach(item.artists) { artist in creator(artist) }
                    #else
                    // The browser is also releasing the list we just left.
                    // Mount the title and actions before links and credits.
                    PreviewSection(title: "正在载入官方入口…", height: 90, delay: 360) { links }
                    ForEach(item.artists) { artist in
                        let index = item.artistIDs.firstIndex(of: artist.id) ?? 0
                        PreviewSection(title: artist.name, height: 66, delay: UInt64(700 + index * 290)) {
                            creator(artist)
                        }
                    }
                    #endif
                }.padding(.bottom, 24)
            }
        }.padding(.horizontal, 16).frame(maxWidth: 620)
    }

    private var descriptionBlock: some View {
        VStack(alignment: .leading, spacing: wide ? 6 : 12) {
            Text(item.headline).font(.title3.bold()).fixedSize(horizontal: false, vertical: true)
            Text(item.byline).font(.subheadline.weight(.medium))
            if !item.credit.isEmpty {
                Text("翻译剪辑 · " + item.credit).font(.subheadline).foregroundStyle(tint)
            }
            Text(item.date + (item.kind.scheduled || item.kind == .clip ? "  北京时间" : ""))
                .font(.subheadline).foregroundStyle(palette.secondary)
            if item.kind.scheduled {
                Text("日程可能变动。直播状态和回放能否观看以 YouTube 页面为准。")
                    .font(.caption).foregroundStyle(palette.secondary)
            }
        }
    }

    private func creator(_ artist: Artist) -> some View {
        ArtistRow(artist: artist, saved: following.contains(artist.id),
                  open: { visit(artist, item.kind.isMusic ? .listeners : .views) },
                  save: { follow(artist) })
    }

    private var links: some View {
        VStack(alignment: .leading, spacing: 12) {
            #if !os(iOS)
            Text("预览中仅显示地址，iOS 版可直接跳转。")
                .font(.caption).foregroundStyle(palette.secondary)
            #endif
            if let url = item.destination {
                OfficialLink(title: item.kind == .release ? "前往官方发行页" : (item.kind == .clip ? "在 YouTube 看烤肉" : "在 YouTube 打开"),
                             url: url, tint: tint, explainPreview: false)
            }
            if let url = item.originalURL { OfficialLink(title: "查看原直播", url: url, tint: palette.now, explainPreview: false) }
            if let url = item.articleURL { OfficialLink(title: "烤肉出处 · Holo Clips", url: url, tint: palette.now, explainPreview: false) }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(13).panel(palette.paper)
    }
}
