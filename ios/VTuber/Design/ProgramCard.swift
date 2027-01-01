import SwiftUI
import Foundation

/// The native target requests the publisher thumbnail. The same fallback
/// remains readable offline and never pretends to be a frame of the video.
struct ProgramArt: View {
    let item: Program
    var featured = false
    var square = false
    var detail = false

    private var mark: String {
        switch item.kind {
        case .clip: return String(item.credit.prefix(1))
        case .archive, .planned, .live: return String(item.byline.prefix(1))
        case .karaoke: return "唱"
        case .release: return "新"
        case .original: return "原"
        case .cover: return "翻"
        case .mv: return "MV"
        }
    }

    var ink: [Color] {
        let options: [[String]]
        if item.kind.isMusic {
            options = [["38213E","AB2853","FA8759"], ["2C2048","753CAA","F26790"], ["522139","B63642","F79A75"]]
        } else if item.kind == .clip {
            options = [["302965","5955AC","EE86AB"], ["233262","21718B","4CD8C3"], ["293963","834788","E99478"]]
        } else {
            options = [["102B5F","1F5DA2","52D1C4"], ["25244F","3953A9","75BCFB"], ["102A50","255EB0","7AA9FA"]]
        }
        return options[item.key.utf8.reduce(0) { ($0 + Int($1)) % 3 }].map { Color(hex: $0) }
    }

