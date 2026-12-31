# VTuber Now & Music · Android

[中文总览](../README.md) · [English and installation](../README.en.md#android) · [实际测试](TESTING.md) · [界面研究与组件](REFERENCES.md) · [隐私 / Privacy](PRIVACY.md)

打开 **Now** 找直播、预告、中文烤肉和往期节目。**Music** 里有 MV、原创、翻唱、歌回和官方发行。用 **关注** 追新节目、收藏稍后看，用 **艺人** 找人、看作品或回到最近选曲。频道和音乐排行榜分别在 Now 和 Music 右上角。窗口宽度达到 700 dp，或宽度至少 520 dp 且高度不足 480 dp 时，底栏切换为可滚动的侧栏。

<a id="preview-033"></a>
## 0.3.3-preview · 从切片追到直播

在 Now 点「烤肉」，打开索菲婭和朋友们的切片。可以直接跳到译制视频、看字幕组的文章，或沿「查看原直播」找到出处。向下滑到百灯キョーコ，点爱心。回到「关注」，同一位成员的两条烤肉和一场预告会出现在一起。搜索「百灯响子」「百燈響子」或「Hyakuto Kyoko」都能找到她的节目。

到 Music 看 MV、原创、翻唱、整场歌回和官方发行。点作品可以找合作艺人。「选作当前曲目」会把作品放到迷你栏。切回 Now 再点它，可在 YouTube 或 YouTube Music 打开。应用只保留选曲和官方入口，实际播放由平台负责。

[安装试用包](#安装与操作) · [新版运行画面](verification/0.3.3/README.md) · [核对测试和签名](TESTING.md#preview-033) · [频道依据](core/data/README.md#从烤肉找到参与者)

- 竖屏先看节目卡，更新状态和重试放在它下方。矮横屏把标题和艺人放到封面旁。向下浏览时，快照时间离开列表可见区域后会出现在顶部。
- 「查看全部」分别打开中文烤肉、预告、往期或对应的音乐分类。切换类别不需要先打开排行。
- [0.3.2 全新安装与合作成员](verification/0.3.2/README.md)和[0.3.1 横屏升级](verification/0.3.1/README.md)留有前两版的运行记录。
- 打开「稍后看」或尚未关注成员的「关注动态」时，直接读取本机内容。关注成员后会继续按有效期检查节目源。
- 本版沿用应用 ID `dev.roy.vtuber`，版本代码为 `7`。预览 APK 单独交付，可按[源代码构建步骤](#构建)在本地编译。下方 0.1.1 是历史公开版本。

### English

Start in Now → 烤肉 to find a translated clip. Open its translator's article, visit the original stream when the source is known, or follow a guest to see their other appearances. Search for “Hyakuto Kyoko” to find the two clips and upcoming show in this snapshot. Music groups MVs, originals, covers, karaoke streams and official releases. A compact bar keeps your pick when you switch tabs. Playback opens on the official platform.

The phone guide puts the program before the update status. In landscape the title and credits sit beside the cover. Watch Later and an empty Following list work locally. [View the new screenshots](verification/0.3.3/README.md), [install the preview](#安装与操作) or [build it](#构建). This Chinese-language branch uses Rust and native Jetpack Compose for Android 8+. The preview APK is signed with the existing Android Debug certificate.

<details>
<summary>0.3.0 的节目入口、画面与操作</summary>

<a id="preview-030"></a>
## 0.3.0-preview · 节目与音乐

开发分支 `android/content-home` 使用 `dev.roy.vtuber`，版本代码 `4`。仓库以往的 Release 和 Scripting 安装方式保持原样。本版的试用包单独交付，也可以按[本地构建步骤](#构建)生成。

| 直播和烤肉 | 烤肉列表 | 音乐精选 | 歌回与迷你栏 |
|:---:|:---:|:---:|:---:|
| [<img src="verification/0.3.0/app28-home.png" width="186" alt="直播和烤肉">](verification/0.3.0/app28-home.png) | [<img src="verification/0.3.0/app28-clips.png" width="186" alt="烤肉列表">](verification/0.3.0/app28-clips.png) | [<img src="verification/0.3.0/app28-music.png" width="186" alt="音乐精选">](verification/0.3.0/app28-music.png) | [<img src="verification/0.3.0/app28-mini.png" width="186" alt="歌回与迷你栏">](verification/0.3.0/app28-mini.png) |

在 Android 9 模拟器上从 0.2.0 升级后截取。受网络环境限制，页面按采集时间显示公开选录，使用应用绘制的备用图。点图可放大。另有 [Android 15 深色模式](verification/0.3.0/README.md#深色模式下选一场歌回)与 [Android 8.0 宽屏全新安装](verification/0.3.0/README.md#wide)的实测及问题记录。

| 入口 | 能做什么 |
|---|---|
| Now | 看节目标题、艺人、当地开播时间及采集时的直播状态。点「完整日程」查看日程列表。是否仍在播、是否允许回放以 YouTube 为准 |
| 中文烤肉 | 查找译制组或艺人。译制视频、字幕组文章和有明确标注的原直播分别跳转 |
| Music | 看最新 MV、原创、翻唱、整场歌回及官方发行。合作曲保留多位艺人。选择当前曲目后可收起到迷你栏，再打开官方播放选项 |
| 关注 | 看关注艺人的节目与作品。点「稍后看」找已收藏的内容，重新启动后仍保留 |
| 艺人 | 在节目、歌曲、发行和趋势之间切换。从直播或烤肉点艺人先看节目，从歌曲进入先看作品，从排行进入先看趋势 |

初次打开可以浏览 2026-12-29 的[公开选录](core/data/README.md)，含 40 条直播、预告和往期节目，20 条中文烤肉、5 条发行和 451 个不同的视频作品。所有照片和缩略图按需加载，图片不可用时显示应用自己的备用封面。首次打开首页只检查当前频道的内容来源，完整艺人榜单在进入排行时按需更新。

音乐与视频由 YouTube、YouTube Music 或发行方提供。迷你栏在本次使用中跨页面保留选曲。重新打开应用后，可在「艺人 → 最近选择」找到之前的作品。点官方入口才会发起系统跳转。应用不在后台播放、下载或提取声音。

[模拟器截图](verification/0.3.0/README.md) · [验包与测试](TESTING.md#preview-030) · [如何核对来源](core/data/README.md)

### English

On `android/content-home`, Now opens on a live guide with upcoming broadcasts, translated clips and past shows. Music groups MVs, original songs, covers, karaoke streams and official releases. Follow creators or bookmark individual programs. The compact bar keeps your selection across tabs and hands off playback to an official app or website. Find previous picks under 艺人 → 最近选择. Charts and trends remain available from the 排行 action. The interface is in Simplified Chinese. This Android 8+ evaluation build uses the existing Android Debug certificate. The device gallery includes a [fresh installation with no imported cache](verification/0.3.0/README.md#wide) on an 800 × 600 dp display and a dark mode walkthrough on Android 15. See [build steps](#构建), [privacy](PRIVACY.md#english) and [device evidence](verification/0.3.0/README.md).

</details>

<a id="preview-020"></a>
<details>
<summary>0.2.0-preview 保留的排行、回放和艺人对比功能</summary>

前一版构建版本代码为 `3`，应用 ID 为 `dev.roy.vtuber`。已发布的 0.1.1 下载地址保留在下方。下列交互可以从 0.3.0 的「排行」进入。

- **只看关注**　点榜单日期下的爱心可筛选关注的艺人。Now 和 Music 分开记住本次使用的筛选，搜索在筛选结果内生效。数字、名次、升降与进度条仍取自全榜。没有关注时可从空白页进入艺人列表。
- **选定榜期**　点日期卡片上的日期，按月浏览当前指标与排序下可查看的日期和全榜实测人数。左右箭头直接前往有记录的上一个月或下一个月。没有记录的日期不会出现，昨日沿用值单列。选择日期会保留搜索和关注筛选。若要查看更早的月份，请先将榜单范围切到「全部日期」。
- **近期覆盖**　公开数据可能分批更新。若最新一期实际有记录的人数不足近 30 天峰值的 60%，日期区下方会显示人数，可点按查看记录人数最多的一期。相同时选最近一天。再次点按回到最新一期。只统计此指标和排序方式可用的实际观测，不把沿用的昨日 MV 播放数计入当天人数。不会重写回放或把历史标成今天。
- **同日对比**　点开艺人，在趋势页点「对比」。选择器按本地共同记录天数排序，已关注的艺人优先。搜索可用名称、别名或频道 ID。选择后按需更新来源。切换「总量」与「较首日增减」，拖动或点左右键查看同一天的数值及差值。上方圆点代表当前艺人，下方方块代表对比艺人。差值为上方减下方。
- **查看当日全榜**　选定观测日后点图表下方的按钮，即可打开对应 Now 或 Music 的总量榜并定位到当前艺人。此操作会清除目标榜的搜索和只看关注，必要时展开全部日期。若想保留原榜筛选和位置，请用返回键。

Music 的每月听众和关注者数据已[迁到 GitHub Pages](https://kunesj.github.io/holo-spotify-stats/)。0.1.1 的旧地址会跳转到网页，无法再更新这两项。新版本直接请求新的 JSON 地址。来源已预告将停止采集，未公布确切日期。榜期和趋势均以实际观测日为准，历史数据仍可查看。

[版本测试](TESTING.md#preview-020) · [模拟器原图](verification/0.2.0/README.md)

</details>

## 安装与操作

**本分支**支持 Android 8.0 及以上的 `arm64-v8a` 和 `x86_64` 设备。试用包沿用 Android Debug 证书。先核对 [APK 的 SHA-256 和证书](TESTING.md#preview-033)，再用系统安装器打开文件。签名不一致时请保留原应用和数据。也可通过 ADB 安装到自己的测试设备。

```bash
sha256sum -c VTuber-Now-Music-0.3.3-preview.apk.sha256
adb install -r VTuber-Now-Music-0.3.3-preview.apk
```

<details>
<summary>旧版下载、排行操作和其他组织的数据源</summary>

1. 从[Android 预览版](https://github.com/hamletroyophelia/VTuber-Now-Music/releases/tag/android-v0.1.1-preview)顶部的下载区获取 APK 和 `SHA256SUMS`，核对哈希。发布文件位于[该版本标签的 android/distribution](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/android-v0.1.1-preview/android/distribution)，只打算编译的开发者请选 Source ZIP。要求 Android 8.0 及以上，设备支持 `arm64-v8a` 或 `x86_64`。可直接用系统安装器打开，或运行 `adb install -r VTuber-Now-Music-0.1.1-preview.apk`。
   从本仓库的 0.1.0-preview 升级时直接安装，保留缓存与关注。若设备提示签名冲突，请先核对安装来源和证书，避免误删本地数据。
2. 进入 Now → 排行看订阅数，切换到视频播放。点日期区的播放键回放排行，左右滑动、拖动滑块或点方向键逐期查看。选择「总量」旁的菜单切换 7 天或 30 天增量。首次更新会逐个请求频道，可以停止，已完成的记录会保留。
3. 点榜单行，查看对应艺人在该日之前的观测。拖动曲线或点左右键查看数值，在「总量」与「较首日增减」间切换。也可以在同一页切换频道和音乐指标。点返回保留原来的日期、筛选和列表位置。
4. 切到 Music，打开艺人后选「歌曲」。可筛选原创、翻唱、歌回、全部。每页 3 条。选择作品会打开播放选项，可以收起为底栏、换曲或关闭。只有点击官方入口才会打开外部应用或浏览器。播放、全屏、可用曲目、起播时间及地区限制由平台决定。底栏只记录选曲，不显示未经确认的播放状态。
5. 默认 Hololive 的公开页面不需要密钥。只有在需要其他组织、直播场次/时长或更多带时间点的演出时，才需在右上角「组织与数据源」输入自己的 Holodex API 密钥。密钥仅用于当前应用进程，支持主动清除。部分接口可用性取决于账号权限。不要在 Issue、日志或截图中公开密钥。

`dev.roy.vtuber` 是 Android 应用 ID。已发布的 `0.1.1-preview` 版本代码为 `2`。预览构建启用 R8 和资源压缩，关闭调试，使用 Android Debug 证书签名。当前没有配置正式签名。不同签名无法原地更新，卸载或清除应用数据会移除本地历史与关注。请先核对所装版本的签名。

</details>

<details>
<summary>排行指标、时间窗口和跨日对比</summary>

| 页面 | 数值 | 变化与历史 |
|---|---|---|
| Now | YouTube 频道订阅数、频道视频累计播放数 | 7 天或 30 天的实际差值。只有公开月报的期末总值与同日观测一致时才使用其 30 天变化，后续当天的其他来源更新不会拆散这对数字。 |
| Now · 直播统计 | 已结束的直播场次、已知时长 | Holodex 按开始时刻统计最近 7 或 30 天，按视频 ID 去重。无时长的场次不补零，时长合计有缺项时标为下限。 |
| Music | Spotify 每月听众、关注者、原创 MV 累计播放数 | 30 天差值。听众是观测日的滚动月听众。关注者是 Android 增加的独立序列。原创只计显式分类的作品，含合作，按视频 ID 去重。 |
| 艺人趋势 | 所选指标的逐日观测或相对首条的差值 | 选中排行日期时以该日为截止日。近月图包括第 30 天前的基准点。虚线表示中间没有观测，选择会吸附到有值的日期。 |

- 对比图沿用当前艺人的趋势截止日和指标，两条线仅保留双方同日实测的交集，使用共同的纵轴刻度。相对增减按各自在第一个共同日期的实测值计算。只有一个共同日期时显示总量，无共同日期时不画线。跨越缺测日的连线使用虚线。频道订阅、视频播放、每月听众、音乐关注者和原创 MV 可分别比较。没有相应艺人标识时无法选择该来源。
- 统计日使用来源的日历日期。设备新采集的日快照按 UTC 归档。日程把带时区的时间解析为绝对时刻，再用设备时区显示。榜单近月覆盖最新日及之前 29 天，全部日期保留可用历史。
- 缺少基准日时不计算增量。原创新采集的首日只有一个点。分批刷新时只有最新一期的原创总量榜可以标明并沿用昨日实测值，这一行没有增量。
- 分数降序，同分按频道 ID 排列。只在相邻两期都有数据的艺人之间计算名次变化。搜索显示原榜名次。自动回放与原脚本一致，最多取 31 帧，每步 850 毫秒。太稀疏的中间日期仍可手动访问。
- 榜单和个人趋势复用了原项目的指标定义。[Rust 实现](core/src/rank.rs)和[跨语言测试](tools/parity.cjs)分别对照 [Now 排行](../scripts/vtuber-now/ranking.tsx)、[Now 趋势](../scripts/vtuber-now/trend.tsx)、[Music 排行](../scripts/vtuber-music/ranking.tsx)及 [Music 趋势](../scripts/vtuber-music/musicTrend.tsx)。Android 默认先显示最新一期总量，点击播放才启动回放。查看艺人详情时，向上滚动让头像离开屏幕，顶栏会显示当前艺人，点标题可回到资料区。

</details>

<a id="data"></a>
## 数据与缓存

| 来源 | 使用范围 | 正常刷新间隔 |
|---|---|---|
| [官方节目表](https://schedule.hololive.tv/lives/hololive) 与 [VSTATS](https://www.vstats.jp/) | 日程和直播状态，只按同一视频 ID 补全标题 | 5 分钟 |
| [Holo Clips](https://holo-clips.com/feed/) | RSS 前两页的中文烤肉、字幕组、出处与明确标注的原片 | 30 分钟 |
| [CHART LOG 新 MV](https://vtuber.lunaety.com/new/) 与[歌回](https://vtuber.lunaety.com/singing/) | 按艺人标识和视频 ID 补充作品，未把省略单位的播放量写入历史 | 1 小时 |
| [官方音乐发行](https://hololive.hololivepro.com/en/music/feed/) | 音乐发行公告、官方地址与封面路径 | 12 小时 |
| [DigitalCreators](https://digitalcreators.jp/) | 频道概览 `/channel/ja/{channelId}/` 的日期、订阅、播放及月报。仅接受同 ID 的站内规范地址跳转。校验页面身份、数组长度及日期。 | 12 小时 |
| [Hololive Spotify Stats](https://kunesj.github.io/holo-spotify-stats/) 的 [stats.json](https://kunesj.github.io/holo-spotify-stats/stats.json) | 第三方公开观测，按 Spotify artist ID 匹配。缺失或未核实的艺人不纳入。 | 24 小时 |
| [VTUBER CHART LOG](https://vtuber.lunaety.com/v/) | 艺人页及歌曲列表，校验频道、分类、分页和计数。最多 10 页，分页不完整不生成当日累计。歌回条目为整场录播。 | 目录 7 天，曲目 12 小时 |
| [hololive 公式艺人页](https://hololive.hololivepro.com/en/talents/) 与[官方日程](https://schedule.hololive.tv/) | 成员身份、公开头像地址、发行页面及正在直播或即将开播的场次。 | 发行 24 小时，日程 55 秒，直播标记超过 30 分钟失效 |
| [Holodex](https://holodex.net/) 及 [Musicdex](https://github.com/HolodexNet/Musicdex) | 可选 v2 接口 `channels`、`live`、`videos`、`songs/latest` 与 `musicdex/elasticsearch/search`。后两项按原项目的公开客户端协议实现，服务方可能调整。 | 名单 24 小时，完整直播记录 30 分钟，部分记录 5 分钟，演出 10 分钟 |

[频道目录](core/data/hololive.tsv)随 APK 分发，包含名称、别名、频道 ID、官方艺人页和公开数据源的对应关系、颜色和头像路径。相同频道合并为一项，无法确认的对应关系留空。没有内置排名、听众数、歌曲文件或图片。首次联网获取数据需要时间，来源更新延迟和覆盖范围会影响入榜人数。演出按视频 ID 加起始秒去重，支持同一场歌回的多个时间点，分类不明的条目保留在「全部」。

刷新失败保留已验证的历史，超出缓存时效会触发更新。限流时遵从 `Retry-After`，连续无法联网会停止本轮排行更新。节目单、烤肉、新曲、歌回和发行独立刷新，某个来源不可用时仍可查看先前的条目和时间。各组织的文件隔离存放，页面或组织变更会丢弃上一次尚未提交的网络响应。头像和封面按需加载，单张上限 3 MiB，缓存最多 240 张、24 MiB。不可用时用本地绘制的图标。

## 构建

如需复现 0.1.1，请下载[发布时的独立源码包](https://raw.githubusercontent.com/hamletroyophelia/VTuber-Now-Music/refs/tags/android-v0.1.1-preview/android/distribution/VTuber-Now-Music-0.1.1-preview-source.zip)。对比[首发版](https://github.com/hamletroyophelia/VTuber-Now-Music/releases/tag/android-v0.1.0-preview)，0.1.1 修正窄屏下的页标题、回放日期和歌曲播放次数，大字号下的筛选与回放操作会按宽度分行。[升级实测和验包结果](TESTING.md#preview-011)包含原始截图和校验步骤。

Linux x86-64 或 macOS，Bash、JDK 17、Android SDK 命令行工具、Rust ≥ 1.88 和 Python 3。实测版本见[测试记录](TESTING.md)。先从 [Android 官方下载页](https://developer.android.com/studio#command-tools)安装命令行工具，用 [rustup](https://rustup.rs/) 安装 Rust，并按本机实际路径设置 `JAVA_HOME` 和 `ANDROID_HOME`。

```bash
# 从仓库根目录开始
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
sdkmanager "platform-tools" "platforms;android-35" "build-tools;35.0.0" "ndk;28.2.13676358"
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
rustup target add aarch64-linux-android x86_64-linux-android
cd android
./gradlew :app:assemblePreview
./tools/verify-apk.sh app/build/outputs/apk/preview/app-preview.apk
adb install -r app/build/outputs/apk/preview/app-preview.apk
```

测试覆盖升级前，可以给验包脚本传入已核实的上一个版本作为第二个参数。它会检查两个包的应用 ID 和签名证书相同，并确认新版本代码更大。请使用同一签名身份构建的安装包，另一台机器自动生成的 Debug 证书通常不相同。

```bash
./tools/verify-apk.sh app/build/outputs/apk/preview/app-preview.apk /path/to/previous-preview.apk
```

GitHub 下载的 ZIP 若丢失执行位，可先在 `android/` 下执行 `chmod +x gradlew tools/*.sh`。Gradle Wrapper 使用 8.11.1 并校验发行包哈希。`assembleDebug` 生成可调试版本。`assembleRelease` 使用独立的未签名配置，仓库中没有生产密钥。构建会下载 AndroidX、Rust 和 JVM 依赖，无需 Node 或 Holodex 密钥。运行 TypeScript 对照测试时另需 Node 和 TypeScript。

## 代码导览

- [core/src](core/src) 是 Rust 核心。[guide](core/src/guide.rs) 负责分类、合作署名、过滤、稍后看与去重。`sources` 和 `sync` 获取、解析及核验元数据。`cache` 管理历史、关注和选曲。`rank` 计算排序、回放、变化和图表坐标。`session` 维护请求、分页及交互状态。
- [bridge.rs](core/src/bridge.rs) 给 [Compose](app/src/main/java/dev/roy/vtuber) 提供 `dispatch`、`work`、`artwork` 三个 JNI 入口。界面发送操作并渲染 Rust 的快照，耗时请求在后台执行。Kotlin 负责平台生命周期、动态主题、触摸与读屏语义、图片解码和系统跳转。
- [构建脚本](tools/build-rust.sh) 为两个 ABI 分别编译 Rust，构建产物只进入生成目录。[验包脚本](tools/verify-apk.sh)检查证书、包名、ABI、JNI 导出、ZIP 及 ELF 对齐与资源类型。[测试说明](TESTING.md)包含真实设备入口和离线测试命令。

## 许可和声明

社区独立项目，与艺人、所属团体、平台及 Holodex 没有官方关联。应用免费访问公开元数据，来源可能改动或停止提供服务，准确性和可用性以各来源为准。使用 Holodex 须遵守其[许可及免责说明](https://docs.holodex.net/#section/LICENSE)。作品、图片、商标和数据的权利归各自权利人。应用不提取或分发音视频，不替代平台的授权、广告和地区检查。

[第三方软件许可全文](app/src/main/assets/third-party.txt)也可以从应用的「组织与数据源」离线打开。[参考项目与许可](REFERENCES.md)列出借鉴思路的来源。原 [Scripting 第三方声明](../THIRD_PARTY_NOTICES.md)单独保留。仓库没有统一的软件许可文件，不能从第三方依赖许可推断项目自身的再授权条款。
