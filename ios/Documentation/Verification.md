# iOS 验收记录

[中文说明](../README.md) · [English](../README.en.md) · [历史导入](History.md)

本页记录从 2026-12-29 UTC 开始在 Codex Cloud 执行的检查。代码从 `ios/native-app` 分支的 [f547833](https://github.com/hamletroyophelia/VTuber-Now-Music/commit/f5478337b146b011c0f226bc01b094c1a56b730e) 开始，实现和测试都放在 `ios/`，另更新了根目录两份 README 的入口和配图。UI 为同一应用目标的 SwiftUI 预览，运行在 WebAssembly 中。截图来自该程序在 Chromium 与 Linux WebKit 中的实际输出。预览服务的私密地址不随仓库分发。

## 从直播和音乐开始

Now 的第一项是有日期的直播节目，下面是译制切片、预告和往期节目。Music 的第一项是作品，下面是歌回、原创曲、翻唱与发行。直接点节目进详情，点成员进艺人页。两处都可以收藏到「稍后看」。通过右上角「排行」进入原有的数据视图。

### 如何核对每张卡片

1. 直播用 [hololive 日程](https://schedule.hololive.tv/lives/hololive)给出的频道、带时区的时间和采集时状态。只在视频 ID 一致时用 VSTATS 补标题。例如首条节目的 ID 是 `CK6R7mxtX7w`，艺人为ときのそら。没有明确直播标记时，开始时间本身不能证明仍在播。
2. 翻译用 [Holo Clips 的文章](https://holo-clips.com/archives/727135)核对。此条译制视频为 `yCXDwSNGUjU`，原直播为 `WzIIgU45u-M`，译制组有单独署名。在选录的 20 条剪辑中，12 条具备明确的单一来源，另外 8 条不显示原直播按钮。
3. [新作](https://vtuber.lunaety.com/new/)与[歌回](https://vtuber.lunaety.com/singing/)按艺人路径匹配。`Y1OdONXfcjo` 是四人合作翻唱，在 MV 列表只占一行，详情保留四位艺人。公开的发现页只用于找作品，播放总量另外读取完整分页。
4. 音乐发行的作品 ID 指向[发行方详情](https://hololive.hololivepro.com/en/music/891/)。日程、译制视频、文章、原片和发行五类地址都由固定域名和经过检查的标识符构造。没有读取或打包音视频。

### 独立回放

[prepare_guide.py](../Tools/prepare_guide.py)和 [GuideCheckApp.swift](../Tools/GuideCheckApp.swift)组成测试用的 SwiftUI 目标，未加入应用。输入是北京时间 2026-12-29 22:10 左右保存的公开响应。选取日程中完整的节目链接及内部标签、同 ID 标题标签、三份完整 RSS、两个带规范地址的音乐页面主体。没有执行网页脚本。若持有这批响应，可从仓库根目录生成目标，选择生成的 `GuideCheck` 进行 Cloud 编译。

```sh
work=$(mktemp -d)
python3 ios/Tools/prepare_guide.py /path/to/2026-12-29-responses "$work/GuideCheck"
```

| 输入文件 | 来源 |
|---|---|
| `site1.html` | hololive 直播日程 |
| `vstats-realtime.html`、`vstats-upcoming.html`、`vstats.html` | VSTATS 的 realtime、upcoming 和 leaderboard/today |
| `stream2`、`stream8`、`stream4` | Holo Clips 第一、第二页 RSS 和 hololive 英文音乐发行 RSS |
| `chart-new.html`、`chart-singing.html` | CHART LOG 新作及歌回 |

本次实测从空节目缓存开始，9 个来源均按预期调用，5 个分区更新成功。65 条节目、烤肉和发行逐条核对，差异为 0。另识别 14 支 MV 和 24 场歌回，并通过缓存编解码回读。回放帮助找到了日文全角空格、连续空格和 RSS 数字字符引用造成的标题差异。代码保留了相应回归用例。原始页面随时间变化，未将第三方响应文件加入仓库。

### 对照 Android 的首屏内容

与同一仓库 [Android 的节目版本](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/7afa76da832da5cdb6d491d92bd95eec73f4f067/android/core/data)逐字节核对，44 行别名、首行采集时间加 65 行节目元数据、503 行艺人作品均一致。作品按视频 ID 合并后共 451 个，其中 38 个有多位艺人，标题、日期、分类一致。与 65 个节目的标识符没有重叠。Android 使用设备时区，iOS 标注北京时间。

在包含上述提交的完整克隆中，切到 iOS 分支后可直接运行[内容核对工具](../Tools/check_content.py)。命令只读 Git 对象并写入新建的临时目录。也可直接将另一个工作区的 `android/core/data` 目录传给脚本。

```sh
(
  set -eu
  data=$(mktemp -d)
  revision=7afa76da832da5cdb6d491d92bd95eec73f4f067
  for name in aliases programs works
  do
    git show "$revision:android/core/data/home-$name.psv" > "$data/home-$name.psv"
  done
  python3 ios/Tools/check_content.py "$data"
)
```

对每个文件分别试过截断、替换一个字节、改变换行格式和追加空行，12 次负例都能报告首个差异位置。此项核对只针对随包分发的公开元数据。在线更新后，设备之间的抓取时间可能不同。

## 从原脚本到 Swift

原仓库的清单版本为 Now 2.0.0 和 Music 3.0.0。[上游 PR #19](https://github.com/ScriptingApp/scripts/pull/19) 在 [c1a9ec0](https://github.com/ScriptingApp/scripts/commit/c1a9ec0fa48d0368ff52dc763edcff096f805267) 合并，清单为 Now 2.1.0 和 Music 3.1.0。本次核对时的[上游主线](https://github.com/ScriptingApp/scripts/tree/2f99716a3afdd4b14a10ba2327c768f6eec2d928)与该次合并的九份相关文件一致。与个人仓库相比，两个 ranking.tsx 只有姓名字体和颜色的导入与显示差异。两份 trend.tsx、channelHistory.ts、musicRank.tsx 和 musicTrend.tsx 的 Git 文件对象完全相同。

在独立临时目录把两份上游 ranking.tsx 和两份 trend.tsx 放到适配器对应的位置，使用相同的历史数据重新生成 Reference.swift。两份结果逐字节一致，SHA-256 为 `f5bc86e7f0f3fc00f02ce191bfdd62eca56ea4fcc1327c5d9d4cd3903f68b7e1`。没有改动脚本版本或安装文件。

对照测试直接加载此仓库 `scripts/vtuber-now` 和 `scripts/vtuber-music` 中的 `ranking.tsx` 与 `trend.tsx`。工具以 TypeScript 编译这些文件，运行导出的排序、日期、回放、名次变化和趋势选点函数，再由 Swift 独立计算实际结果。预期值、测试数据和测试入口都在应用目标之外。

| 对照集 | 榜单设置 | 比较日期与前期的组合 | 逐行比较 |
|---|---:|---:|---:|
| 固定合成边界用例 | 28 | 224 | 2,001 |
| 公开历史快照 | 14 | 26 | 1,732 |

- 逐行比较频道 ID、总量、变化值、排序分值、名次变化和「昨日待更新」标记。两组都核对完整日期序列、回放序列和最大尺度。公开快照逐行核对每种设置最近两期，原创曲增量没有可比较的日期，因此对应的是空榜断言。
- 边界集覆盖相同分值、成员进出、间断日期、30 天月报、7 天精确基线、完整历史和近 30 天切换。趋势另取两份脚本各 10 个落点，检查越界、缺日和等距选择。
- 主动构造的失败响应仅用于独立测试，包括某一指标缺失、频道不匹配、分页缺页、重复作品、完整计数缺失、受限或限流、缓存恰好过期和未来时间戳。应用内没有这些模拟响应。另用真实快照核对五项观测的总数和覆盖、成员 ID、艺人作品去重、原始回落、缺少一日的原创曲总量和独立可用的听众记录。
- 针对刷新和缓存做了两项修正。如果视频页只有播放量、频道页返回访问限制或限流，会保留播放量，停止本轮对此来源的请求，继续读取独立的听众数据。若设备时间曾设到未来，下一次成功刷新会用实际采集时间重新计算有效期，失败项保留旧时间。
- Swift 独立测试入口为 [CheckApp.swift](../Tools/CheckApp.swift)。在单独的临时目标中放入 `VTuber/Core/*.swift`、`VTuber/Network/*.swift`、`VTuber/App/Dashboard.swift`、`Tests/{Checks,Parity,Reference}.swift` 和这个入口。使用 Cloud 的 SwiftUI 编译器构建并在浏览器运行。SwiftPM 使用相同的检查函数，另有 [XCTest 入口](../Tests/VTuberKitTests.swift)。

使用 Node.js 24.22.3 和 TypeScript 5.9.3，在仓库根目录执行以下命令。带有 `--verify` 的命令核对已提交的预期值，不会重写它们。若脚本行为改变，先审阅差异，再显式运行不带 `--verify` 的生成命令。

```sh
deps=$(mktemp -d)
npm install --prefix "$deps" --no-save typescript@5.9.3
export NODE_PATH="$deps/node_modules"
node ios/Tools/reference.cjs --verify
node --test --test-concurrency=1 tests/*.cjs
```

原脚本测试结果为 112 通过、0 失败、0 跳过。Node 工具仅用于开发。

## 真实来源核验

对照对象为[星街すいせい](https://hololive.hololivepro.com/en/talents/hoshimachi-suisei/)。以下地址在云端主机上均返回 HTTP 200。使用公开响应中的真实静态字段在独立 Swift 目标中验证了解析函数。浏览器预览本身不发起这些请求，Apple 的 URLSession 网络层仍待设备验证。

| 来源 | 结果 |
|---|---|
| [频道视频页](https://digitalcreators.jp/channel/ja/UC5CwaMl1eIgY8h02uZw7u8A/videos) 和[概览](https://digitalcreators.jp/channel/ja/UC5CwaMl1eIgY8h02uZw7u8A/) | 12 月 29 日视频页给出 2,940,000 订阅和 1,879,650,441 播放。概览较旧，解析优先采用视频页可用字段。 |
| [Spotify 公开统计](https://kunesj.github.io/holo-spotify-stats/stats.json) | 按艺人 ID `726WiFmWkohzodUxK3XjHX` 核对 12 月 27 日的 1,018,525 每月听众和 700,038 关注者。 |
| [Chart Log 艺人页](https://vtuber.lunaety.com/v/hoshimachi-suisei/)、[作品第一页](https://vtuber.lunaety.com/v/hoshimachi-suisei/songs/)、[第二页](https://vtuber.lunaety.com/v/hoshimachi-suisei/songs/2/) | 主页歌回 30 条，歌曲分页 96 和 30 条。按视频去重，46 首原创曲合计 604,556,198 次播放，采集于 12 月 29 日。 |

12 月 24 至 27 日，DigitalCreators 依次记录了 1,875,872,680、1,450,327,216、1,450,946,668 和 1,879,650,441 次频道播放。此处出现明显回落。应用不推断原因，不平滑，不补零。图表上方的数字随游标展示所选日的真实观测。

[快照生成器](../Tools/embed.py)从经过核对的公开统计缓存中提取频道记录、公开指标与作品选录。使用同一份公开缓存重新生成，已逐字节核对 `Snapshot.swift`。命令需要本地缓存路径，历史时点的原始响应不会随应用分发。新采集的数值可能改变。

```sh
python3 ios/Tools/embed.py /path/to/cache/v1/org-0 \
  --through 2026-12-29 --output /tmp/Snapshot.swift
cmp /tmp/Snapshot.swift ios/VTuber/Core/Snapshot.swift
```

### 用已保存的公开响应回放一次刷新

[prepare_public.py](../Tools/prepare_public.py) 与 [PublicCheckApp.swift](../Tools/PublicCheckApp.swift) 是独立的调试入口。输入为 12 月 29 日保留的六份静态字段摘录。这些文件不会提交到仓库。程序按固定历史值断言，不能用今天的新响应直接代替。

| 本地 UTF-8 摘录 | 内容 |
|---|---|
| `channel.txt` 和 `videos.txt` | 上述同一频道的概览和视频页。保留规范地址和统计数组。 |
| `audience.json` | 该艺人的 Spotify 统计 JSON 数组，含对应艺人 ID 和按日期分组的指标。 |
| `profile.txt`、`songs1.txt`、`songs2.txt` | 该艺人主页和两页作品的身份、视频 ID、分类、计数与分页字段。 |

已有这些摘录时，从仓库根目录使用以下命令。选择生成目录作为独立 Cloud SwiftUI 目标，应用目标继续使用 `ios/VTuber`。生成器不执行网页脚本或请求站点。每个输入最多 2 MiB，生成目录必须是仓库外的新路径。只需要公开的静态字段，请勿提供登录状态或完整浏览器导出。

```sh
work=$(mktemp -d)
python3 ios/Tools/prepare_public.py /path/to/2026-12-29-extracts "$work/PublicCheck"
```

六份输入经过 Base64 编码后逐一解码，与摘录逐字节比对。空缺、无效 UTF-8、过大输入都会被拒绝，已存在的测试目标保持不变。测试在内存中完成 JSON 编解码，设备文件保护与写盘另行验收。

### 排名和趋势的交互细节

手动选择日期与动态回放使用不同的相邻期。前者比较可手动选择的上一期，后者比较上一帧。名次箭头只比较两期同时出现的频道。短期榜仅含最后观测日前 30 天的可用排名日，图表为了展示基线会额外保留第 30 天的观测。缺失位置留白。跨度超过 36 天时按时间分桶，点选位置仍以真实观测为准。

## 运行证据

[对应应用提交](https://github.com/hamletroyophelia/VTuber-Now-Music/commit/8cecfd6b802363b47537a395b0d5fbc609e4875a) · [运行输出及截图校验值](CheckOutput.txt) · [SwiftUI 输入清单](SwiftUI.sha256)

### 找节目、选作品与返回

打开应用后，测试先核实有日期的节目、翻译组和预告，并确认没有显示排行第一名。以下图片来自同一份 SwiftUI 目标，使用公开选录和应用的备用封面，不含自动测试的合成数据。

| Now | 中文烤肉 | 原片和字幕组 | 直播预告 |
|---|---|---|---|
| [<img src="Images/home.png" width="190" alt="Now 节目首页">](Images/home.png) | [<img src="Images/clips.png" width="190" alt="中文烤肉">](Images/clips.png) | [<img src="Images/clip-detail.png" width="190" alt="译制版、原片和转载来源">](Images/clip-detail.png) | [<img src="Images/upcoming.png" width="190" alt="按开播顺序列出的预告">](Images/upcoming.png) |

- 直播选录为ときのそら的 `CK6R7mxtX7w`。点进[节目详情](Images/program.png)后，可收藏节目、关注成员，再到[稍后看](Images/watch-later.png)找到这次歌回。重新载入预览，原节目仍可打开，会话内的选择已清空。
- 打开烤肉看到 `yCXDwSNGUjU`。测试分别核对译制视频、原直播 `WzIIgU45u-M` 和文章 `727135`，前后翻页、切换预告和往期节目，并按[字幕组搜索](Images/program-search.png)。输入不存在的节目名检查空态，进入稍后看取消收藏后检查列表为空。

| Music | 合作曲 | 歌回 | 迷你栏 |
|---|---|---|---|
| [<img src="Images/discover.png" width="190" alt="音乐精选">](Images/discover.png) | [<img src="Images/collaboration.png" width="190" alt="合作曲及多位艺人的链接">](Images/collaboration.png) | [<img src="Images/singing.png" width="190" alt="歌回列表">](Images/singing.png) | [<img src="Images/mini.png" width="190" alt="当前选曲保留在导航栏上方">](Images/mini.png) |

- MV、[原创](Images/original-mv.png)、[翻唱](Images/covers.png)、歌回和[发行](Images/releases.png)分别检查。合作视频 `Y1OdONXfcjo` 的四位艺人都能找到主页入口。从桃鈴ねね的[歌回](Images/singing-detail.png)点进[艺人主页](Images/creator.png)，再回到发行页核对 IRyS 的 `Burning hope` 和发行方页面 `891`。
- 在「收至迷你栏」选择 `noDa7fV9yew`，切换到 [Now](Images/mini-on-now.png)，从底栏回到同一歌回，换成合作曲，再清除所选作品。稍后看仍有原来的歌回。[跨排行保留选曲](Images/mini-in-chart.png)的检查先收藏歌回，再进入 Music 排行，返回节目列表后重新展开迷你栏，核对选曲和收藏状态。页面只展示目标网址，没有取回音频、视频或由本地程序模拟播放状态。

- 在节目搜索的第 2 页，逐键输入 [`sora`](Images/typed-search.png)，打开ときのそら的节目。返回后完整搜索词仍在。再输入不存在的标题，提交搜索，清空后能回到节目列表和「关注」。
- 搜索 `Suisei` 后依次点击翻唱、原创曲和[歌回](Images/karaoke.png)，展开[作品地址](Images/official-link.png)并进入艺人主页。返回后仍能看到同一歌回。没有符合条件的作品时显示空状态。
- 已实测深色模式下的 [Now 首页](Images/home-dark.png)、[音乐精选](Images/music-dark.png)和[合作作品](Images/collaboration-dark.png)。以上截图保留了预览使用的应用自绘封面。

在预览器里，另一次测试在首张直播卡出现时立即点击，未等待后续分区。收藏后切换到「关注 → 稍后看」核对节目，再回到 Now 等待烤肉、预告和往期列表。

### 浏览和旋转

从「烤肉」进入预览器的 [Foldable 竖屏](Images/content-foldable.png)，选择 View → Rotate 变成[横屏](Images/content-rotated.png)。再点开第一条烤肉，核对出处 727135。关闭详情后切至 [Tablet](Images/content-tablet.png)，再切到 Phone 和[窄屏全窗口](Images/content-narrow.png)。每次都能看到索菲婭的标题和宵夜烤肉鋪署名。下方是同一浏览过程中的 340 × 680 预览区域。

| Now 窄屏 | Music 窄屏 |
|:--:|:--:|
| [<img src="Images/narrow-home.png" width="194" alt="窄屏直播和烤肉">](Images/narrow-home.png) | [<img src="Images/narrow-music.png" width="194" alt="窄屏 MV 和歌回">](Images/narrow-music.png) |

### 排行和个人趋势

启动先载入节目和作品。只有首次打开排行或在艺人页选择趋势，才整理随包的历史序列。共用缓存里的设备修正优先，选曲、收藏和更新过的作品目录都保留。

| Now 排行 | Now 个人趋势 | Music 排行 | Music 个人趋势 |
|---|---|---|---|
| [<img src="Images/now.png" width="190" alt="频道排行">](Images/now.png) | [<img src="Images/now-trend.png" width="190" alt="频道视频播放趋势">](Images/now-trend.png) | [<img src="Images/music.png" width="190" alt="每月听众排行">](Images/music.png) | [<img src="Images/music-trend.png" width="190" alt="每月听众趋势">](Images/music-trend.png) |

这四张图来自 Chromium 的 SwiftUI 预览。先在 Now 点「排行」，打开第一名核对「视频播放数 · 增减」。再点 Music，从作品页进入音乐排行，检查每月听众覆盖 73 个频道和个人项 1,018,525。点击预览的 Reload app 后重进 Now 排行，检查初次进入没有展开的成员，再次点击可打开同一趋势。

从[艺人页](Images/artist.png)切换到[原创曲播放数](Images/artist-originals.png)，检查不同指标的日期和数值。[只有一条序列时](Images/single-series.png)与[缺少 30 天配对时](Images/missing.png)，应用会提供其他可用入口。另验证了[共同日期对比](Images/compare.png)、[拖动定位日期](Images/cursor.png)和[查看来源](Images/sources.png)。

[日期条](Images/dates.png)在原生 iOS 中连续横向滚动。Cloud 按每组 5 天展示，向左滑可看到当前显示区域之外的日期，也能按两侧箭头翻到[较早的日期](Images/older-dates.png)。选择后再打开日期条，仍停在所选页。

### 构建与独立校验

| 核验对象 | 本次结果 |
|---|---|
| 节目源回放 [Chromium](Images/program-checks.png) 和 [WebKit](Images/webkit-program-checks.png) | 9 个来源、5 个分区、65 条内容一致，另有 14 支 MV 和 24 场歌回 |
| [Chromium 核心检查](Images/core-checks.png) 和 [WebKit 核心检查](Images/webkit-checks.png) | 两个引擎分别通过 201 项检查，另有 28 组脚本边界对照、14 组公开日期对照和 20 个游标落点 |
| 公开指标回放 [Chromium](Images/public-checks.png) 和 [WebKit](Images/webkit-public-checks.png) | 两页作品去重后 156 条，46 条原创。5 种独立指标通过缓存读回，30 秒后再次刷新没有重复请求。保留 11,164 个历史观测 |
| 工程结构 | 31 个应用 Swift 文件、2 项资源和 1 个 UI 测试文件的路径与工程引用相符。已检查方案 XML、隐私清单、图标和资源目录。应用、工具、测试及 Package 清单共 40 个 Swift 文件通过语法树检查 |
| Xcode 源码包 | ZIP 回读与 Git 中的工程、Swift 源代码、资源和 UI 测试逐字节一致。31 个应用文件与编译前记录的清单逐字节一致 |

应用的 WebAssembly 二进制 SHA-256 为 `ac1ea0228638dadd6a39db8463a5939bf6137c70cf0b90443d92128f50f259ff`，独立检查程序为 `ff06e10c857d17138db48d3ad6bc21003c10f35fa71a1ba070373d16ec30025f`，Xcode 项目源码 ZIP 为 `dcb3a953212e015e8bda63b7d578baa866cfc18510eafdbc6aa1c5aaf1e6331a`。相同源码在不同系统编译的产物可能有不同的哈希。

### 云端预览复测

两种浏览器各完成一次 10 次冷启动检查，轮换鼠标和触屏视口，每次都打开首场直播并等待「收藏到稍后看」出现。这组测试中 Chromium 156 和 Linux WebKit 26.5 均为 10/10。冷启动与下方逐项新开的页面分别统计。

| 检查 | Chromium 156 | Linux WebKit 26.5 |
|---|---|---|
| 找节目、立即打开首卡、烤肉、Music、迷你栏、选曲跨页、逐键搜索及基础排行，共 8 组 | 8/8 | 8/8 |
| 窗口变化、回放、音乐记录、作品查找、窄屏、触控、手机预设、游标、缺项和导航，共 10 组 | 10/10 | 初次 8/10，原样重跑中断的两组后均通过 |
| 深色显示 | 首页、音乐精选及两类排行，3/3 | 未列入这组 |
| 私密服务替换后复测 | 首页含 Reload app、选曲和逐键搜索，3/3 | 首页含 Reload app 和逐键搜索，2/2 |

- 两处需要修正的搜索问题来自前一个候选版本。在第 2 页输入 `sora`，回到第 1 页时输入框跟随结果重建，曾只留下 `s` 或 `so`。另一次 WebKit 触屏搜索后，输入焦点未释放，点「关注」仍停在搜索。现在只更新结果区域，用 SwiftUI 的 `FocusState` 管理输入焦点。`typing` 测试连续逐键输入，检查完整值，直接点节目、返回、清空再切页。`clips` 还会提交一次空结果搜索后前往已收藏的烤肉。两组在最终版本的两个引擎中均完成。
- 最终版本的 WebKit 扩展走查中，`touch` 在全窗口等待第一名时预览框断开，`gaps` 在进入首页前中断。两张失败画面都显示查看器停止响应。重新打开相同版本，在相同设备设置下单独重跑两组通过，没有更换数据，也没有把初次中断记为通过。早期候选版本也出现过间歇性启动失败，[记录](CheckOutput.txt)保留了这些尝试。若查看器停止响应，可选 **Reload app** 重新进入，当前预览会话内的收藏和选曲会随之清空。
- 服务更新后核对了实际载入的应用资源与本地验证版本，并用查看器的 **Reload app** 重新打开同一节目。原生工程的本地保存和系统跳转需在 Apple 设备上另测。

[预览检查脚本](../Tools/preview_checks.py)使用 Playwright 操作官方 Cloud 查看器。应用和测试程序分别编译。完成源文件哈希检查后，在 Cloud 中选择 `ios/VTuber` 运行，另选测试目标时使用本页各段的独立目录。示例中的端口替换为本地测试服务实际使用的端口。运行时从浏览器交互，测试不读取应用内部变量。

```sh
(cd ios/VTuber && sha256sum -c ../Documentation/SwiftUI.sha256)
python3 ios/Tools/preview_checks.py --port 3127 --flow typing --webkit
python3 ios/Tools/preview_checks.py --port 3127 --flow early --chromium /usr/bin/chromium
python3 ios/Tools/preview_checks.py --port 3127 --flow home --chromium /usr/bin/chromium --output /tmp/ios-home
python3 ios/Tools/preview_checks.py --port 3127 --flow mini --webkit --output /tmp/ios-mini
python3 ios/Tools/preview_checks.py --port 3127 --flow startup --starts 10 --chromium /usr/bin/chromium
python3 ios/Tools/package_source.py /tmp/VTuber-Xcode.zip --inputs ios/Documentation/SwiftUI.sha256
```

### 尚需 Apple 平台验证

Linux 的 WebKit 与 Chromium 都运行 Cloud 提供的 SwiftUI 子集，移动视口和触摸事件不能验证 iPhone 的实际速度和 Safari。当前环境无 Apple SDK、Xcode 和独立 SwiftPM。未执行 `swift test`、`xcodebuild`、10 个 [XCUITest](../UITests/VTuberUITests.swift) 场景、签名及 IPA 安装。真机还需验证远程图片与网络更新、跨启动持久化、系统外链、文件导入导出、大字体、VoiceOver、减少动态效果和旋转。预览与原生工程的差异详见[平台表](../README.md)。
