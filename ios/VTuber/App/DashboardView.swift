import SwiftUI
import Foundation

struct DashboardView: View {
    @State private var app = Dashboard()
    private enum Launch: Int {
        case reading, heading, dock, calendar, filters, firstRows, ready
        func shows(_ section: Launch) -> Bool { rawValue >= section.rawValue }
    }
    @State private var launch = Launch.reading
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
    @State private var syncJob: Task<Void, Never>?
    @State private var feedJob: Task<Void, Never>?
    @State private var feedMessage = ""
    @State private var refreshing = false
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
                // Keep the board state, but avoid painting the obscured list
                // behind the Cloud preview's full-screen sheet.
                if let route = app.route { overlay(route) } else { content }
                #endif
            }
        }
        .task { await start() }
        .task(id: history) { await loadHistory() }
        #if os(iOS)
        .sheet(item: $app.route) { route in
            overlay(route).presentationDragIndicator(.visible)
        }
        .onChange(of: phase) { _, next in
            if next != .active { app.active.pause() }
            else if loaded { refreshFeed(force: false) }
        }
        .task(id: phase) {
            guard phase == .active else { return }
            do {
                while !Task.isCancelled {
                    try await Task.sleep(nanoseconds: UInt64(GuideRefresh.scheduleTTL) * 1_000_000_000)
                    if loaded && phase == .active && !app.ranking && app.route == nil {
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
        let page = app.tab == .search ? 0 : app.browse.page
        return app.tab.rawValue + String(app.ranking) + app.browse.filter.rawValue
            + String(page) + String(app.browse.section)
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
            // Use the space actually assigned to this window, including Split View.
            let wide = geo.size.width >= 520 && !accessible
            let compact = wide && geo.size.height < 460
            let artwork: CGFloat? = wide ? (compact ? 168 : min(288, geo.size.width * 0.40)) : nil
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    header(compact: compact)
                    #if os(iOS)
                    if !app.ranking && !feedMessage.isEmpty && (app.tab == .now || app.tab == .music) {
                        Text(feedMessage).font(.footnote).foregroundStyle(palette.secondary).padding(.vertical, 4)
                    }
                    #endif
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
                    pageBody(stacked: stacked, short: short, artwork: artwork)
                }
                .frame(maxWidth: .infinity, alignment: .top)
                .scrollIf(short || !app.ranking)
                .id(scrollIdentity)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                if launch.shows(.dock) {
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
            }
            .padding(.horizontal, geo.size.width < 380 ? 12 : 16)
            .frame(maxWidth: 720)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .allowsHitTesting(loaded && app.route == nil)
        .accessibilityHidden(!loaded || app.route != nil)
    }

    @ViewBuilder private var mini: some View {
        if let selected = app.selectedWork {
            WorkBar(item: selected, open: {
                let latest = app.guide.works.first { $0.id == selected.id }
                app.open(.program(latest ?? selected))
            }, clear: { keep(nil) })
        }
    }

    @ViewBuilder private var subheading: some View {
        if app.tab == .now {
            let stamp = app.browse.filter == .clip ? app.guide.feed.clipsAt : app.guide.feed.scheduleAt
            Text("快照 " + Program.time(stamp) + " · 北京时间")
                .font(.caption).foregroundStyle(palette.secondary).lineLimit(1).minimumScaleFactor(0.78)
        } else if app.tab == .music {
            Text("VTuber Music  ·  作品选录").font(.caption).foregroundStyle(palette.secondary)
        }
    }

    @ViewBuilder private func header(compact: Bool) -> some View {
        if app.ranking {
            boardHeader
        } else {
            let title = app.tab == .now ? "VTuber Now" : (app.tab == .music ? "新发现" : app.tab.title)
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(compact ? .title3 : .largeTitle, design: .rounded, weight: .bold))
                        .lineLimit(1).minimumScaleFactor(0.65)
                    if !compact { subheading }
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
                        }.foregroundStyle(accent).padding(.horizontal, 11)
                        .frame(minHeight: 34).background(accent.opacity(0.10), in: Capsule())
                        .frame(minHeight: 44).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("打开" + app.tab.rawValue + "排行")
                }
            }
            .padding(.top, compact ? 0 : 9).padding(.bottom, compact ? 0 : 6).padding(.horizontal, 3)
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

    @ViewBuilder private func pageBody(stacked: Bool, short: Bool, artwork: CGFloat?) -> some View {
        if !app.ranking {
            DiscoverView(app: $app, ready: loaded, catalogueRevision: catalogueRevision, artwork: artwork,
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
            case .program(let item):
                GeometryReader { geo in
                    ProgramSheet(item: item, saved: app.bookmarks.contains { $0.id == item.id }, following: app.following,
                                 wide: geo.size.width >= 520 && geo.size.height < 700 && !accessible,
                                 bookmark: { bookmark(item) }, keep: { keep(item) }, follow: follow, visit: visit, close: dismiss)
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                }
            case .profile(let artist, let metric):
                ArtistView(artist: artist, initial: metric, archive: app.archive,
                           requestHistory: history == .ready ? nil : requestHistory,
                           songs: app.guide.catalogue(for: artist.id, archive: app.archive),
                           programs: app.guide.all.filter { $0.artistIDs.contains(artist.id) && !$0.kind.isWork },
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
            var data = try await Library.bootstrap(.works) { percent in
                reportProgress(percent * 8 / 100 * 10)
            }
            if !isolatedGuide {
                let saved = UserDefaults.standard.stringArray(forKey: "followedChannels.v1") ?? []
                ready.following = Set(saved.filter { Library.byID[$0] != nil })
                if let local = UserDefaults.standard.data(forKey: "watchLater.v1"),
                   let items = try? JSONDecoder().decode([Program].self, from: local) {
                    ready.bookmarks = Program.unique(items.filter(\.valid).map { $0.restoringCredits() })
                }
                if let local = UserDefaults.standard.data(forKey: "selectedWork.v1"),
                   let item = try? JSONDecoder().decode(Program.self, from: local) {
                    ready.keepWork(item)
                }
                let restored = await Repository.shared.restore()
                data.restoreOverBundle(restored.update, now: Date().timeIntervalSince1970)
                notice = restored.message
            }
            #else
            // The preview shares a worker with layout. Decode in the same
            // cooperative batches without repainting a progress bar 11 times.
            try await Task.sleep(nanoseconds: 80_000_000)
            let data = try await Library.bootstrap(.works)
            #endif
            try Task.checkCancellation()
            ready.archive = data
            #if os(iOS)
            let feed = isolatedGuide
                ? Bulletin.bundled : await Repository.shared.restoreBulletin(at: Int64(Date().timeIntervalSince1970))
            ready.guide.load(feed, archive: data)
            #else
            let feed = Bulletin.bundled
            try await Task.sleep(nanoseconds: 24_000_000)
            ready.guide.load(feed, archive: data)
            #endif
            reportProgress(100)
            try await Task.sleep(nanoseconds: 16_000_000)
            app = ready
            #if os(iOS)
            launch = .ready
            refreshFeed(force: false)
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
            launch = phase == .dock ? .ready : next
        } catch { /* The window or phase changed. */ }
    }
    #endif

    #if os(iOS)
    private func refreshFeed(force: Bool) {
        guard !refreshing, !isolatedGuide else { return }
        refreshing = true
        feedMessage = "正在更新日程、烤肉与音乐…"
        let previous = app.guide.feed
        feedJob = Task { @MainActor in
            let result = await Repository.shared.refreshGuide(from: previous, force: force)
            if result.updated != 0 {
                if result.feed.videosAt != previous.videosAt || result.feed.singingAt != previous.singingAt {
                    catalogueRevision += 1
                }
                app.guide.load(result.feed)
            }
            feedMessage = Task.isCancelled ? "已停止更新，保留现有内容。" :
                (result.updated == 0 && result.failures.isEmpty && !force ? "" : result.message)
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