    var body: some View {
        let colors = ink
        ZStack {
            LinearGradient(colors: colors, startPoint: .bottomLeading, endPoint: .topTrailing)
            if featured {
                #if os(iOS)
                imprint
                #else
                if detail {
                    PreviewCoverMark { imprint }
                } else {
                    imprint
                }
                #endif
            } else {
                Text(mark).font(.system(square ? .headline : .title3, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: square ? 33 : 40, height: square ? 33 : 40)
                    .background(Color.black.opacity(0.23), in: Circle())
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
        .clipShape(RoundedRectangle(cornerRadius: featured ? 15 : 10, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var imprintTitle: String {
        if item.kind == .clip { return "HOLO CLIPS" }
        if item.kind.isMusic { return "VTUBER MUSIC" }
        if let artist = item.artists.first, !artist.alias.isEmpty, artist.alias != item.byline {
            return artist.alias
        }
        return item.dateShort
    }

    private var imprint: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let x = w * (square ? 0.5 : 0.78)
            let y = h * 0.5
            let r = min(w, h) * (square ? 0.42 : 0.51)
            ZStack(alignment: .topLeading) {
                Circle().fill(Color.black.opacity(square ? 0.32 : 0.10))
                    .frame(width: r * 2, height: r * 2).position(x: x, y: y)
                Path { path in
                    for i in 1...4 {
                        let d = r * (0.41 + CGFloat(i) * 0.14)
                        path.addEllipse(in: CGRect(x: x - d, y: y - d, width: 2 * d, height: 2 * d))
                    }
                }.stroke(Color.white.opacity(0.28), lineWidth: 1)
                Text(mark).font(.system(size: r * (mark.count == 1 ? 0.39 : 0.28), weight: .heavy, design: .rounded))
                    .foregroundStyle(ink[0])
                    .frame(width: r * 0.84, height: r * 0.84).background(Color.white.opacity(0.93), in: Circle())
                    .position(x: x, y: y)
                if !square {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(imprintTitle)
                            .font(.system(.caption2, design: .rounded, weight: .bold)).opacity(0.86)
                        Text(item.kind == .clip ? item.credit : item.byline)
                            .font(.system(w < 225 ? .subheadline : .title2, design: .rounded, weight: .bold))
                            .lineLimit(2).minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(.white)
                    .frame(width: w * 0.53, alignment: .leading)
                    .position(x: w * 0.32, y: h * 0.46)
                }
            }.frame(width: w, height: h).clipped()
        }
    }
}

#if !os(iOS)
/// A detail tap also hides a full list in the same browser frame. Keep the
/// cover size and colors immediately, then draw its decorative rings and
/// lettering once the title, Close and Save controls can receive a tap.
private struct PreviewCoverMark<Mark: View>: View {
    @ViewBuilder let mark: () -> Mark
    @State private var visible = false
    var body: some View {
        Group {
            if visible { mark() }
            else { Color.clear }
        }.task {
            guard !visible else { return }
            do {
                try await Task.sleep(nanoseconds: 150_000_000)
                try Task.checkCancellation()
                visible = true
            } catch { /* The detail was closed immediately. */ }
        }
    }
}
#endif

struct ProgramCard: View {
    let item: Program
    var airTime = AirTime()
    var featured = false
    var availableWidth: CGFloat = 390
    private var narrow: Bool { availableWidth <= 304 }
    private var coverRatio: CGFloat {
        #if os(iOS)
        return narrow ? 2.72 : 2.12
        #else
        // Leave room for the clip credit on a short phone. The offline
        // artwork adapts without cropping an actual publisher thumbnail.
        return narrow ? 2.86 : (availableWidth <= 355 ? 2.32 : 2.12)
        #endif
    }
    var artwork: CGFloat? = nil
    var followed = false
    var follow: ((Artist) -> Void)? = nil
    let open: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduce
    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var typeSize
    #endif
    private var palette: Palette { Palette(scheme) }
    private var tint: Color { item.kind.isMusic ? palette.music : palette.now }
    private var badge: String { airTime.badge(item) }
    private var expanded: Bool { (artwork ?? 0) >= 210 }
    private var accessibleName: String {
        let owner = item.credit.isEmpty ? item.byline : item.byline + "，译制 " + item.credit
        return "查看" + badge + " " + item.headline + " " + owner + " " + item.date
    }
    private var channel: Artist? {
        if item.artistIDs.count == 1 && item.kind.scheduled && follow != nil { return item.artists.first }
        return nil
    }
    private var bigText: Bool {
        #if os(iOS)
        return typeSize.isAccessibilitySize
        #else
        return false
        #endif
    }
    private var featureImage: some View {
        ZStack(alignment: .bottomTrailing) {
            ProgramArt(item: item, featured: true)
            Text(badge).font(.caption.weight(.bold)).lineLimit(1)
                .foregroundStyle(.white)
                .padding(.horizontal, 9).padding(.vertical, 4)
                .background(item.kind == .live ? Color(hex: "C41733") : Color.black.opacity(0.78), in: Capsule())
                .padding(7)
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Button(action: open) {
                Group {
                    if featured, let artwork, !bigText {
                        HStack(spacing: 12) {
                            featureImage.frame(width: artwork, height: artwork * 9 / 16)
                            caption.padding(.trailing, 6)
                        }
                    } else if featured || bigText {
                        VStack(alignment: .leading, spacing: 7) {
                            featureImage.aspectRatio(coverRatio, contentMode: .fit)
                            caption.padding(.horizontal, 6).padding(.bottom, 4)
                        }
                    } else {
                        HStack(spacing: 10) {
                            ProgramArt(item: item, square: item.kind == .release)
                                .frame(width: item.kind == .release ? (expanded ? 86 : 69) : (expanded ? 148 : (narrow ? 82 : 99)),
                                       height: expanded ? 86 : (item.kind == .release ? 69 : 62))
                            caption
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(featured ? 6 : 9)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibleName)
            if let channel, let follow {
                IconButton(icon: followed ? "heart.fill" : "heart",
                           title: (followed ? "取消关注" : "关注") + channel.name,
                           color: followed ? palette.music : palette.secondary) {
                    follow(channel)
                }
                .animation(controlMotion(0.15, reduced: reduce), value: followed)
                .padding(.trailing, 4).padding(.bottom, 3)
            }
        }
        .panel(palette.paper, radius: featured ? 20 : 15)
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: featured ? 5 : 3) {
            if !featured && !bigText {
                HStack(spacing: 5) {
                    Text(badge).foregroundStyle(item.kind == .live ? palette.music : tint).fontWeight(.semibold)
                    Text(item.dateShort).foregroundStyle(palette.secondary).monospacedDigit()
                }.font(.caption).lineLimit(1).minimumScaleFactor(0.82)
            }
            Text(item.listTitle)
                .font((featured || expanded) && !narrow ? .headline : .subheadline.weight(.semibold))
                .lineLimit(bigText ? nil : 2).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            let credit = item.kind == .clip ? item.credit : item.byline
            Text(featured || bigText ? credit + "  ·  " + item.dateShort : credit)
                .font((featured || expanded) && !narrow ? .subheadline : .caption)
                .foregroundStyle(palette.secondary).lineLimit(bigText ? nil : 1)
        }
        .padding(.trailing, channel == nil ? 0 : 37)
    }
}

/// Compact artwork-led recommendations, as in Scripting Music's 新发现.
struct MusicSpotlight: View {
    let item: Program
    let size: CGFloat
    let open: () -> Void

    var body: some View {
        let print = ProgramArt(item: item, featured: true, square: true)
        let colors = print.ink
        Button(action: open) {
            HStack(spacing: 13) {
                print.frame(width: size, height: size)
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.kind.label + "  ·  " + item.dateShort)
                        .font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.76)
                    Text(item.headline).font(.headline).multilineTextAlignment(.leading)
                        .lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                    Text(item.byline).font(.subheadline).lineLimit(2).multilineTextAlignment(.leading)
                        .foregroundStyle(Color.white.opacity(0.88))
                }
            }
            .foregroundStyle(.white)
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: [colors[1], colors[0]], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("查看" + item.kind.label + " " + item.headline + " " + item.byline + " " + item.date)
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
                    ProgramArt(item: item, square: true).frame(width: 42, height: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.headline).font(.subheadline.weight(.semibold)).lineLimit(1)
                        Text(item.kind.label + " · " + item.byline)
                            .font(.caption).foregroundStyle(palette.secondary).lineLimit(1)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.up").font(.subheadline.bold()).foregroundStyle(palette.music)
                }.frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("打开已选作品 " + item.headline + " " + item.byline)
            IconButton(icon: "xmark", title: "清除迷你栏", color: palette.secondary, perform: clear)
        }
        .padding(.leading, 6).padding(.vertical, 4)
        .panel(palette.paper, radius: 17)
        .shadow(color: .black.opacity(0.06), radius: 6, y: 1)
        .frame(maxWidth: 520)
    }
}

struct ProgramSheet: View {
    let item: Program
    let saved: Bool
    let airTime: AirTime
    let selected: Bool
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

    private var labelInk: Color { item.kind.isMusic ? palette.musicInk : tint }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: airTime.badge(item), close: close)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    if wide {
                        HStack(alignment: .top, spacing: 14) {
                            ProgramArt(item: item, featured: true, detail: true)
                                .frame(width: item.kind == .release ? 126 : 208,
                                       height: item.kind == .release ? 126 : 117)
                            descriptionBlock.frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        ProgramArt(item: item, featured: true, detail: true)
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
                        }.buttonStyle(.plain).foregroundStyle(labelInk).accessibilityLabel(saved ? "取消收藏" : "收藏到稍后看")
                        if item.kind.isWork {
                            Button(action: keep) {
                                Text(selected ? "已在迷你栏" : "收至迷你栏").font(.subheadline.bold())
                                    .foregroundStyle(labelInk)
                                    .frame(maxWidth: .infinity, minHeight: 44).panel(tint.opacity(0.12))
                            }.buttonStyle(.plain)
                        }
                    }
                    #if os(iOS)
                    links
                    ForEach(item.artists) { artist in creator(artist) }
                    #else
                    // Launch the credits only once the links have rendered.
                    // Save, Select and Close stay responsive during the list.
                    PreviewSection(title: "正在载入官方入口…", height: 90, delay: 360) {
                        VStack(alignment: .leading, spacing: 12) {
                            links
                            if !item.artistIDs.isEmpty {
                                PreviewRows(elements: item.artists, paused: false, spacing: 12,
                                            estimatedHeight: 78, message: "正在载入参与者…") { artist in
                                    creator(artist)
                                }
                            }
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
                Text(airTime.current ? "日程可能变动，实际播出以 YouTube 为准。" : "日程为采集时的记录，当前状态和回放请以 YouTube 为准。")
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
