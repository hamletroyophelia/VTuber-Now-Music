# VTuber Now & Music · iPhone 与 iPad

[English](README.en.md) · [界面与验证记录](Documentation/Verification.md) · [原 Scripting 安装说明](../README.md#install)

打开 **Now** 看正在播什么、接下来谁开播，或者找带中文字幕的切片。切到 **Music** 找 MV、原创曲、翻唱、歌回和新发行。点节目进入详情，能看到出处、相关艺人和收藏入口。排行榜在两个频道的右上角。

| Now 首页 | 中文烤肉 | Music 精选 | 歌回现场 |
|:--:|:--:|:--:|:--:|
| <img src="Documentation/Images/home.png" width="200" alt="Now 直播、中文烤肉和预告"> | <img src="Documentation/Images/clips.png" width="200" alt="烤肉标题和字幕组署名"> | <img src="Documentation/Images/discover.png" width="200" alt="精选 MV、歌回和原创曲"> | <img src="Documentation/Images/singing.png" width="200" alt="歌回日期、标题和艺人"> |

以上是 Codex Cloud 运行 SwiftUI 的交互预览截图，使用有日期的公开元数据。预览显示应用自己的备用封面。iOS 17+ 原生工程版本为 0.1.0，设备端另有远程缩略图、系统跳转和本地保存。Apple 模拟器、真机和签名构建仍待验证。

## 找节目和音乐

- **Now** 可切换直播、预告、烤肉和往期节目。点[烤肉详情](Documentation/Images/clip-detail.png)分别查看译制视频、字幕组文章和可核实的原片。节目时间使用北京时间。直播标记对应页面上方注明的采集时间，实际状态和回放权限请看 YouTube。
- **Music** 的 MV 合并同一视频的艺人署名。点[合作作品](Documentation/Images/collaboration.png)可以进入每位艺人的主页，再看相关节目、作品和个人趋势。歌回提供整场节目的入口，发行条目指向[发行方页面](Documentation/Images/releases.png)。
- **[迷你栏](Documentation/Images/mini.png)** 在底部保留一条已选作品。在 MV、翻唱或[歌回详情](Documentation/Images/singing-detail.png)点「收至迷你栏」，切到 Now 后仍可点回作品页。点叉号只清除这一次选曲，稍后看不受影响。迷你栏不显示外部播放器的进度。
- **关注** 包含关注动态、稍后看和已关注成员。心形关注艺人，书签保存单条节目。两处频道共用这两份名单。
- **[在小屏上连着试一遍](Documentation/Verification.md#从直播到歌回)**。把直播、烤肉和歌回都存入「稍后看」，再从烤肉详情关注一位嘉宾。以后即使把这条烤肉移出收藏，也能在关注动态里找到这位嘉宾的节目。
- **搜索** 支持节目、歌名、艺人、别名和字幕组。试试输入 [`sora`](Documentation/Images/typed-search.png) 找ときのそら的节目。返回后会保留搜索词。另有艺人目录和按类别检索的作品列表。
- **用手机试预览**时，用创建预览的账号打开会话中的私密链接。选 Full window 可铺满可用区域。预览只显示目的地址，关注、收藏和选曲随 Reload app 重置。若首次打开提示响应超时，可点 Reload app 重试。[冷启动和完整流程记录](Documentation/Verification.md#云端预览复测)保留了中断和复测结果。预览服务依赖本次云端环境，仓库不保存私人地址。云端预览使用 WebAssembly 支持的 SwiftUI 子集，不提供可安装的 IPA。

## 从烤肉里的嘉宾找到下一场直播

打开 Now → 烤肉，点第一条索菲婭的切片。划过字幕组和原片链接，可以看到[四位参与者](Documentation/Images/clip-guests.png)。点百灯キョーコ旁边的爱心，再点她的名字看[相关节目](Documentation/Images/guest-shows.png)。她的直播预告和两条中文烤肉也会出现在[关注动态](Documentation/Images/guest-followed.png)。搜索[百灯响子](Documentation/Images/guest-search.png)、百燈響子或 Hyakuto Kyoko 都可以找到。快照里还没有她的榜单记录，照样能看节目、追更新。

[横屏](Documentation/Images/lead-812.png)时，标题和艺人显示在封面旁。高度较小时，[选曲栏和导航](Documentation/Images/wide-mini.png)并排。点迷你栏能回到刚才选好的作品。

## 节目来源与更新

内置节目单整理于 **北京时间 2026-12-29 22:10**，覆盖当时 7 场直播、16 场预告、17 场往期节目、20 条中文烤肉与 5 条官方发行。另有 451 个不同的视频，其中 163 支原创 MV、157 支翻唱、114 场歌回、17 支尚未明确分类的 MV。初始目录覆盖 77 个 Hololive 频道，包含已毕业的艺人及共享频道。

451 个视频中有 38 个合作作品。可用[内容核对工具](Tools/check_content.py)检查两端随包提供的节目、别名和艺人署名，执行步骤见[验证记录](Documentation/Verification.md)。

| 公开元数据 | 设备端更新规则 |
|---|---|
| [hololive 日程](https://schedule.hololive.tv/lives/hololive) 与 [VSTATS](https://www.vstats.jp/) | 每 5 分钟检查日程。只按相同视频 ID 补标题，仅使用官方显式标记判断当时是否在播 |
| [Holo Clips](https://holo-clips.com/feed/) | 每 30 分钟检查前两页。译制视频取自文章的媒体标识，只有正文标注原片且有一个明确候选才显示原片链接 |
| [CHART LOG 新作](https://vtuber.lunaety.com/new/) 与[歌回](https://vtuber.lunaety.com/singing/) | 每小时检查。只补充能确认艺人身份的作品。搜索、艺人主页和分类同步可见 |
| [hololive 官方发行](https://hololive.hololivepro.com/en/music/feed/) | 每 12 小时检查，保留发行方链接 |

在原生工程中，启动、回到前台和浏览内容期间会检查到期来源，也可手动刷新。各分类独立保存和更新，失败时保留已知内容及原采集时间。预览离线读取同一份初始选录。没有打包歌曲、视频、字幕、他人封面图或账号凭据。所有媒体均交给相应平台。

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

`Package.swift` 用于核心 XCTest，`VTuberUITests` 属于 Xcode 工程。新建云端预览时选 `ios/VTuber` 作为唯一应用目标，排除测试与工具目录。更多复现步骤和已运行的检查见[验收记录](Documentation/Verification.md)。

本项目为非官方开发版。来源数据、平台和艺人的权利归各自权利人。沿用仓库[第三方声明](../THIRD_PARTY_NOTICES.md)，未给原仓库增添授权条款。iOS 应用不链接第三方 Swift 包。原有脚本、Android、安装地址和历史 Release 保持原样。
