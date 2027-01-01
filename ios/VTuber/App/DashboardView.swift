import SwiftUI
import Foundation

#if os(iOS)
@MainActor
#endif
struct DashboardView: View {
    private enum Launch: Int {
        case reading, navigation, calendar, filters, firstRows, ready
        func shows(_ section: Launch) -> Bool { rawValue >= section.rawValue }
    }
    #if os(iOS)
    @State private var app = Dashboard()
    @State private var launch = Launch.reading
    #else
    @State private var app: Dashboard
    @State private var launch = Launch.navigation

    init(preview: Dashboard) {
        _app = State(initialValue: preview)
    }
    #endif
    private var loaded: Bool { launch == .ready }
    @State private var progress = 0
    @State private var notice = ""
    @State private var syncing = false
    @State private var catalogueRevision = 0
    private enum History { case deferred, board, profile, ready }
    @State private var history = History.deferred
    #if os(iOS)
    // The XCUITest launch option uses the bundled public guide and session
    // state without importing or writing the owner's settings or archive.
    private let isolatedGuide = ProcessInfo.processInfo.arguments.contains("-useBundledGuide")
    private let testLatest = ProcessInfo.processInfo.arguments.contains("-useLatestGuide")
    @State private var syncJob: Task<Void, Never>?
    @State private var feedJob: Task<Void, Never>?
    @State private var feedMessage = ""
    @State private var refreshing = false
    @State private var lastAttempt: Int64 = 0
    @State private var autoRefreshPaused = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
            if launch == .reading {
                StartView(percent: progress)
            } else if history == .board {
                Text("正在整理榜单…").foregroundStyle(palette.secondary)
            } else {
                #if os(iOS)
                content
                #else
                // Hold the scroll view while a program is open. Charts and
                // directory sheets are heavier and restore from their cursors.
                if !app.ranking && (app.tab == .now || app.tab == .music) {
                    content.opacity(app.route == nil ? 1 : 0)
                    if let route = app.route { overlay(route) }
                } else if let route = app.route {
                    overlay(route)
                } else {
                    content
                }
                #endif
            }
        }
        #if os(iOS)
        .task { await start() }
        #endif
        .task(id: history) { await loadHistory() }
        #if os(iOS)
        .sheet(item: $app.route) { route in
            overlay(route).presentationDragIndicator(.visible)
        }
        .onChange(of: phase) { _, next in
            if next != .active { app.active.pause() }
            else if loaded {
                autoRefreshPaused = false
                refreshFeed(force: false)
            }
        }
        .task(id: phase) {
            guard phase == .active, !isolatedGuide else { return }
            do {
                while !Task.isCancelled {
                    // Age a badge even when a detail is open, a request fails,
                    // or the last successful refresh was several hours ago.
                    try await Task.sleep(nanoseconds: 30_000_000_000)
                    guard loaded && phase == .active else { continue }
                    if app.ranking || app.route != nil {
                        app.clock = Int64(Date().timeIntervalSince1970)
                    } else {
                        refreshFeed(force: false)
                    }
                }
            } catch { /* Leaving the foreground cancels the timer. */ }
        }
        .onDisappear {
            syncJob?.cancel()
            feedJob?.cancel()
        }
        #else
        .task(id: launch) { await nextRender(from: launch) }
        #endif
    }

    // Search results can page independently. Resetting from page 2 while
    // typing must never replace the focused TextField or its insertion point.
    private var scrollIdentity: String {
        if app.ranking { return app.tab.rawValue + "board" + String(app.page) }
        let page = app.tab == .search ? 0 : app.browse.page
        let filter = app.tab == .following ? "" : app.browse.filter.rawValue
        return app.tab.rawValue + String(app.ranking) + filter
            + String(page) + String(app.browse.section)
    }

    private var content: some View {
        GeometryReader { geo in
            // Resizing for a keyboard must not move a focused field between
            // different scroll views. Keep one parent on every search surface.
            let textEntry = app.tab == .search || (app.tab == .following && app.browse.section == 2)
                || (app.ranking && app.page == 0)
            #if os(iOS)
            let short = textEntry || geo.size.height < 535 || accessible
            #else
            let short = textEntry || app.ranking || geo.size.height < 535
            #endif
            let margin: CGFloat = geo.size.width < 380 ? 12 : 15
            let usable = min(720, geo.size.width) - 2 * margin
            let stacked = geo.size.width < 355 || accessible
            // Use the space actually assigned to this window, including Split View.
            let wide = geo.size.width >= 520 && !accessible
            let compact = wide && geo.size.height < 460
            let artwork: CGFloat? = wide ? (compact ? min(178, usable * 0.35) : min(295, usable * 0.42)) : nil
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    header(compact: compact)
                    if launch != .navigation && !app.ranking && (app.tab == .now || app.tab == .music) {
                        ContentTabs(filters: app.tab == .now ? Guide.Filter.now : Guide.Filter.music,
                                    selection: app.browse.filter) { filter in
                            app.browse = BrowseState(filter: filter)
                        }
                        .padding(.bottom, 3)
                        #if os(iOS)
                        if !feedMessage.isEmpty {
                            HStack(spacing: 6) {
                                if refreshing { ProgressView().controlSize(.small) }
                                Text(feedMessage).font(.footnote).foregroundStyle(palette.secondary)
                                if !refreshing {
                                    Button { refreshFeed(force: true) } label: {
                                        Text("重试").font(.footnote.bold()).actionLabel()
                                    }.tint(accent)
                                }
                            }.padding(.bottom, 4)
                        }
                        #endif
                    }
                    if app.ranking && launch.shows(.calendar) {
                        PillPicker(labels: app.choices, selected: app.page, tint: accent) { index in
                            guard index != app.page else { return }
                            app.select(index)
                            stageBoard()
                        }
                            .padding(.bottom, 4)
                    }
                    if app.isBoard && launch.shows(.calendar) {
                        BoardControls(state: $app.active, archive: app.archive, stacked: stacked,
                                      onlyCalendar: launch == .calendar)
                            .id(app.active.filter.metric.rawValue)
                    }
                    pageBody(stacked: stacked, short: short, artwork: artwork, availableWidth: usable)
                        .scrollIf(!short && !app.ranking)
                        // A new category resets the results, keeping the
                        // pinned tab strip in place for its selection change.
                        .id(short ? "outer" : scrollIdentity)
                }
                .frame(maxWidth: .infinity, alignment: .top)
                .scrollIf(short)
                #if os(iOS)
                .scrollDismissesKeyboard(.interactively)
                .refreshGuideWhen(!app.ranking && !isolatedGuide && (app.tab == .now || app.tab == .music)) {
                    if !refreshing { refreshFeed(force: true) }
                    await feedJob?.value
                }
                #endif
                .id(short ? scrollIdentity : app.tab.rawValue + String(app.ranking))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                if compact && app.selectedWork != nil {
                    HStack(spacing: 8) {
                        mini
                        Dock(tab: app.tab) { app.jump($0) }
                            .frame(width: min(308, geo.size.width * 0.46))
                    }
                } else {
                    mini
                    Dock(tab: app.tab) { app.jump($0) }
                }
            }
            .padding(.horizontal, margin)
            #if os(iOS)
            .animation(transitionMotion(0.18, reduced: reduceMotion), value: app.selectedWork?.id)
            #endif
            .frame(maxWidth: 720)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .allowsHitTesting((loaded || launch == .navigation) && app.route == nil)
        .accessibilityHidden((!loaded && launch != .navigation) || app.route != nil)
    }

    @ViewBuilder private var mini: some View {
        if let selected = app.selectedWork {
            WorkBar(item: selected, open: {
                app.open(.program(selected))
            }, clear: { keep(nil) })
        }
    }

    @ViewBuilder private var subheading: some View {
        if app.tab == .now || app.tab == .music {
            let feed = app.guide.feed
            let date = feed.timestamp(for: app.browse.filter)
            let current = feed.isCurrent(app.browse.filter, at: app.clock)
            Text((current ? "更新 " : "快照 ") + Program.time(date) + " · 北京时间")
                .font(.caption).foregroundStyle(palette.secondary).lineLimit(accessible ? nil : 1).minimumScaleFactor(0.78)
        }
    }

    @ViewBuilder private func header(compact: Bool) -> some View {
        if app.ranking {
            boardHeader
        } else {
            let title = app.tab == .now ? "VTuber Now" : (app.tab == .music ? "新发现" : app.tab.title)
            VStack(alignment: .leading, spacing: 1) {
                if accessible {
                    Text(title).font(.title2.bold())
                    subheading
                }
                HStack(spacing: 6) {
                    if !accessible {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(title)
                                .font(.system(compact ? .title3 : (app.tab == .music ? .title : .title2), design: .rounded, weight: .bold))
                                .lineLimit(1).minimumScaleFactor(0.75)
                            if !compact { subheading }
                        }
                    }
                    if compact { subheading.padding(.leading, 6) }
                    Spacer(minLength: 1)
                    if app.tab == .now || app.tab == .music {
                        #if os(iOS)
                        IconButton(icon: refreshing ? "stop.fill" : "arrow.clockwise",
                                   title: refreshing ? "停止更新节目" : "刷新日程、烤肉、新曲和歌回",
                                   color: accent) {
                            if refreshing { feedJob?.cancel() } else { refreshFeed(force: true) }
                        }
                        #endif
                        Button(action: showChart) {
                            HStack(spacing: 5) {
                                Image(systemName: "chart.bar.fill").font(.subheadline)
                                Text("排行").font(.subheadline.weight(.semibold))
                            }.foregroundStyle(app.tab == .music ? palette.musicInk : accent).padding(.horizontal, 11)
                            .frame(minHeight: 34).background(accent.opacity(0.10), in: Capsule())
                            .frame(minHeight: 44).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel("打开" + app.tab.rawValue + "排行")
                    }
                }
            }
            .padding(.top, compact ? 0 : 5).padding(.horizontal, 3)
        }
    }

    private var boardHeader: some View {
        HStack(spacing: 2) {
            IconButton(icon: "chevron.left", title: "返回内容", color: accent, filled: true) { app.showChart(false) }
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

    @ViewBuilder private func pageBody(stacked: Bool, short: Bool, artwork: CGFloat?, availableWidth: CGFloat) -> some View {
        if launch == .navigation {
            Text("正在载入节目…").font(.footnote).foregroundStyle(palette.secondary)
                .frame(maxWidth: .infinity).frame(height: 176)
        } else if !app.ranking {
            DiscoverView(app: $app, catalogueRevision: catalogueRevision, artwork: artwork,
                         availableWidth: availableWidth, accessible: accessible,
                         visit: visit, follow: follow, chooseSong: chooseSong)
        } else if !launch.shows(.firstRows) {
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
            Directory(tab: app.tab, archive: app.archive, guide: app.guide, following: app.following, position: $app.directory,
                      insideScroll: short, catalogueRevision: catalogueRevision, visit: visit, follow: follow, chooseSong: chooseSong)
                .id(app.tab.rawValue)
        }
    }

    private func overlay(_ route: Sheet) -> some View {
        ZStack {
            palette.canvas.ignoresSafeArea()
            switch route {
            case .program(let original):
                GeometryReader { geo in
                    let item = app.openProgram ?? original
                    ProgramSheet(item: item, saved: app.bookmarks.contains { $0.id == item.id },
                                 airTime: app.airTime(item), selected: app.selectedWork?.id == item.id, following: app.following,
                                 wide: geo.size.width >= 520 && geo.size.height < 700 && !accessible,
                                 bookmark: { bookmark(item) }, keep: { keep(item) }, follow: follow, visit: visit, close: dismiss)
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                }
            case .profile(let artist, let metric):
                ArtistView(artist: artist, initial: metric, archive: app.archive,
                           requestHistory: history == .ready ? nil : requestHistory,
                           songs: app.guide.catalogue(for: artist.id, archive: app.archive),
                           programs: app.guide.all.filter { $0.artistIDs.contains(artist.id) && !$0.kind.isWork },
                           airTime: AirTime(observed: app.guide.feed.scheduleAt, now: app.clock),
                           showProgram: { app.open(.program($0)) }, chooseSong: chooseSong,
                           followed: app.following.contains(artist.id), syncing: syncing, notice: notice,
                           follow: { follow(artist) }, refresh: { refresh(artist) }, close: dismiss)
            case .sources:
                SourcesView(archive: app.archive, metric: app.active.filter.metric,
                            notice: notice, syncing: syncing, refresh: { refresh(nil) }, restore: restore, close: dismiss)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func dismiss() {
        app.route = nil
        stageBoard()
    }

    /// Only the single-worker preview removes the underlying page when a
    /// sheet opens. Restore the controls before mounting all the chart rows.
    private func stageBoard() {
        #if !os(iOS)
        if app.isBoard { launch = .calendar }
        #endif
    }

    private func visit(_ person: Artist, _ metric: Metric) {
        app.open(.profile(person, metric))
    }

    private func showChart() {
        if history != .ready {
            history = .board
            return
        }
        app.showChart(true)
        stageBoard()
    }

    private func requestHistory() {
        if history == .deferred { history = .profile }
    }

    /// Neither the guide nor artist catalogues need historical observations.
    /// Merge against the current archive in case a refresh finished meanwhile.
    private func loadHistory() async {
        let target = history
        guard target == .board || target == .profile else { return }
        do {
            let data = try await Library.bootstrap(.history)
            try Task.checkCancellation()
            guard target == history else { return }
            app.archive.addBundledHistory(data)
            history = .ready
            if target == .board {
                app.showChart(true)
                stageBoard()
            }
        } catch { /* Changing the target cancels the previous task. */ }
    }

    private func chooseSong(_ song: Song) {
        if let item = app.guide.works.first(where: { $0.key == song.id }) { keep(item) }
    }

    private func keep(_ item: Program?) {
        app.keepWork(item)
        if item != nil, app.route != nil { dismiss() }
        #if os(iOS)
        guard !isolatedGuide else { return }
        if let selected = app.selectedWork, let data = try? JSONEncoder().encode(selected) {
            UserDefaults.standard.set(data, forKey: "selectedWork.v1")
        } else {
            UserDefaults.standard.removeObject(forKey: "selectedWork.v1")
        }
        #endif
    }

    private func bookmark(_ item: Program) {
        app.toggleBookmark(item)
        #if os(iOS)
        if !isolatedGuide, let data = try? JSONEncoder().encode(app.bookmarks) {
            UserDefaults.standard.set(data, forKey: "watchLater.v1")
        }
        #endif
    }

    private func follow(_ artist: Artist) {
        app.toggleFollow(artist)
        #if os(iOS)
        if !isolatedGuide { UserDefaults.standard.set(app.following.sorted(), forKey: "followedChannels.v1") }
        #endif
    }

    #if os(iOS)
    private func reportProgress(_ step: Int) {
        if progress != step { progress = step }
    }

    private func start() async {
        guard launch == .reading else { return }
        do {
            // Populate value types off-screen. Publishing an entire dashboard
            // once keeps independent boards from invalidating one another's UI.
            var ready = app
            var data = try await Library.bootstrap(.works) { percent in
                reportProgress(percent * 8 / 100 * 10)
            }
            if !isolatedGuide {
                let defaults = UserDefaults.standard
                ready.restorePreferences(channels: defaults.stringArray(forKey: "followedChannels.v1") ?? [],
                                         queue: defaults.data(forKey: "watchLater.v1"),
                                         selected: defaults.data(forKey: "selectedWork.v1"))
                let restored = await Repository.shared.restore()
                data.restoreOverBundle(restored.update, now: Date().timeIntervalSince1970)
                notice = restored.message
            }
            try Task.checkCancellation()
            ready.archive = data
            let now = Int64(Date().timeIntervalSince1970)
            let feed: Bulletin
            if isolatedGuide { feed = testLatest ? .offline : .bundled }
            else { feed = await Repository.shared.restoreBulletin(at: now) }
            ready.clock = isolatedGuide ? nil : now
            let previousPins = ready.bookmarks
            let previousWork = ready.selectedWork
            ready.installGuide(feed, archive: data)
            reportProgress(100)
            try Task.checkCancellation()
            app = ready
            launch = .ready
            saveReconciledPins(previousPins, previousWork)
            refreshFeed(force: false)
        } catch { /* A cancelled window restarts its task on reappearance. */ }
    }

    #else
    /// Make the dock tappable before adding the filter buttons. Respect
    /// a tab switch made during launch. Charts have separate, heavier phases.
    private func nextRender(from phase: Launch) async {
        guard phase != .reading, let next = Launch(rawValue: phase.rawValue + 1) else { return }
        do {
            try await Task.sleep(nanoseconds: phase == .navigation ? 240_000_000 : 290_000_000)
            guard !Task.isCancelled, phase == launch else { return }
            launch = phase == .navigation ? .ready : next
        } catch { /* The window or phase changed. */ }
    }
    #endif

    #if os(iOS)
    @MainActor private func installUpdated(_ feed: Bulletin) {
        let previous = app.guide.feed
        guard feed != previous else { return }
        if feed.videos != previous.videos || feed.singing != previous.singing {
            catalogueRevision += 1
        }
        let bookmarks = app.bookmarks
        let selected = app.selectedWork
        app.installGuide(feed)
        saveReconciledPins(bookmarks, selected)
    }

    /// Keep a resolved premiere even when a later guide rolls it out of
    /// discovery. Run the same reconciliation on launch and after refresh.
    @MainActor private func saveReconciledPins(_ bookmarks: [Program], _ selected: Program?) {
        guard !isolatedGuide else { return }
        if bookmarks != app.bookmarks, let bytes = try? JSONEncoder().encode(app.bookmarks) {
            UserDefaults.standard.set(bytes, forKey: "watchLater.v1")
        }
        if selected != app.selectedWork, let work = app.selectedWork, let bytes = try? JSONEncoder().encode(work) {
            UserDefaults.standard.set(bytes, forKey: "selectedWork.v1")
        }
    }

    @MainActor private func refreshFeed(force: Bool) {
        guard !isolatedGuide else { return }
        let now = Int64(Date().timeIntervalSince1970)
        app.clock = now
        guard !refreshing else { return }
        if !force {
            guard !autoRefreshPaused, GuideRefresh.needsUpdate(app.guide.feed, at: now) else { return }
            if now >= lastAttempt && now - lastAttempt < 60 { return }
        }
        lastAttempt = now
        refreshing = true
        feedMessage = force ? "正在更新日程、烤肉与音乐…" : ""
        feedJob = Task { @MainActor in
            let result = await Repository.shared.refreshGuide(force: force) { feed in
                await MainActor.run { installUpdated(feed) }
            }
            installUpdated(result.feed)
            autoRefreshPaused = result.interrupted
            app.clock = Int64(Date().timeIntervalSince1970)
            feedMessage = result.updated == 0 && result.failures.isEmpty && !result.interrupted ? "" : result.message
            refreshing = false
            feedJob = nil
        }
    }
    #endif

    private func restore(_ url: URL) {
        #if os(iOS)
        guard !syncing, !isolatedGuide else { return }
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
        guard !isolatedGuide else { return }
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

#if os(iOS)
private extension View {
    @ViewBuilder func refreshGuideWhen(_ enabled: Bool, perform: @escaping @MainActor () async -> Void) -> some View {
        if enabled {
            refreshable { await perform() }
        } else {
            self
        }
    }
}
#endif
