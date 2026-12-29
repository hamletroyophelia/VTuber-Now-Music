import SwiftUI
import Foundation

struct DashboardView: View {
    @State private var app = Dashboard()
    private enum Launch: Int {
        case reading, heading, dock, navigation, calendar, filters, firstRows, ready
        func shows(_ section: Launch) -> Bool { rawValue >= section.rawValue }
    }
    @State private var launch = Launch.reading
    private var loaded: Bool { launch == .ready }
    @State private var progress = 0
    @State private var notice = ""
    @State private var syncing = false
    @State private var catalogueRevision = 0
    #if os(iOS)
    @State private var syncJob: Task<Void, Never>?
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var typeSize
    #endif
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }
    private var accent: Color { app.tab == .music || app.tab == .following ? palette.music : palette.now }
    private var accessible: Bool {
        #if os(iOS)
        return typeSize.isAccessibilitySize
        #else
        return false
        #endif
    }

    var body: some View {
        ZStack {
            palette.canvas.ignoresSafeArea()
            if launch != .reading {
                #if os(iOS)
                content
                #else
                // Keep the board state, but avoid painting the obscured list
                // behind the Cloud preview's full-screen sheet.
                if let route = app.route { overlay(route) } else { content }
                #endif
            } else {
                StartView(percent: progress)
            }
        }
        .task { await start() }
        #if os(iOS)
        .sheet(item: $app.route) { route in
            overlay(route).presentationDragIndicator(.visible)
        }
        .onChange(of: phase) { _, next in
            if next != .active { app.active.pause() }
        }
        .onDisappear { syncJob?.cancel() }
        #else
        .task(id: launch) { await nextRender(from: launch) }
        #endif
    }

    private var content: some View {
        GeometryReader { geo in
            #if os(iOS)
            let short = geo.size.height < 570 || accessible
            #else
            // A single scroller keeps the live list in place during a preview
            // rotation. The native app keeps controls pinned on tall screens.
            let short = true
            #endif
            let stacked = geo.size.width < 355 || accessible
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    header
                    if launch.shows(.navigation) && (app.tab == .now || app.tab == .music) {
                        PillPicker(labels: app.choices, selected: app.page, tint: accent) { app.select($0) }
                            .padding(.bottom, 4)
                    }
                    if app.isBoard && launch.shows(.calendar) {
                        BoardControls(state: $app.active, archive: app.archive, stacked: stacked,
                                      onlyCalendar: launch == .calendar)
                            .id(app.active.filter.metric.rawValue)
                    }
                    pageBody(stacked: stacked, short: short)
                }
                .frame(maxWidth: .infinity, alignment: .top)
                .scrollIf(short)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                if launch.shows(.dock) {
                    Dock(tab: app.tab) { app.jump($0) }
                }
            }
            .padding(.horizontal, geo.size.width < 380 ? 12 : 16)
            .frame(maxWidth: 720)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .allowsHitTesting(loaded && app.route == nil)
        .accessibilityHidden(!loaded || app.route != nil)
    }

    private var header: some View {
        HStack(spacing: 2) {
            Text(app.tab.title)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.68)
            Spacer(minLength: 3)
            Button { app.open(.sources) } label: {
                HStack(spacing: 5) {
                    if syncing { ProgressView().controlSize(.small) }
                    Text(syncing ? "更新中" : (app.archive.checked.isEmpty ? "历史快照" : "数据来源"))
                        .font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
                    Image(systemName: "info.circle").font(.subheadline)
                }
                .foregroundStyle(palette.secondary)
                .frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("历史记录与数据来源")
            if app.isBoard && app.active.board.frames.count > 1 {
                IconButton(icon: app.active.running ? "pause.fill" : "play.fill",
                           title: app.active.running ? "暂停回放" : (app.active.canResume ? "继续回放" : "回放排行榜"), color: accent, filled: true) {
                    if app.active.running { app.active.pause() } else { app.active.play() }
                }
                .padding(.leading, 4)
            }
        }
        .padding(.top, 7).padding(.bottom, 6).padding(.horizontal, 3)
    }

    @ViewBuilder private func pageBody(stacked: Bool, short: Bool) -> some View {
        if !launch.shows(.firstRows) {
            Text("正在整理榜单…").font(.footnote).foregroundStyle(palette.secondary)
                .frame(maxWidth: .infinity).padding(.vertical, 18)
        } else if app.isBoard {
            RankingList(state: $app.active, archive: app.archive, following: app.following, stacked: stacked,
                        firstPass: launch == .firstRows,
                        visit: visit, follow: follow)
                .frame(maxWidth: .infinity)
                .scrollIf(!short)
                .id(app.tab.rawValue + String(app.page) + app.active.filter.metric.rawValue + String(app.active.page))
        } else if app.tab == .now && app.members == 2 {
            CompareView(archive: app.archive, initial: app.now.filter.metric, position: $app.comparison, visit: visit)
                .scrollIf(!short)
        } else {
            Directory(tab: app.tab, archive: app.archive, following: app.following, position: $app.directory,
                      insideScroll: short, catalogueRevision: catalogueRevision, visit: visit, follow: follow)
                .id(app.tab.rawValue)
        }
    }

    private func overlay(_ route: Sheet) -> some View {
        ZStack {
            palette.canvas.ignoresSafeArea()
            switch route {
            case .profile(let artist, let metric):
                ArtistView(artist: artist, initial: metric, archive: app.archive,
                           followed: app.following.contains(artist.id), syncing: syncing, notice: notice,
                           follow: { follow(artist) }, refresh: { refresh(artist) }, close: dismiss)
            case .sources:
                SourcesView(archive: app.archive, metric: app.active.filter.metric,
                            notice: notice, syncing: syncing, refresh: { refresh(nil) }, restore: restore, close: dismiss)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func dismiss() { app.route = nil }

    private func visit(_ person: Artist, _ metric: Metric) {
        app.open(.profile(person, metric))
    }

    private func follow(_ artist: Artist) {
        app.toggleFollow(artist)
        #if os(iOS)
        UserDefaults.standard.set(app.following.sorted(), forKey: "followedChannels.v1")
        #endif
    }

    private func reportProgress(_ step: Int) {
        #if os(iOS)
        if progress != step { progress = step }
        #endif
    }

    private func start() async {
        guard !loaded else { return }
        do {
            // Populate value types off-screen. Publishing an entire dashboard
            // once keeps independent boards from invalidating one another's UI.
            var ready = Dashboard()
            #if os(iOS)
            var data = try await Library.bootstrap { percent in
                reportProgress(percent * 8 / 100 * 10)
            }
            let saved = UserDefaults.standard.stringArray(forKey: "followedChannels.v1") ?? []
            ready.following = Set(saved.filter { Library.byID[$0] != nil })
            let restored = await Repository.shared.restore()
            data.merge(restored.update)
            notice = restored.message
            #else
            // The preview shares a worker with layout. Decode in the same
            // cooperative batches without repainting a progress bar 11 times.
            let data = try await Library.bootstrap()
            #endif
            try Task.checkCancellation()
            ready.archive = data
            ready.now = Playback(Board(.now, data, Library.people))
            reportProgress(86)
            try await Task.sleep(nanoseconds: 16_000_000)
            ready.music = Playback(Board(.music, data, Library.people))
            reportProgress(93)
            try await Task.sleep(nanoseconds: 16_000_000)
            ready.followers = Playback(Board(.followers, data, Library.people))
            reportProgress(100)
            try await Task.sleep(nanoseconds: 16_000_000)
            app = ready
            #if os(iOS)
            launch = .ready
            #else
            launch = .heading
            #endif
        } catch { /* A cancelled window restarts its task on reappearance. */ }
    }

    #if !os(iOS)
    /// Wait for the preceding SwiftUI hierarchy to mount before scheduling
    /// the next one. Each row has its real ID and value from the start.
    private func nextRender(from phase: Launch) async {
        guard phase != .reading, let next = Launch(rawValue: phase.rawValue + 1) else { return }
        do {
            try await Task.sleep(nanoseconds: 320_000_000)
            guard !Task.isCancelled, phase == launch else { return }
            launch = next
        } catch { /* The window or phase changed. */ }
    }
    #endif

    private func restore(_ url: URL) {
        #if os(iOS)
        guard !syncing else { return }
        syncing = true
        notice = "正在合并历史记录…"
        syncJob = Task { @MainActor in
            let result = await Repository.shared.importHistory(url, existing: app.archive)
            if result.update.count > 0 {
                var data = app.archive
                data.merge(result.update)
                app.install(data)
            }
            notice = result.message
            syncing = false
            syncJob = nil
        }
        #endif
    }

    private func refresh(_ artist: Artist?) {
        #if os(iOS)
        if syncing {
            syncJob?.cancel()
            return
        }
        app.active.pause()
        syncing = true
        let metric = app.active.filter.metric
        let favorites = app.following
        notice = "正在读取公开记录…"
        syncJob = Task { @MainActor in
            let result = await Repository.shared.refresh(artist: artist, metric: metric, priority: favorites) { i, count in
                await MainActor.run { notice = "正在核对公开记录 · \(i) / \(count)" }
            }
            if !result.update.records.isEmpty || !result.update.catalogues.isEmpty {
                var next = app.archive
                next.merge(result.update)
                app.install(next)
                if !result.update.catalogues.isEmpty { catalogueRevision += 1 }
            }
            notice = result.message
            syncing = false
            syncJob = nil
        }
        #endif
    }
}
