import SwiftUI

@main
struct VTuberApp: App {
    var body: some Scene {
        WindowGroup { DashboardView() }
    }
}

struct StartView: View {
    let percent: Int
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let palette = Palette(scheme)
        VStack(spacing: 16) {
            HStack(spacing: 4) {
                Text("VTuber Now").foregroundStyle(palette.now)
                Text("&").foregroundStyle(palette.secondary)
                Text("Music").foregroundStyle(palette.music)
            }
            .font(.system(.title2, design: .rounded, weight: .bold))
            #if os(iOS)
            ProgressView(value: Double(percent), total: 100)
                .tint(palette.now).frame(width: 178).accessibilityLabel("加载节目与作品")
            #endif
            Text("正在读取节目与作品…").font(.subheadline).foregroundStyle(palette.secondary)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct Dock: View {
    let tab: SectionTab
    let select: (SectionTab) -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette(scheme)
        let tint = tab == .music || tab == .following ? palette.music : palette.now
        HStack(spacing: 2) {
            ForEach(SectionTab.allCases) { entry in
                let active = entry == tab
                Button { select(entry) } label: {
                    VStack(spacing: 2) {
                        Image(systemName: entry.symbol)
                            .font(.system(size: 19, weight: .semibold))
                            .frame(height: 23)
                        Text(entry.rawValue)
                            .font(.system(.caption2, design: .rounded, weight: .semibold))
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(active ? tint : palette.secondary)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(active ? tint.opacity(0.10) : Color.clear, in: Capsule())
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(entry.rawValue)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(5)
        .background(palette.paper, in: Capsule())
        .shadow(color: .black.opacity(0.06), radius: 10, y: 2)
        .frame(maxWidth: 520).padding(.vertical, 5)
    }
}
