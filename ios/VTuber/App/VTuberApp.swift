import SwiftUI

@main
struct VTuberApp: App {
    var body: some Scene {
        WindowGroup {
            #if os(iOS)
            DashboardView()
            #else
            PreviewLaunch()
            #endif
        }
    }
}

#if !os(iOS)
/// The single browser worker must be able to draw a first frame without
/// constructing a full dashboard. Prepare only the public guide here, then
/// transfer the initial value once. Subsequent state lives in DashboardView.
private struct PreviewLaunch: View {
    @Environment(\.colorScheme) private var scheme
    @State private var prepared: Dashboard?
    @State private var readingGuide = false

    var body: some View {
        if let prepared {
            DashboardView(preview: prepared)
        } else {
            ZStack {
                Palette(scheme).canvas.ignoresSafeArea()
                StartView(percent: 0, readingGuide: readingGuide)
            }.task {
                do {
                    try await Task.sleep(nanoseconds: 60_000_000)
                    let data = try await Library.bootstrap(.works)
                    try Task.checkCancellation()
                    // Expose the change of work to the viewer before the
                    // schedule is indexed and the first navigation is drawn.
                    readingGuide = true
                    try await Task.sleep(nanoseconds: 55_000_000)
                    var value = Dashboard()
                    value.archive = data
                    let guide = Bulletin.offline
                    try await Task.sleep(nanoseconds: 16_000_000)
                    value.installGuide(guide, archive: data)
                    try await Task.sleep(nanoseconds: 40_000_000)
                    try Task.checkCancellation()
                    prepared = value
                } catch { /* A dismissed window cancels its read. */ }
            }
        }
    }
}
#endif

struct StartView: View {
    let percent: Int
    var readingGuide = false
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
            Text(readingGuide ? "正在整理直播、烤肉和歌回…" : "正在读取节目与作品…")
                .font(.subheadline).foregroundStyle(palette.secondary)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct Dock: View {
    let tab: SectionTab
    let select: (SectionTab) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette(scheme)
        let tint = tab == .music || tab == .following ? palette.music : palette.now
        let activeInk = tab == .music || tab == .following ? palette.musicInk : tint
        HStack(spacing: 2) {
            ForEach(SectionTab.allCases) { entry in
                let active = entry == tab
                Button { select(entry) } label: {
                    VStack(spacing: 1) {
                        Image(systemName: entry.symbol)
                            .font(.system(size: 19, weight: .semibold))
                            .frame(height: 23)
                        Text(entry.rawValue)
                            .font(.system(.caption2, design: .rounded, weight: .semibold))
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(active ? activeInk : palette.secondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(active ? tint.opacity(0.10) : Color.clear, in: Capsule())
                    .animation(controlMotion(0.18, reduced: reduce), value: active)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(entry.rawValue)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(4)
        .background(palette.paper, in: Capsule())
        .shadow(color: .black.opacity(0.06), radius: 10, y: 2)
        .frame(maxWidth: 520).padding(.vertical, 4)
    }
}
