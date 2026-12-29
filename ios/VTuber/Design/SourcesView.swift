import SwiftUI
import Foundation

struct SourcesView: View {
    let archive: Archive
    let metric: Metric
    let notice: String
    let syncing: Bool
    let refresh: () -> Void
    let restore: (URL) -> Void
    let close: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette(scheme)
        VStack(spacing: 0) {
            SheetHeader(title: "历史记录与数据来源", close: close)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        #if os(iOS)
                        Text("Hololive · \(Library.people.count) 位").font(.headline)
                        Text("内置 \(Snapshot.through) 整理的历史快照。更新仅请求公开元数据，失败时保留已有记录。")
                        Text("当前榜单 · " + metric.label).bold()
                        Button(action: refresh) {
                            Text(syncing ? "停止更新" : "更新当前榜单")
                                .font(.headline).foregroundStyle(palette.accent(metric))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .panel(palette.accent(metric).opacity(0.09))
                        }.buttonStyle(.plain)
                        if !notice.isEmpty { Text(notice).font(.footnote) }
                        #else
                        Text("云端交互预览 · Hololive").font(.headline)
                        Text("这里是 \(Snapshot.through) 整理的真实历史快照。预览离线运行，使用姓名头像和作品选录。关注和稍后看仅在本次打开期间保留。")
                        #endif
                    }
                    .font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14).panel(palette.paper)
                    #if os(iOS)
                    ArchiveControls(archive: archive, busy: syncing, restore: restore)
                        .padding(14).panel(palette.paper)
                    #endif
                    VStack(alignment: .leading, spacing: 6) {
                        Text("节目与音乐").font(.headline)
                        Text("hololive 官方日程提供开播状态和时间。标题按视频 ID 匹配 VSTATS。中文烤肉来自 Holo Clips，详情单独标出翻译剪辑组与可核对的原直播。")
                        Text("MV、原创、翻唱和歌回选自 Chart Log，发行来自 hololive 官方音乐页。观看和收听通过原平台完成。")
                    }.font(.subheadline).frame(maxWidth: .infinity, alignment: .leading).padding(14).panel(palette.paper)
                    ForEach(Metric.allCases) { field in
                        let table = archive.table(field)
                        let last = table.values.compactMap { $0.keys.max() }.max()
                        let observed = last.map { day in table.values.filter { $0[day] != nil }.count } ?? 0
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(field.label).font(.headline).foregroundStyle(palette.accent(field))
                                Spacer()
                                Text(last.map(UTC.iso) ?? "暂无记录").font(.subheadline).monospacedDigit()
                            }
                            Text(field.source + " · 当期 \(observed) 位")
                                .font(.caption).foregroundStyle(palette.secondary)
                        }
                        .padding(14).panel(palette.paper)
                    }
                    VStack(alignment: .leading, spacing: 9) {
                        Text("如何读榜").font(.headline)
                        Text("日期以 UTC 为准。左右滑动日期逐期查看，右上角回放会略过部分稀疏日期。名次变化只比较两期都有记录的成员。")
                        Text("增量比较相隔 7 或 30 天的观测。若频道公布的 30 天增减与当日总量吻合，优先使用该报告。没有可比记录显示为「—」。")
                        Text("最新原创曲总量榜允许标明昨日数据。增量不沿用旧值。播放总量含合作曲，每位艺人按视频去重，不能用作品选录相加还原。")
                        Text("点榜单行展开趋势，拖动柱图查看日期。点图上方的数字，切换总量和相对图中首日的增减。")
                        Text("非官方应用，与各平台及艺人无隶属关系。节目、作品和统计信息来自公开页面，观看与收听请前往原平台。")
                            .foregroundStyle(palette.secondary)
                    }
                    .font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14).panel(palette.paper)
                }.padding(.bottom, 20)
            }
        }
        .padding(.horizontal, 16).frame(maxWidth: 700)
    }
}
