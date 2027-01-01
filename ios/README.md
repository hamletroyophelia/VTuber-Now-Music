# VTuber Now & Music · iPhone 与 iPad

[English](README.en.md) · [界面与验证记录](Documentation/Verification.md) · [原 Scripting 安装说明](../README.md#install)

打开 **Now** 看正在播什么、接下来谁开播，或者找带中文字幕的切片。切到 **Music** 找 MV、原创曲、翻唱、歌回和新发行。点节目进入详情，能看到出处、相关艺人和收藏入口。排行榜在两个频道的右上角。

| Now 首页 | 中文烤肉 | Music 精选 | 歌回现场 |
|:--:|:--:|:--:|:--:|
| <img src="Documentation/Images/home.png" width="200" alt="Now 直播、中文烤肉和预告"> | <img src="Documentation/Images/clips.png" width="200" alt="烤肉标题和字幕组署名"> | <img src="Documentation/Images/discover.png" width="200" alt="精选 MV、歌回和原创曲"> | <img src="Documentation/Images/singing.png" width="200" alt="歌回日期、标题和艺人"> |

以上是 Codex Cloud 运行 SwiftUI 的交互预览截图，使用有日期的公开元数据。预览显示应用自己的备用封面。iOS 17+ 原生工程版本为 0.1.1，设备端另有远程缩略图、系统跳转和本地保存。Apple 模拟器、真机和签名构建仍待验证。

## 找节目和音乐

- **Now** 先显示已关注成员在播的节目，再看他们的预告。点单人节目旁的爱心就能关注。进入「直播」，横滑[头像栏](Documentation/Images/live-rail.png)，点头像打开成员主页。从[烤肉详情](Documentation/Images/clip-detail.png)可查看译制组、出处和已核实的原片。
- **Music** 在「新发现」左右滑动新作，点作品看演唱者和官方入口。下方按歌回、原创、翻唱和发行整理。[合作作品](Documentation/Images/collaboration.png)只出现一次，点署名可看每位艺人的节目、作品和个人趋势。
- **[迷你栏](Documentation/Images/mini.png)** 在底部保留一条已选作品。在 MV、翻唱或[歌回详情](Documentation/Images/singing-detail.png)点「收至迷你栏」，切到 Now 后仍可点回作品页。点叉号只清除这一次选曲，稍后看不受影响。迷你栏不显示外部播放器的进度。
- **关注** 里的[关注动态](Documentation/Images/following-all.png)能按直播、预告、烤肉、MV、歌回、往期和发行筛选。有相关内容时才出现对应分类。点心形关注成员，点书签收藏单条节目。两个频道共用这两份名单。
- **[在小屏上连着试一遍](Documentation/Verification.md#从直播到歌回)**。把直播、烤肉和歌回都存入「稍后看」，再从烤肉详情关注一位嘉宾。以后即使把这条烤肉移出收藏，也能在关注动态里找到这位嘉宾的节目。
- **搜索** 支持节目、歌名、艺人、别名和字幕组。试试输入 [`sora`](Documentation/Images/typed-search.png) 找ときのそら的节目。姓名和英文名中的独立词优先，其他包含相同字母的结果仍可见。也可以粘贴区分大小写的完整视频 ID。返回后会保留搜索词。另有艺人目录和按类别检索的作品列表。
- **用手机试预览**时，用创建预览的账号打开会话中的私密链接。选 Full window 可铺满可用区域。预览只显示目的地址，关注、收藏和选曲随 Reload app 重置。若首次打开提示响应超时，可点 Reload app 重试。[冷启动和完整流程记录](Documentation/Verification.md#云端预览复测)保留了中断和复测结果。预览服务依赖本次云端环境，仓库不保存私人地址。云端预览使用 WebAssembly 支持的 SwiftUI 子集，不提供可安装的 IPA。

## 从烤肉里的嘉宾找到下一场直播

在「搜索」输入「索菲婭」，或在 Now → 烤肉的云端预览翻到第 5 页。打开宵夜烤肉鋪的那条切片，划过译制组和原片链接，查看[四位参与者](Documentation/Images/clip-guests.png)。点百灯キョーコ旁的爱心，再点名字看[相关节目](Documentation/Images/guest-shows.png)。她的「ホロドリ」预告和两条中文烤肉都会出现在[关注动态](Documentation/Images/guest-followed.png)。也可以搜[百灯响子](Documentation/Images/guest-search.png)、百燈響子或 Hyakuto Kyoko。她没有榜单记录，照样可以关注。

[横屏](Documentation/Images/lead-812.png)时，标题和艺人显示在封面旁。高度较小时，[选曲栏和导航](Documentation/Images/wide-mini.png)并排。点迷你栏能回到刚才选好的作品。

## 节目来源与更新

**北京时间 2027-01-01 09:14** 采集的日程标记了当时 9 场直播、29 场预告和 8 场可确认标题的往期节目。另有 20 条新烤肉、5 条官方发行、10 支 MV 与 23 场歌回。加上此前核实的往期内容后，离线可浏览 25 场往期节目、40 条烤肉与 460 个音乐视频，其中 163 支原创、160 支翻唱、120 场歌回、17 支分类待确认的 MV。一场歌回同时属于往期节目，综合结果按视频 ID 去重，共 567 条。

原有的 2026-12-29 选录仍保留 77 个频道、451 个视频和 38 个合作作品。可用[内容核对工具](Tools/check_content.py)检查这份跨平台基线的节目、别名和署名。本次新增的 iOS 节目另做[公开来源回放](Documentation/PublicGuide.md)。

| 公开元数据 | 设备端更新规则 |
|---|---|
| [hololive 日程](https://schedule.hololive.tv/lives/hololive) 与 [VSTATS](https://www.vstats.jp/) | 每 5 分钟检查日程。只按相同视频 ID 补标题，仅使用官方显式标记判断当时是否在播 |
| [Holo Clips](https://holo-clips.com/feed/) | 每 30 分钟检查前两页。译制视频取自文章的媒体标识，只有正文标注原片且有一个明确候选才显示原片链接 |
| [CHART LOG 新作](https://vtuber.lunaety.com/new/) 与[歌回](https://vtuber.lunaety.com/singing/) | 每小时检查。只补充能确认艺人身份的作品。搜索、艺人主页和分类同步可见 |
| [hololive 官方发行](https://hololive.hololivepro.com/en/music/feed/) | 每 12 小时检查，保留发行方链接 |

原生应用会在启动、回到前台和浏览期间检查到期来源，也可点刷新或下拉更新。日程、烤肉、官方发行、MV 和歌回独立保存。更新成功的栏目先显示，失败或停止的栏目保留原内容和时间。直播只认官方在播标记，日程满 5 分钟即回到「采集时在播」。过了预告时间不会自动变成直播。云端预览始终标明快照，当前状态和回放权限请看 YouTube。

已经收藏的首播预告在日程中消失后，若 Music 出现了相同视频 ID 的正式作品，「稍后看」就会更新为该作品。标题相似的其他视频不会替换收藏。若同一视频仍在往期日程与歌回目录中，两处各自保留原有日期，综合搜索只返回一条。

例如，关注鷹嶺ルイ并收藏她的新年直播。她当天再次开播后，原收藏仍指向早上那场，标记更新为「往期节目」。从首页则可以进入她的新直播。[两次公开日程的刷新测试](Documentation/Verification.md#同一频道换场)记录了这个过程。

## 查看榜单和个人趋势

节目和作品可以先打开。首次选择「排行」或艺人页的「个人趋势」时，才会读取随包提供的历史观测。返回内容页会保留之前的分类和选曲。首次载入历史也会保留本机已有的同日修正。

1. 在 **Now → 排行 → 增长** 选择视频播放数或订阅数。日期两侧可前后翻期，左右滑动可逐期查看。点日期展开横向记录条，选择某天或回到「最新」。右上角按钮按日期回放，暂停后可以继续。
2. 点榜单行展开个人趋势。拖动柱图定位观测日，点图上方的大数字切换总量和相对首日的增减。**榜单增量**按相隔 7 或 30 天计算，**图中增减**相对图内首个观测日，两者的起点可能不同。
3. 打开 **成员主页** 或 **艺人主页**，在「个人趋势」里切换 Now 和 Music，同一个人的每项统计独立显示日期和可用性。心形按钮在两处共享关注。**趋势对比**只使用双方都有记录的日期。
4. 在 **Music → 排行 → 音乐榜** 切换每月听众与原创曲播放数。「关注者」是 Spotify 关注者，与底栏「关注」里的个人名单分开。艺人主页与搜索支持原创曲、翻唱、歌回和全部。作品选录仅含标题等元数据。
5. 从排行页点右上角「历史快照」或「数据来源」查看各指标的最近日期和覆盖人数。iOS 应用可在此更新当前榜单，或在个人主页更新该成员。更新需要网络，手动启动，可中途停止。

<details>
<summary>展开查看排行指标、历史范围和缺测处理规则</summary>


内置快照整理于 **2026-12-29 UTC**。按频道、指标、日期去重后共有 **11,164** 个观测值和 **503** 条艺人作品选录。合作曲可以出现在多个人的主页，跨艺人搜索按视频 ID 去重。各来源的采样频率不同。

| 指标 | 来源 | 观测数 | 首日至最近日 | 最近一期覆盖 |
|---|---|---:|---|---:|
| 订阅数 | [DigitalCreators](https://digitalcreators.jp/) | 2,569 | 11-24 至 12-29 | 56 |
| 频道视频播放数 | DigitalCreators | 2,569 | 11-24 至 12-29 | 56 |
| 每月听众 | [Hololive Spotify Stats](https://kunesj.github.io/holo-spotify-stats/stats.json) | 2,920 | 09-01 至 12-27 | 73 |
| Spotify 关注者 | 同上 | 2,920 | 09-01 至 12-27 | 73 |
| 原创曲播放数 | [VTUBER CHART LOG](https://vtuber.lunaety.com/v/) | 186 | 12-26、12-27、12-29 | 62 |

- 名单沿用[已核对的身份索引](../android/core/data/README.md)，以 YouTube 频道 ID 连接两个模块。按 Spotify ID 对应听众，按艺人路径和频道链接核对原创曲。没有对应项时保留空值。成员色参考 [Now 应援色](../scripts/vtuber-now/oshi.ts)。
- 仅在两个观测日都有值时计算差值。Now 30 天榜优先采用与公布时总量配对的月报。真实零值保留，缺失值显示「—」。唯一的待更新例外是最新原创曲**总量**榜，可明确标记昨天的总量。原创曲增量没有 30 天配对时会提示「暂无 30 天增量」。
- 两期都有记录的成员才参与名次变化计算。自动回放按原脚本规则取最多 31 帧，间隔约 850 毫秒，略过稀疏日期。如果最新一期只有少量数据，初次打开会优先显示覆盖较多的一期。可点日期后选「最新」。手动浏览保留符合当前指标的全部日期。采样日的播放总量若有回落，趋势图会标注并保留来源原值。静态榜条相对当期最大值缩放，回放使用统一尺度。
- 原创曲按完整分页的精确计数汇总，含合作，在每位艺人内按视频去重。歌回、翻唱和缩略计数均不加入原创总量。不能把精选作品行相加当成总量。
- 原脚本参照 [Now 排行](../scripts/vtuber-now/ranking.tsx)、[频道历史](../scripts/vtuber-now/channelHistory.ts)、[Now 柱图](../scripts/vtuber-now/trend.tsx)、[Music 排行](../scripts/vtuber-music/ranking.tsx)、[艺人映射](../scripts/vtuber-music/musicRank.tsx)、[Music 历史](../scripts/vtuber-music/musicTrend.tsx)和 [Music 柱图](../scripts/vtuber-music/trend.tsx)。

</details>

## 云端和设备

| 功能 | 云端 SwiftUI 预览 | iOS 工程 |
|---|---|---|
| 数据、排序、历史、榜单回放、趋势和搜索 | 同源 Swift 与日期快照 | 同源 Swift 与日期快照 |
| 展示方式 | 首页各栏目先显示一条，点「查看全部」后每页 5 条。姓名头像、全屏详情、逐帧更新，横竖屏共用一个滚动区域 | 首页烤肉和歌回各显示至多两条，其余栏目各一条。延迟加载列表、官方头像和姓名占位、系统面板、原生动画，高屏固定榜单控件 |
| 关注和更新 | 当前预览会话，重新载入会重置 | UserDefaults 保存关注、稍后看和当前选曲，节目缓存与统计历史分开写入应用支持目录 |
| 公开链接和备份 | 离线说明 | 官方跳转，系统文件选择器导入导出 |
| 辅助功能 | 可调整预览尺寸并检查控件语义 | 另有动态字体、VoiceOver 调整柱图、减少动态效果，待实机验证 |

当前页面的搜索词、作品分类、对比对象和日期在返回时保留，仅存于会话中。设备端的历史更新只请求公开页面静态元数据或 JSON，不执行站点代码。默认对频道历史与完整作品目录缓存 12 小时，对 Spotify 数据缓存 24 小时。部分字段缺失时单独合并可用字段。遇到限流或限制时停止该来源的本轮请求，保留已有记录。页面结构变化可能使更新不可用。头像来自[官方艺人页](https://hololive.hololivepro.com/en/talents/)。应用不索取账号、密钥或播放权限，不抓取音频，不提供应用内播放器。

**历史备份**位于设备端的数据来源页。导出仅包含统计序列，导入只补缺或补充同值缺失的月报。支持本应用 JSON 和[原脚本的部分历史键](Documentation/History.md)。应用无法直接读取 Scripting 的沙盒。

## 本地工程和测试

在 Mac 上用 Xcode 15 或更高版本打开 `ios/VTuber.xcodeproj`，选择共享的 `VTuber` 方案。目标覆盖 iPhone 与 iPad。设备签名须配置自己的团队并确认 `dev.roy.vtuber` 可用，仓库中不含签名凭据。通过云端预览试用无需本地 Xcode。

从仓库根目录运行以下命令。最后一条要替换为本机模拟器的 UDID。

```sh
swift test --package-path ios
xcodebuild -project ios/VTuber.xcodeproj -scheme VTuber \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcrun simctl list devices available
xcodebuild -project ios/VTuber.xcodeproj -scheme VTuber \
  -destination 'platform=iOS Simulator,id=<UDID>' test
```

`Package.swift` 用于核心 XCTest。[Linux 上独立复测](Documentation/Verification.md#linux-xctest)时，四个时区下的 Debug、Release 均通过，涵盖日期、播出状态、来源、缓存与历史。`VTuberUITests` 属于 Xcode 工程。新建云端预览时选 `ios/VTuber` 作为唯一应用目标，排除测试与工具目录。更多复现步骤和已运行的检查见[验收记录](Documentation/Verification.md)。

在 Apple 模拟器上复验时，可在 Xcode 测试导航器单独运行 `testWatchLaterFromLiveToKaraoke`。它使用 1 月 1 日的节目单，在同一会话里收藏直播、中文烤肉和歌回，移除烤肉，再清空选曲。五张应用窗口截图随测试结果保留，涵盖两张首页、切回烤肉、三项收藏和清空后的状态。该测试不读写个人的关注与收藏，尚未在 Apple 设备或模拟器上运行。

本项目为非官方开发版。来源数据、平台和艺人的权利归各自权利人。沿用仓库[第三方声明](../THIRD_PARTY_NOTICES.md)，未给原仓库增添授权条款。iOS 应用不链接第三方 Swift 包。原有脚本、Android、安装地址和历史 Release 保持原样。
