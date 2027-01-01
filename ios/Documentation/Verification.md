# iOS 0.1.1 · 节目与音乐验收

[中文使用说明](../README.md) · [English](../README.en.md) · [Scripting 依据](ScriptingRegistry.md) · [公开元数据](PublicGuide.md) · [0.1.0 原验收记录](0.1.0/Verification.md)

**运行环境**为 Codex Cloud 的 SwiftUI 交互预览。下图由 Linux 上的 Chromium 和 WebKit 直接截取。应用、筛选、选曲、排行和趋势由同一份 Swift 源码运行，目标是 WebAssembly。封面采用应用内置的姓名与类别占位图。没有在 Linux 上运行 Apple 模拟器、iOS 真机或 Scripting 宿主。

**验收摘要**　两种引擎均完成[从直播到歌回](#从直播到歌回)的连续操作。WebKit 冷启动进入详情首次通过 26/30，4 次中断各重载一次恢复。重启浏览器的对照组，新旧版均为 8/10。预览偶发中断仍未解决。详见[首轮和重试数据](#云端预览复测)。

[同一频道换场与缓存](#同一频道换场) · [全部运行截图](Screenshots.md) · [构建和校验记录](CheckOutput.txt) · [Apple 平台待验](#apple-平台待验)

| Now 0.1.0 | Now 0.1.1 | Music 0.1.0 | Music 0.1.1 |
|:--:|:--:|:--:|:--:|
| [<img src="0.1.0/Images/home.png" width="186" alt="上一版直播首页">](0.1.0/Images/home.png) | [<img src="Images/home.png" width="186" alt="直播、烤肉与预告">](Images/home.png) | [<img src="0.1.0/Images/discover.png" width="186" alt="上一版新发现">](0.1.0/Images/discover.png) | [<img src="Images/discover.png" width="186" alt="新作、歌回、原创与翻唱">](Images/discover.png) |

旧图采集的是 12 月 29 日的节目，新图是 1 月 1 日的节目。Now 缩短了标题区，封面标记播出状态，心形按钮直接关注。Music 的曲名只显示一次，右侧露出下一张推荐卡，提示可以横滑。

## 与原版对照

对照 [Now 2.1.0 和 Music 3.1.0 的手机界面及源码](ScriptingRegistry.md)，随后查看分支更新前的[直播](0.1.0/Images/home.png)、[新发现](0.1.0/Images/discover.png)、[横屏选曲](0.1.0/Images/wide-mini.png)和[我的关注](0.1.0/Images/guest-followed.png)。页面保留 Now 蓝、Music 红、圆角列表和底栏。用「排行」进入数据视图。

| 在哪看 | 这次改动 | 可点开的运行画面 |
|---|---|---|
| 首页和直播 | 封面角标区分最新标记与历史采集。标题和署名分层。节目末尾的重复频道署名只在列表上省略，详情和辅助标签保留原文。单人卡片里的心形单独响应。先显示所关注成员的直播，其次显示他们的预告 | [直播成员横栏](Images/live-rail.png) · [预告优先](Images/priority-upcoming.png) · [直播优先](Images/priority-live.png) · [成员主页](Images/rail-member.png) |
| 烤肉 | 标明译制组、参与者和出处。原片需有来源说明及唯一视频 ID | [中文烤肉](Images/clips.png) · [新切片](Images/clip-latest.png) · [有原片的切片](Images/clip-detail.png) · [四位参与者](Images/clip-guests.png) |
| 新发现 | 横滑查看三项新作，方形封面与作品名并列。歌回、原创、翻唱和发行各有完整列表 | [横滑后](Images/scroll-music.png) · [原创](Images/original-mv.png) · [翻唱](Images/covers.png) · [四人合作](Images/collaboration.png) · [发行](Images/releases.png) |
| 关注 | 按已关注成员的内容显示可选分类。切到其他频道后返回，仍能找到刚才的歌回和选曲 | [全部](Images/following-all.png) · [只看歌回](Images/following-songs.png) · [当前分类已空](Images/following-no-live.png) |
| 搜索 | 第二页逐字键入 `sora` 会回到第一页。优先列出艺人全名和英文名中的完整词。关闭详情保留输入。直播、切片、MV、歌会回、回放、原创曲和翻唱都有分类检索 | [按艺人](Images/typed-search.png) · [按译制组](Images/program-search.png) · [没有匹配项](Images/empty-search.png) · [同一回放只出现一次](Images/singing-replay.png) |

<a id="从直播到歌回"></a>
## 从直播到歌回

整个流程在一个预览会话中连续完成，经过八页烤肉中的第 5 页。打开图可查看原图。

| 第一步 | 回到烤肉 | 三条稍后看 | 清空选曲后 |
|:--:|:--:|:--:|:--:|
| [<img src="Images/journey-home.png" width="192" alt="从鷹嶺ルイ的节目开始">](Images/journey-home.png) | [<img src="Images/journey-clips.png" width="192" alt="回到烤肉后仍有歌回迷你栏">](Images/journey-clips.png) | [<img src="Images/journey-saved.png" width="192" alt="直播、烤肉、歌回都已保存">](Images/journey-saved.png) | [<img src="Images/journey-cleared.png" width="192" alt="剩余直播和歌回">](Images/journey-cleared.png) |

1. 收藏鷹嶺ルイ的[新年直播](Images/program.png)。日程采集时其视频 ID 为 `HDUqeXNsOhk`。
2. 在 Now → 烤肉找到宵夜烤肉鋪的切片。核对译制视频 `yCXDwSNGUjU`、[原片](https://www.youtube.com/watch?v=WzIIgU45u-M)和[文章](https://holo-clips.com/archives/727135)。收藏切片，并关注嘉宾百灯キョーコ。可从[参与者](Images/clip-guests.png)进入[她的节目页](Images/guest-shows.png)。
3. 在 Music 切换 MV、原创和翻唱。打开 `Y1OdONXfcjo` 核对四人署名。选歌回，收藏桃鈴ねね的[这场歌回](Images/singing-detail.png)并收至迷你栏。切回 Now，保留原来的烤肉页。
4. 去「稍后看」检查三张卡。移除切片，重新打开选曲，再清空迷你栏。直播和歌回依旧收藏，嘉宾继续出现在[关注动态](Images/guest-followed.png)，Music 保留歌回分类。
5. 预览只展示官方地址。设备目标使用系统链接跳转。选曲只保存打开作品的入口，没有模拟播放状态或进度。

## 节目时效与恢复

2027-01-01 01:14:50 至 01:15:16 UTC 读取九个公开端点，均返回 HTTP 200。画面统一显示起始采集时间 **北京时间 09:14**。抓取范围限公开元数据，不含登录态、音视频或账号密钥。原始网页未加入安装包或仓库。

| 项目 | 核对结果 |
|---|---|
| 最新采集 | 9 场采集时在播、29 场预告、8 场标题可确认的往期、20 条中文烤肉、5 条发行、10 支 MV、23 场歌回 |
| 离线合并 | 已核实的旧往期和烤肉分别补足至 25 和 40。作品库有 460 个视频，其中原创 163、翻唱 160、歌回 120、待分类 MV 17。回放和歌回重叠 1 条，综合列表共 567 个不同条目 |
| 旧收藏更新 | 12 月 29 日的 `FPcUV-QbusI` 是标题带有问号的预告。新采集中的同一 ID 已成为鈴鳴つづり的翻唱《エイリアンエイリアン》。在旧日程退出后，收藏和当前详情更新为该作品。不同 ID 的同名作品不会替换原记录 |
| 独立时间 | 日程 5 分钟、烤肉 30 分钟、MV 与歌回各 1 小时、发行 12 小时。预告过了开播时间不自动变成直播。旧收藏不借用新日程的在播标记 |
| 部分失败 | 已完成的一栏先显示。缺标题时保留同 ID 的已知标题，第二页烤肉失败时保留第一页与历史。中止后保留已完成栏。自动检查只更新到期来源，点重试可主动更新全部。遇到访问限制或限流时停止该轮同一主机的请求 |
| 设备缓存 | 五栏分别校验日期、种类、链接和重复 ID。损坏的一栏退回内置数据。未通过校验的原始缓存会尝试先备份。关注、稍后看、迷你栏和[统计历史](History.md)各自保存。缓存文件读写和多个 iPad 窗口同时刷新仍须 Apple 平台实测 |

<a id="同一频道换场"></a>
### 同一位主播换场时的收藏

北京时间 **12:51** 另采集八个到期端点。鷹嶺ルイ早上的新年直播 `HDUqeXNsOhk` 已转为往期。她的另一场节目 `wJucq5sGT7E` 在 09:14 是预告，中午已标为直播。日程中这场节目的开播时间也从 10:00 改为 10:18:45。

- [独立 Swift 检查](Images/refresh-checks.png)先收藏这两场节目，关注该频道，保持第一场详情打开，并在迷你栏选好鈴鳴つづり的翻唱。
- 第一次让日程请求失败，烤肉、MV 和歌回三栏照常更新。旧直播退为「采集时在播」，已过预定时间的节目显示「原定开播」。恢复序列化缓存后，只补日程和三页标题。仍在有效期内的发行源不请求。
- 新节目成为首页第一条。详情仍指向原来的新年节目，显示「往期节目」。两条收藏各自更新，迷你栏保留翻唱。核对 [68 条日程](../Tools/RefreshSchedule.tsv)的视频编号、时间和状态，差异为零。用受控时钟推进到 300 秒，直播标记按时失效。
- 该检查使用真实公开响应，注入一次请求失败并控制测试时钟。序列化在内存中完成。用户交互预览保留 09:14 的节目单，两批画面分开记录。

[元数据文件与 SHA-256](PublicGuide.md)可用来区分两次采集。没有核实到个人频道的节目仍然可见。比如 ReGLOSS 的组合预告和[結城さくな的烤肉](Images/guest-outside-index.png)保留原始署名与来源，不会挂到某个榜单成员名下。随包的作品和历史基线仍为 2026-12-29。测试使用公开内容及单独标明的确定性用例。以下界面图均来自真实公开记录的快照。

## 修改后回到同一处复测

| 最初触发的操作 | 观察与修改 | 复测 |
|---|---|---|
| 缩小搜索窗口 | 在 390 × 844 键入 `so`，将高度减至 495 后继续键入 `ra`。旧版改换滚动容器，输入仍停在 [so](Diagnostics/lost-focus.png)。现在输入框沿用同一滚动容器 | [缩短后输入](Images/typing-short.png) · [继续键入](Images/typing-sora.png)。恢复高度后在原位置退格、输入，再点清除。本项改变的是浏览器可用高度，没有启用 UIKit 键盘 |
| 输入很短的词 | [视频编号中的片段](Diagnostics/partial-code.png)曾被当成艺人或节目名的一部分。现在只有完整、大小写一致的编号才可以直接找节目。标题、别名和译制组仍支持模糊匹配 | 搜索分批读取 64 条记录，更新节目单时清除旧结果。输入新词、清空输入、从详情返回和缩放窗口都有连续操作测试 |
| 搜 `sora` | [第一轮](Diagnostics/substring-first.png)把 Sorashina Sopia 的烤肉排在了 Tokino Sora 前面。在标题和姓名中仍允许部分匹配，另将姓名或英文名中的完整词放在前面 | [新版首条](Images/typed-search.png)为ときのそら的歌回 `voyC1Tu_NEs`。检查先读第一张可点击的卡片和它的位置，再点进详情核对 ID。此前排在前面的烤肉仍能在稍后的结果中找到 |
| 滚动后打开往期节目 | 预览在打开详情时保留原内容和滚动位置，遮挡下的内容不能点击。切换分类只重置结果列表，选中项在原处切换 | [点开前](Images/scroll-home.png) · [返回后](Images/scroll-return.png)。随后翻至第 2 页，检查顶部分类和底栏位置，并点开新页第一张卡。再去 Music 横滑到 `ファンファーレ`，收至迷你栏后回到往期第 2 页 |
| 四人翻唱的选曲 | 从歌回改选四人翻唱，两种引擎都出现过在选曲时停止响应的情况。另一次在[快速选曲的第二轮](Diagnostics/chromium-quickselect.png)复现。预览现在按顺序显示官方地址与参与者，一行就绪才安排下一行。详情打开时暂停背后列表的后续栏目 | `quickselect` 在同一窗口快速选两次 `Y1OdONXfcjo`，每次都重开检查四个艺人按钮，然后清除选曲。从 Now 立刻收藏最新烤肉，最后经「稍后看」核对视频 ID。`mini` 另测不同作品间的替换 |
| 迷你栏上方翻页 | 选歌后回到烤肉，原来的翻页按钮为 45 × 21。父视图虽留了空间，只有文字可以点。把点击区域移入按钮标签，覆盖 70 × 44。同样检查日期条的「最新」与缺少增长数据时的「查看总量」 | 在 [390 宽](Images/paging-next.png)和 [320 宽](Images/paging-small.png)分别用滚轮滑到底，直接按按钮左上角向内 5 像素的位置，确认在第 1 和第 2 页往返时选曲不变。原生端使用连续懒加载列表 |
| 首张卡之前先切频道 | 云端读取作品目录后显示整理直播、烤肉和歌回的提示，分步显示导航、筛选、首卡与各栏目。每一栏只触发下一栏的载入，进入详情时暂停后续栏目。先呈现详情的标题、收藏和关闭按钮，再添加封面纹理、链接和署名。原生列表用 `LazyVStack`，不加浏览器的分步等待 | 看到底栏立即点 [Music](Images/immediate-music.png)，等到歌回和发行，再点 Now → 预告 → 首页。节目一出现就打开，返回后继续浏览烤肉 |
| 仅读取节目单 | 启动时跳过三个空榜单的语言环境和时间轴整理。MV 或歌回字段同时损坏时，保留其他有效栏目，给设备恢复流程标出损坏栏 | Swift 检查还包括旧版本缺少发现栏、截断文件、重复署名、坏链接、未来时间、停止更新和下一次仅补失败来源。序列化同一份节目单后再读取，内容和顺序应完全一致 |

[问题复现图校验](Diagnostics/SHA256SUMS.txt)覆盖改动前的界面及预览中断的现场。下方的设备尺寸指浏览器视口或查看器预设。Full window 在本次测试中为工具栏预留了 66 像素，截图索引列出各图实际像素。

## 窄屏、旋转和外观

| 320 宽首页 | 320 宽音乐 | 深色与选曲 | 恢复浅色 |
|:--:|:--:|:--:|:--:|
| [<img src="Images/compact-home.png" width="185" alt="窄屏直播卡和中文烤肉">](Images/compact-home.png) | [<img src="Images/compact-music.png" width="185" alt="窄屏推荐、歌回与原创">](Images/compact-music.png) | [<img src="Images/selection-night.png" width="185" alt="深色与迷你栏">](Images/selection-night.png) | [<img src="Images/selection-day.png" width="185" alt="同一次选曲切回浅色">](Images/selection-day.png) |

| 横屏手机 | 平板宽度 |
|:--:|:--:|
| [<img src="Images/wide-mini.png" width="410" alt="直播、选曲和底栏并排">](Images/wide-mini.png) | [<img src="Images/lead-800.png" width="410" alt="首图与标题并排，节目列表保持居中">](Images/lead-800.png) |

- **手机**。在同一会话从[浅色 Now](Images/phone-top.png)切至[深色 Now](Images/home-dark.png)，进入[深色 Music](Images/music-night.png)，选一首翻唱再回 Now。恢复浅色后清除选曲。检查中同时切换浏览器的减少动态效果偏好。原生转场与系统动画仍待设备确认。
- **方向与平板**。在烤肉页带着一首翻唱，依次切换 [320](Images/compact-320.png)、[568](Images/compact-568.png)、[844](Images/compact-844.png)、[768](Images/compact-768.png)、[1024](Images/compact-1024.png)、[430](Images/compact-430.png)、[375](Images/compact-375.png) 宽度。在同一页打开作品并返回。另用查看器操作 [Foldable](Images/content-foldable.png) → [View → Rotate](Images/content-rotated.png) → [Tablet](Images/content-tablet.png)，再看窄窗中的[直播](Images/narrow-home.png)和[音乐](Images/narrow-music.png)。
- **横屏详情**。在 812 × 375 下查看[首张直播卡](Images/lead-812.png)、[音乐横栏](Images/wide-music.png)、[四位署名](Images/wide-collaboration.png)、[歌回](Images/wide-karaoke.png)及[节目详情](Images/wide-program.png)。横向空间足够时把封面和文字并排，在矮屏上让迷你栏与导航并排，减少遮挡。
- **日文标点**。Linux Chromium 在[歌回](Diagnostics/chromium-bracket.png)与[烤肉](Diagnostics/chromium-clip.png)详情中，个别换行处的括号显示成方框。已核对原文中的 `】` 和 `【` 分别为 U+3011 和 U+3010，保留原文。WebKit 的[同一歌回](Images/singing-detail.png)及[同一条切片](Images/clip-detail.png)正常。两种引擎的断行有差异，Apple 字体仍待核对。
- **色彩和点击范围**。[检查脚本](../Tools/check_preview.py)从 Swift 源码计算 28 组深浅配色和 14 组推荐卡渐变端点、在播与预告角标颜色。最低对比度分别为 4.68∶1 和 4.87∶1。这里未测试任意背景图或所有系统状态。主要操作的点击范围按至少 44 × 44 设计。还分别在两种引擎上各检查六张外观截图，确认画布四边均随深浅模式切换。

<a id="云端预览复测"></a>
## 云端预览复测

本轮在 Linux x86_64 上运行。各流程从新的浏览器上下文开始，用可见控件和触摸或鼠标操作实际 SwiftUI 预览，未往应用注入状态。每一条流程里的步骤连续执行，发生中断时整条重新开始。表内的首轮计数保留原失败。

| 引擎 | Phone 预设顶部 / 底部操作距画面边缘 | 390 × 844 窗口首卡上下沿 | 375 × 667 深色首卡上下沿 |
|---|---:|---:|---:|
| Chromium 156 | 39.3 / 24.0 | 101–363 | 101–345 |
| WebKit 26.5 | 39.3 / 24.0 | 101–365 | 101–347 |

首卡位置使用 Full window 浏览器坐标，含查看器预留区域。相同的 390 × 844 视口中，改动前 Chromium 首卡上下沿为 133–417。新画面为[直播、烤肉与预告](Images/journey-home.png)。较小视口可查看[深色首页](Images/small-journey-home.png)、[选曲后回到烤肉](Images/small-journey-clips.png)、[三条收藏](Images/small-journey-saved.png)和[清空选曲后](Images/small-journey-cleared.png)。两种引擎的滚动往返图分别进行逐像素比较。

### 冷启动单独计数

一次尝试要等到真实节目首页出现，点第一张卡，匹配视频 ID 和「收藏到稍后看」。新版检查 `HDUqeXNsOhk`，原版检查 `CK6R7mxtX7w`。遇到中断时最多用一次 **Reload app** 恢复。耗时为成功样本的中位数，单位为秒。首卡与完整首页从外层预览框出现开始计时，进入详情包含创建浏览器上下文和页面跳转。浏览器轮询间隔、画面稳定等待和共享主机负载都会影响读数。

| 构建与引擎 | 首次通过 | 一次重载恢复 | 首卡 | 完整首页 | 详情和收藏按钮 |
|---|---:|---:|---:|---:|---:|
| 原 0.1.0 同日复测 · WebKit | 10/10 | 无需重载 | 7.05 | 10.40 | 17.35 |
| 原 0.1.0 · WebKit · 先静置 15 秒 · 每次重启浏览器 | 8/10 | 2/2 | — | — | — |
| 较早分段加载 · WebKit | 7/10 | 3/3 | 5.90 | 8.10 | 15.70 |
| 首卡单独加载 · WebKit | 9/10 | 1/1 | 6.80 | 10.70 | 18.50 |
| 先显示底栏 · WebKit | 7/10 | 2/3 | 7.60 | 11.10 | 17.90 |
| 每次增加一栏 · WebKit | 8/10 | 2/2 | 7.50 | 11.80 | 18.95 |
| 空榜单跳过时间轴计算 · WebKit | 8/10 | 2/2 | 7.00 | 10.95 | 18.20 |
| 启动页独立加载 · WebKit | 10/10 | 无需重载 | 6.70 | 10.60 | 17.65 |
| 扩大按钮后 · Chromium | 10/10 | 无需重载 | 4.25 | 5.90 | 11.45 |
| 扩大按钮后 · WebKit | 10/10 | 无需重载 | 7.10 | 10.85 | 18.00 |
| 扩大按钮后 · WebKit · 先静置 15 秒 | 7/10 | 3/3 | — | — | — |
| 扩大按钮后 · WebKit · 先静置 15 秒 · 每次重启浏览器 | 7/10 | 3/3 | — | — | — |
| 本次交付 · WebKit 26.5 | 9/10 | 1/1 | 6.80 | 11.00 | 18.30 |
| 本次交付 · WebKit 26.5 · 先静置 15 秒 | 9/10 | 1/1 | — | — | — |
| 本次交付 · Chromium 156 | 10/10 | 无需重载 | 5.95 | 8.00 | 14.65 |
| 本次交付 · WebKit 26.5 · 先静置 15 秒 · 每次重启浏览器 | 8/10 | 2/2 | — | — | — |

[0.1.0](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/e902d71fd221186f360ccbc9e77d32697c32cace/ios) 的第一张卡是ときのそら的节目，新版使用鷹嶺ルイ的新年直播。复测旧版使用相同的启动检查，只替换姓名、日期、标题片段和视频 ID 共六个预期值。两份节目单和两次测量的工作站负载不同，这些数字不用于承诺某种启动速度。静置组从打开地址后到第一次检查前不读取应用正文，不计入主动观察组。

- 旧版的[冷启动测试](0.1.0/Verification.md)也有波动。开发中先后见过[导航出现前](Diagnostics/webkit-navigation.png)和[打开详情时](Diagnostics/webkit-detail.png)的中断。最终保留独立的[启动画面](Images/loading.png)。处理作品目录后才开始整理日程。底栏先可用，点击期间不会强制跳回 Now。首次进入排行时另读历史。
- 在加载中使用 **Reload app**，两种引擎都回到[节目首页](Images/loaded-after-restart.png)，能点开唯一的首卡并返回。此操作重启整个 WebAssembly 会话，关注、收藏和选曲都会重置。它与设备端局部刷新、恢复本地缓存是三条独立路径。
- 两个阶段的 Chromium 首次加载均通过 10/10。第一行应用文字出现时间的中位数从 2.65 秒变为 3.85 秒，首卡从 4.25 变为 5.95 秒。WebKit 的首卡从 7.10 变为 6.80 秒，完整首页从 10.85 变为 11.00 秒。样本量小，浏览器与工作站负载有差异，不能据此判定哪版普遍更快。
- 本次 WebKit 连续观察第 7 次在首页出现后中断。静置第 6 次在首次检查时已显示停止响应，导航后 9.28 秒记录到一次框架移除。两次均用一次重载恢复。静置 15 秒后才开始计量页面文字，因此日志中的 `0.1s after None` 只代表首次检查时看到错误，无法据此判断之前曾显示哪一部分。
- 另用提供手机预览的同一服务和构建，每轮都新启 WebKit 进程，交替使用鼠标与触控，各 5 次。每次先静置 15 秒。首轮通过 8/10。触控[第 2 次](Diagnostics/webkit-restart-2.png)在第一次检查时已停止，导航后 11.45 秒观察到框架移除。鼠标[第 9 次](Diagnostics/webkit-restart-9.png)已能看到完整首页，在打开第一条直播时中断，导航后 24.40 秒框架移除。两次都用一次 Reload app 重新进入详情并看到收藏按钮。
- 对 0.1.0 再做相同的静置和重启浏览器检查，首轮也为 8/10。第 2、4 次均在首次检查时已停止，均用一次重载进入详情。持续观察的旧版为 10/10，新版为 9/10。两个版本都能复现间歇性中断，没有足够证据说明重启进程时的成功率提高了。
- 本次交付的三个 WebKit 组共 26/30 首次进入详情，4 次中断均成功重载。两种输入各出现 2 次。保留所有结果。浏览器只有笼统的停止响应提示，无法确定每次触发的原因，也没有证据把数字外推到 iOS 设备。

### 交互流程

| 引擎与首次进入时的外观 | 第一遍 | 含复测的覆盖 | 总执行数 |
|---|---:|---:|---:|
| Chromium 156 · 浅色 | 34/34 | 34/34 | 35 |
| WebKit 26.5 · 浅色 | 27/34 | 34/34 | 44 |
| Chromium 156 · 深色小屏附测 | 3/3 | 3/3 | 3 |
| WebKit 26.5 · 深色小屏附测 | 2/3 | 3/3 | 4 |

| 检查入口 | 从应用界面进行的操作 | Chromium | WebKit |
|---|---|---|---|
| `loading` | 在加载期间重启查看器，检查首张卡片和返回 | 通过 | 通过 |
| `firsttap` | 底栏一出现就进 Music，再点预告和首页 | 通过 | 通过 |
| `early` | 首张直播出现就打开、收藏并返回 | 通过 | 通过 |
| `home` | 节目、关注、收藏、重载与再次打开 | 通过 | 第 2 次通过 |
| `appearance` | 昼夜切换时保留选曲、恢复浅色、边缘与点击范围 | 通过 | 通过 |
| `scroll` | 纵向滚动、关闭详情、分页、横滑推荐再返回 | 通过 | 通过 |
| `paging` | 带选曲滚到烤肉列表底部，在两种手机尺寸直接点坐标翻页 | 通过 | 通过 |
| `compact` | 小屏选曲，七组不同宽高之间来回切换 | 通过 | 通过 |
| `attached` | 未关注时的去看直播、关注优先和头像横栏 | 通过 | 第 3 次通过 |
| `scopes` | 关注分类、类别清空、选曲与稍后看独立 | 通过 | 通过 |
| `categories` | 类别别名、回放去重、索引外参与者与空结果 | 通过 | 通过 |
| `typing` | 从第 2 页逐键输入完整姓名中的词，再清除 | 通过 | 第 2 次通过 |
| `keyboard` | 输入中缩短视口，再恢复、退格、继续输入 | 通过 | 通过 |
| `clips` | 烤肉、原片链接、翻页、预告与译制组 | 通过 | 通过 |
| `shelves` | 首页与新发现各栏目进入完整列表 | 通过 | 通过 |
| `credits` | 从烤肉找到节目、关注嘉宾并搜索 | 通过 | 第 2 次通过 |
| `guests` | 逐一核对同一烤肉中的四位嘉宾 | 通过 | 通过 |
| `discover` | MV、原创、合作翻唱、歌回、发行 | 通过 | 第 2 次通过 |
| `mini` | 收至迷你栏、切频道、重开与清除 | 通过 | 通过 |
| `quickselect` | 在署名全部出现前选曲、重开核对四位参与者、清除再选和立刻收藏烤肉 | 通过 | 通过 |
| `carry` | 带着选曲和分类查看排行再返回 | 通过 | 通过 |
| `journey` | 同一会话收藏直播、烤肉与歌回，关注嘉宾，返回后独立移除 | 通过 | 通过 |
| `resize` | Foldable、Rotate、Tablet、Phone、窄窗 | 通过 | 通过 |
| `wide` | 手机横屏、平板、合作署名、迷你栏与详情 | 通过 | 通过 |
| `core` | 两个排行榜、个人趋势与重载 | 通过 | 第 2 次通过 |
| `replay` | 日历、订阅和播放、逐期回放与暂停 | 通过 | 通过 |
| `music` | 原创曲、关注者、缺失日期和艺人作品 | 通过 | 通过 |
| `search` | 艺人、作品、官方地址与多人趋势 | 通过 | 通过 |
| `sizes` | 榜单适配预设、旋转与窄屏 | 通过 | 通过 |
| `touch` | Full window 触摸艺人与趋势 | 通过 | 第 3 次通过 |
| `phone` | Phone 预设下的艺人页和返回 | 通过 | 通过 |
| `cursor` | 趋势图定位与数据来源 | 通过 | 通过 |
| `gaps` | 不同覆盖范围的真实历史序列与空态 | 通过 | 通过 |
| `navigation` | 日期手势和两个频道的独立浏览状态 | 通过 | 通过 |

另用深色启动再次执行 `journey`、`discover` 和 `core`。其中 `journey` 使用 375 × 667 的 Full window，`discover` 使用该尺寸下的查看器，`core` 用 Phone 预设。

- Chromium 首次通过全部 34 个常规流程和 3 个深色流程。WebKit 首次通过 27 个常规流程和 2 个深色流程。上表和[输出摘录](CheckOutput.txt)保留了后续尝试。
- WebKit 常规测试有三次未到目标操作。`typing` 首卡出现后中断，`discover` 和 `touch` 首轮是在底栏出现后停止。另四次分别在从「关注动态」去「稍后看」时（`home`）、从关注优先的预告转去直播分类时（`attached`）、等待首个 Now 名次时（`core`）、点烤肉详情的嘉宾关注后（`credits`）中断。
- 深色 `journey` 在打开桃鈴ねね的歌回后点「收至迷你栏」时中断。重新从第一条直播开始，三项收藏、选曲、独立删除和回到关注动态均完成。`home`、`typing`、`discover`、`core` 和 `credits` 也在第二次从头完成。`attached` 和 `touch` 在第二次启动中分别于底栏出现后和烤肉出现后再次中断。两项第三次均从冷启动到最后一步完整执行。
- 两种引擎各完整执行 `quickselect` 两次。共八次点「收至迷你栏」时，最后一名参与者的按钮都还没显示。每次都重开同一作品，找到全部四位参与者并清空选曲。常规测试中的 `mini` 分别在两个引擎第一次完成。预览现在依次显示作品链接和署名。WebKit 仍可能在不同操作期间停止响应。

### 交付检查

保留上一个预览，先用本机回环入口验证。替换后在已经打开的旧页面用 **Reload app**，检查[新年直播](Images/hosted-home.png)，收藏后在[新发现](Images/hosted-discover.png)选择翻唱，回到[稍后看](Images/hosted-saved.png)重开作品并清除选择。第二次重载能重新打开第一场直播。对外服务端口的应用资源和第三方声明校验值与本机验证版本一致。私密入口仅限所有者，没有从用户手机登录。

实际构建的 31 份应用 Swift 输入与 Xcode 工程核对。工程压缩包只包含工程、共享方案、源码、资产、隐私清单与 UI 测试源码。解压后逐文件比较 39 项。运行截图的日期、窗口模式和尺寸见[截图索引](Screenshots.md)。

| 交付到私密会话的文件 | 字节 | SHA-256 |
|---|---:|---|
| `VTuber-Now-Music-iOS-0.1.1-Xcode.zip` | 774,820 | `904d5ffd8684864ec60084123b2045665e7fea2e600d4a1d8e9fc13cceeee460` |
| `VTuber-Now-Music-iOS-0.1.1-Preview.zip` | 3,689,719 | `2e6dd4284a7cf5060046df032c42d08d7767c5098082e8cc4528abb5d5d5e812` |

截图包收录 40 张未经修改的 SwiftUI 预览 PNG，另附窗口尺寸、浏览器说明与各图校验值。工程包只含打开 Xcode 工程所需的文件。完整工具、历史记录和核心测试在本分支中。

## 查看排行榜和个人趋势

| Now 排行 | Now 个人趋势 | Music 排行 | Music 个人趋势 |
|:--:|:--:|:--:|:--:|
| [<img src="Images/now.png" width="186" alt="Now 排行">](Images/now.png) | [<img src="Images/now-trend.png" width="186" alt="频道播放趋势">](Images/now-trend.png) | [<img src="Images/music.png" width="186" alt="Music 排行">](Images/music.png) | [<img src="Images/music-trend.png" width="186" alt="月听众趋势">](Images/music-trend.png) |

打开排行或个人趋势才加载历史。Now 保留频道订阅与视频播放，Music 分别处理 Spotify 每月听众、关注者与原创曲播放。作品选录不参与推算总播放。保留 11,164 个观测值，日期以 UTC 标示，缺失日不补零。

- 展开[日期条](Images/dates.png)，切换时间窗口，再[拖动柱图](Images/cursor.png)。切换频道后回到原来的日期，离开页面暂停回放。
- [原创曲没有 30 天配对](Images/missing.png)时可改看总量。[がうる・ぐら](Images/single-series.png)缺少原创曲播放记录，切回每月听众仍显示 167,202。熱千めら缺少听众记录，切回 Now 仍能查看频道订阅与播放。
- 从歌回选曲后再查看[音乐榜](Images/mini-in-chart.png)，关闭排行能回到歌回页并重新打开选曲。

## 核心检查与复现

<a id="linux-xctest"></a>
### Swift Package 独立复测

在 Linux x86_64 上，使用经 [Swift 官方签名](https://www.swift.org/keys/all-keys.asc)校验的 [Swift 6.1.2](https://www.swift.org/install/linux/) 独立运行 [VTuberKitTests](../Tests/VTuberKitTests.swift)。包中没有 SwiftUI 或 Xcode 的 UI 测试。最初关闭索引时 SwiftPM 无法发现测试，恢复默认索引后通过。测试过程中没有修改应用、数据和用例。

| 时区 | Debug | Release |
|---|---:|---:|
| Asia/Shanghai · UTC+8 | 4/4 | 4/4 |
| UTC | 4/4 | 4/4 |
| Pacific/Honolulu · UTC−10 | 4/4 | 4/4 |
| Pacific/Kiritimati · UTC+14 | 4/4 | 4/4 |

同一套四个 XCTest 方法在八种环境下运行，共 32 次，零失败。随后从仓库根目录执行下方命令，八组再次全部通过。这些方法复用下面的核心用例。火奴鲁鲁和基里蒂马蒂的主机日历分处 2026 年 12 月 31 日和 2027 年 1 月 1 日。四地均核对节目固定北京时间、UTC 日期和回放、缺失日、公开来源与缓存、TypeScript 排行对照和历史快照。[输出摘录](CheckOutput.txt)保留了每个方法的执行时间与结果。

从仓库根目录执行。把 `$OUT` 指向一个临时目录。首次编译后，其余时区用相同二进制新开测试进程。这里使用 Swift 6.1.2 自带的 Linux 链接器 LLD。

```sh
for mode in debug release; do
  TZ=Asia/Shanghai swift test --package-path ios --scratch-path "$OUT/build" --jobs 2 \
    --enable-xctest --disable-swift-testing -Xswiftc -use-ld=lld -c "$mode"
  for tz in UTC Pacific/Honolulu Pacific/Kiritimati; do
    TZ="$tz" swift test --package-path ios --scratch-path "$OUT/build" --jobs 2 \
      --enable-xctest --disable-swift-testing -Xswiftc -use-ld=lld -c "$mode" --skip-build
  done
done
```

### 云端 SwiftUI 与脚本检查

| 检查 | 方法 |
|---|---|
| [Swift 核心](Images/core-checks.png) · [WebKit](Images/webkit-checks.png) | [检查入口](../Tools/CheckApp.swift)逐项调用 [Checks](../Tests/Checks.swift) 与 [Parity](../Tests/Parity.swift)。核心检查程序初次在两个引擎中都在读取公开节目时停止响应。在测试入口增加分段进度后，完整的 298 项检查通过。另核对 28 个 TypeScript 榜单设置、14 个公开历史榜单设置和 20 个图表定位点 |
| 原脚本 | 本仓库 112 项测试通过。TypeScript 参考输出覆盖确定性输入的 224 对日期、2,001 条排行记录，以及公开快照的 26 对日期、1,732 条排行记录。用例只用于对照测试 |
| [节目回放](Images/program-checks.png) · [WebKit](Images/webkit-program-checks.png) | 用 [GuideCheckApp](../Tools/GuideCheckApp.swift) 读取两次采集的公开日程和标题标签、RSS、作品页元数据。逐字段比较同 ID 的标题、时间、署名、来源和参与者。额外一次用公开响应重放日程升级，模拟烤肉源失败、恢复和只拉取两页烤肉。12 月基线的 65 条不计当时另验的 MV 与歌回，1 月的 104 条已含这两类 |
| [同一频道换场](Images/refresh-checks.png) · [WebKit](Images/webkit-refresh-checks.png) | [刷新检查](../Tools/RefreshCheckApp.swift)载入 12:51 的另八份响应，先模拟日程失败，再恢复。独立核对合并后的 68 条日程与 17 次播出状态变化。检查同频道两场节目的收藏、打开的详情、关注优先级、选曲、300 秒到期和序列化恢复 |
| [历史来源回放](Images/public-checks.png) · [WebKit](Images/webkit-public-checks.png) | [PublicCheckApp](../Tools/PublicCheckApp.swift) 读取历史公开响应节选，将 5 类观测依次送入合并、榜单和趋势逻辑 |
| 工程结构 | 41 份 Swift 文件语法扫描。使用 npm 包 `xcode@3.0.1` 解析项目文件，核对应用目标、UI 测试目标与两种构建配置。另核对共享方案、资源和隐私清单。预览输入清单与工程中 31 份 Swift 应用源码相同 |

首次运行请准备 Node.js、TypeScript、Python 和 Playwright，按所选引擎安装浏览器。像素检查需 Pillow。以下命令从仓库根目录执行，`$PORT` 是正在运行的 Cloud SwiftUI 预览端口，`$OUT` 是新的空目录。云端构建只选 `ios/VTuber`。每项浏览器检查从空会话开始，通过可见按钮、输入框和滚动操作进行。

```sh
node --test --test-concurrency=1 tests/*.cjs
node ios/Tools/reference.cjs --verify
(cd ios/VTuber && sha256sum -c ../Documentation/SwiftUI.sha256)
(cd ios/Documentation && sha256sum -c Screenshots.sha256)
python3 ios/Tools/preview_checks.py --port "$PORT" --webkit --flow startup --starts 10 --output "$OUT/boot"
python3 ios/Tools/preview_checks.py --port "$PORT" --webkit --flow startup --starts 10 --settle 15 --output "$OUT/idle"
python3 ios/Tools/preview_checks.py --port "$PORT" --webkit --flow startup --starts 10 --settle 15 --fresh-browser --output "$OUT/fresh"
python3 ios/Tools/preview_checks.py --port "$PORT" --webkit --flow loading --flow firsttap --flow early --flow home
python3 ios/Tools/preview_checks.py --port "$PORT" --webkit --flow scopes --flow journey --phone-size 375x667 --scheme dark
python3 ios/Tools/preview_checks.py --port "$PORT" --flow appearance --output "$OUT/frames"
python3 ios/Tools/preview_checks.py --port "$PORT" --flow scroll --output "$OUT/frames"
python3 ios/Tools/preview_checks.py --port "$PORT" --flow paging --output "$OUT/pages"
python3 ios/Tools/preview_checks.py --port "$PORT" --flow mini --flow quickselect --flow clips
python3 ios/Tools/check_preview.py "$OUT/frames"
python3 ios/Tools/preview_checks.py --port "$PORT" --flow typing --flow keyboard --output "$OUT/search"
python3 ios/Tools/preview_checks.py --port "$PORT" --flow compact --phone-size 320x568 --output "$OUT/small"
(cd ios/Documentation/Diagnostics && sha256sum -c SHA256SUMS.txt)
python3 ios/Tools/package_source.py "$OUT/VTuber-Xcode.zip" --inputs ios/Documentation/SwiftUI.sha256
```

历史响应仅在本次工作区本地回放。公开页面会变化，新的下载不一定能复现历史结果。若已有匹配[响应清单](PublicGuide.md)的文件，以下命令可创建独立验证目标。其中 `$MIDDAY` 下的 `readAt` 为 `1798779103`，使用[中午这批响应](PublicGuide.md)的原文件名。请将 `$TMPDIR` 指向项目外的临时目录，保留生成的输入文件在本地。

```sh
python3 ios/Tools/prepare_guide.py "$DEC29" "$TMPDIR/DecGuide"
python3 ios/Tools/prepare_guide.py --latest "$JAN01" "$TMPDIR/JanGuide"
python3 ios/Tools/prepare_guide.py --midday "$MIDDAY" "$TMPDIR/MiddayGuide"
python3 ios/Tools/prepare_public.py "$FIELDS" "$TMPDIR/PublicFields"
```

单独将其中一个目录作为 Cloud SwiftUI 测试入口。核心检查则使用 `ios/VTuber/Core` 和 `ios/VTuber/Network` 内的 Swift 文件、`App/Dashboard.swift`、`ios/Tests/{Checks,Parity,Reference}.swift` 与 `ios/Tools/CheckApp.swift`。每个独立目标只有一个 `@main`。不把测试应用或公开页面原文打进产品。

<a id="apple-平台待验"></a>
## Apple 平台待验

最初的 Linux 工作站中，`xcodebuild`、`xcrun` 和 `swift test` 均返回 127。另用临时的 Linux 工具链完成[核心 XCTest](#linux-xctest)，并以 `swiftc -frontend -parse -swift-version 5` 分别对 31 份应用源码和 1 份 UI 测试源码做语法检查。`arm64-apple-ios17.0`、`arm64-apple-ios17.0-simulator` 和 `x86_64-apple-ios17.0-simulator` 三个目标的解析均通过。这只验证语法，无法检查 Apple 框架类型或链接结果。

当前环境仍缺 Apple SDK。Apple 平台的 `swift test`、Xcode 编译和 17 个 [XCUITest](../UITests/VTuberUITests.swift) 尚未执行。其中 `testWatchLaterFromLiveToKaraoke` 将在测试结果中保留五张应用窗口截图。原生复现命令见[构建说明](../README.md)。

- 需在 iPhone、iPad 检查传感器区域与底部手势区、横竖屏、分屏、系统大字号、VoiceOver 和减弱动态效果下的实际动画。
- 需在设备端验证 URLSession 网络更新、官方缩略图、系统跳转、下拉刷新、前后台恢复、中断后重启、文件写入及旧版覆盖安装。浏览器预览不读写设备沙盒，Reload app 会清除本次选择。
- 当前为开发分支，未签名、未生成 IPA，未发布商店版本。

[检查原始摘录](CheckOutput.txt) · [应用源文件校验](SwiftUI.sha256) · [截图校验](Screenshots.sha256)
