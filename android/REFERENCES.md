# 交互设计与选型记录 · Android design references

核查于 2026-12-26。实拍目录只收录本项目安装后运行的画面。下列产品的截图和公开演示用于观察交互，原图、品牌资源和音乐均未加入安装包。Google Play 页面会随地区和版本变化。这里区分画面能证明的布局、帮助中心说明的行为，以及我们自己的实现。

## 从观察到实现

| 观察对象 | 可核实的交互 | 在 VTuber Now & Music 中的应用 |
|---|---|---|
| [YouTube Android 官方图集](https://play.google.com/store/apps/details?id=com.google.android.youtube)，[官方迷你播放器动图](https://blog.youtube/news-and-events/youtube-features-and-updates-2024/)，[折叠、展开与关闭](https://support.google.com/youtube/answer/9162927?co=GENIE.Platform%3DAndroid&hl=en) | 宽视频卡片与频道信息分层，主题页顶部保留搜索。播放页收起后可以继续浏览，浮窗有独立关闭操作。 | 日程按开播状态、时间和频道排列。每条曲目有标题、分类、日期和独立播放入口。选曲栏始终留在导航上方，避免盖住榜单的拖动区。 |
| [Apple Music Android 官方图集](https://play.google.com/store/apps/details?id=com.apple.android.music)，[Apple 的 Android 操作指南](https://support.apple.com/en-us/109355)，[7.0 搜索、艺人和深色界面实拍](https://9to5google.com/2026/10/30/apple-music-7-0-redesign/) | 方形唱片、艺人视觉区、紧凑的列表和导航上方的当前曲目有不同层级。搜索在独立页面，点底部曲目可进入播放界面。 | 以头像和艺人名连接排行与详情。发行保留方形封面，视频使用宽幅展示。选曲栏可展开查看完整标题、来源、时间点和上一首或下一首。搜索保留在本页并按艺人或 ID 过滤。 |
| [YouTube Music Android 官方图集](https://play.google.com/store/apps/details?id=com.google.android.apps.youtube.music)，[播放界面演示](https://blog.youtube/news-and-events/celebrating-10-years-of-youtube-music/)，[探索与搜索](https://support.google.com/youtubemusic/answer/13401025)，[榜单定义](https://support.google.com/youtubemusic/answer/9014376) | 深色首页上方是横向筛选，下方同时有唱片与紧凑歌曲行。全屏页突出当前作品，导航和选曲栏由不同层承载。艺人、歌曲、视频对应不同统计对象。 | 仅在 Music 显示听众、关注者和原创播放。分类可在同一艺人内直接切换。醒目的作品区下方给出 YouTube 与 YouTube Music 两个官方入口。排行榜算法来自本仓库的 TypeScript，数据来源见[数据说明](README.md#data)。 |

本轮查阅了上述 Android 商店实图、产品帮助和界面演示。在本项目的无账号模拟器中只安装了 VTuber Now & Music 及测试 APK。未对另外三款商业应用做登录、播放或性能实测，也没有将静态图当作过渡动画的证据。

## 组件核查

以下链接指向审阅时的源文件或版本，日期是 GitHub 在核查时返回的最近推送日期。仓库当时均未归档。SDK 数字是所查示例或模块的最低 API 与编译 API，不能推断为本应用的最低版本。参考实现均未整包引入。

| 组件和直接来源 | 许可、维护与兼容性 | 采用范围 |
|---|---|---|
| AndroidX 官方 Material 3 [导航栏](https://github.com/androidx/androidx/blob/81a15b38f0c76e5c8f3c242ba72e4bcda1daaa32/compose/material3/material3/samples/src/main/java/androidx/compose/material3/samples/NavigationBarSamples.kt)、[滑块](https://github.com/androidx/androidx/blob/81a15b38f0c76e5c8f3c242ba72e4bcda1daaa32/compose/material3/material3/samples/src/main/java/androidx/compose/material3/samples/SliderSamples.kt)、[搜索](https://github.com/androidx/androidx/blob/81a15b38f0c76e5c8f3c242ba72e4bcda1daaa32/compose/material3/material3/samples/src/main/java/androidx/compose/material3/samples/SearchBarSamples.kt)、[底部面板](https://github.com/androidx/androidx/blob/81a15b38f0c76e5c8f3c242ba72e4bcda1daaa32/compose/material3/material3/samples/src/main/java/androidx/compose/material3/samples/BottomSheetSamples.kt) | [Apache 2.0](https://github.com/androidx/androidx/blob/androidx-main/LICENSE.txt)，12-24。实际解析的 Material 3 为 1.3.2，Compose Foundation 和 Animation 为 1.8.2。 | 使用 NavigationBar、NavigationRail、FilterChip、Slider 与 ModalBottomSheet。滑轨和滑块通过现有插槽定制。搜索使用 OutlinedTextField 和 FocusRequester，不依赖新版本实验搜索组件。 |
| Google [Reply](https://github.com/android/compose-samples/blob/924e1b5587f54f1a8b48c39aee0f30c2f503f97d/Reply/app/src/main/java/com/example/reply/ui/ReplyApp.kt)，[JetLagged 心率图](https://github.com/android/compose-samples/blob/924e1b5587f54f1a8b48c39aee0f30c2f503f97d/JetLagged/app/src/main/java/com/example/jetlagged/heartrate/HeartRateGraph.kt)，[Jetsnack 导航](https://github.com/android/compose-samples/blob/924e1b5587f54f1a8b48c39aee0f30c2f503f97d/Jetsnack/app/src/main/java/com/example/jetsnack/ui/JetsnackApp.kt)，[Jetcaster 播放页](https://github.com/android/compose-samples/blob/924e1b5587f54f1a8b48c39aee0f30c2f503f97d/Jetcaster/mobile/src/main/java/com/example/jetcaster/ui/player/PlayerScreen.kt) | [Apache 2.0](https://github.com/android/compose-samples/blob/924e1b5587f54f1a8b48c39aee0f30c2f503f97d/LICENSE)，12-21。[示例版本目录](https://github.com/android/compose-samples/blob/924e1b5587f54f1a8b48c39aee0f30c2f503f97d/Reply/gradle/libs.versions.toml) 中最低 24，编译 37。 | Reply 的列表与返回路径、JetLagged 的绘图与光标、Jetsnack 的共享布局、Jetcaster 的封面连续性。使用 SharedTransitionLayout 和 sharedElement，作用域仅覆盖列表与艺人详情，键为频道 ID。 |
| [Now in Android 主题](https://github.com/android/nowinandroid/blob/2982e63cb691ad49cd009aab43dc206fee6699c2/core/designsystem/src/main/kotlin/com/google/samples/apps/nowinandroid/core/designsystem/theme/Theme.kt)，[导航](https://github.com/android/nowinandroid/blob/2982e63cb691ad49cd009aab43dc206fee6699c2/core/designsystem/src/main/kotlin/com/google/samples/apps/nowinandroid/core/designsystem/component/Navigation.kt) | [Apache 2.0](https://github.com/android/nowinandroid/blob/2982e63cb691ad49cd009aab43dc206fee6699c2/LICENSE)，12-25。[最低 24，编译 37](https://github.com/android/nowinandroid/blob/2982e63cb691ad49cd009aab43dc206fee6699c2/build-logic/convention/src/main/kotlin/com/google/samples/apps/nowinandroid/KotlinAndroid.kt)。 | 系统明暗色，Android 12 起根据系统动态色选 primary 与 tertiary。旧设备以蓝色和玫红区分两个榜单。重复使用同一套行、选择器、图例与空状态。 |
| [Google AdaptiveJetStream](https://github.com/android/adaptive-apps-samples/blob/fd63bdc8ea013a526d8f651c1c52ba1b428bf257/AdaptiveJetStream/jetstream/src/main/java/com/google/jetstream/presentation/app/withNavigationSuiteScaffold/AppWithNavigationSuiteScaffold.kt) | [Apache 2.0](https://github.com/android/adaptive-apps-samples/blob/fd63bdc8ea013a526d8f651c1c52ba1b428bf257/LICENSE.md)，12-25。[示例最低 28，编译 36](https://github.com/android/adaptive-apps-samples/blob/fd63bdc8ea013a526d8f651c1c52ba1b428bf257/AdaptiveJetStream/jetstream/build.gradle.kts)。 | 参考导航目的地的单一来源。小于 700 dp 用底栏，宽窗口用侧栏，共用同一状态。 |
| [Race Control 排名行](https://github.com/Race-Control-HQ/Race-Control/blob/c183e0da54cfbc3981f132d753888a00313676bc/RaceControlAndroid/app/src/main/java/com/owlmedia/racecontrol/feature/standings/StandingsScreen.kt) 和 [排名变化视图](https://github.com/Race-Control-HQ/Race-Control/blob/c183e0da54cfbc3981f132d753888a00313676bc/RaceControlAndroid/app/src/main/java/com/owlmedia/racecontrol/feature/standings/StandingsEvolutionView.kt) | [MIT](https://github.com/Race-Control-HQ/Race-Control/blob/c183e0da54cfbc3981f132d753888a00313676bc/LICENSE)，12-21。[最低 26，编译 37](https://github.com/Race-Control-HQ/Race-Control/blob/c183e0da54cfbc3981f132d753888a00313676bc/RaceControlAndroid/app/build.gradle.kts)。 | 分离名次、数值、间距条与历史。以 stable key 和 animateItem 移动，同一帧组固定比例。新增或缺席艺人不会造成其他人的虚假升降。 |
| [Vico 3.4.0](https://github.com/patrykandpatrick/vico/tree/v3.4.0)，[标记](https://github.com/patrykandpatrick/vico/blob/96bbb6f75be049f5f4c2b48ac30adc6a1ec50c39/sample/shared/src/commonMain/kotlin/com/patrykandpatrick/vico/sample/charts/Marker.kt) 与 [线条渐显示例](https://github.com/patrykandpatrick/vico/blob/96bbb6f75be049f5f4c2b48ac30adc6a1ec50c39/sample/shared/src/commonMain/kotlin/com/patrykandpatrick/vico/sample/charts/RevealLineChart.kt) | [Apache 2.0](https://github.com/patrykandpatrick/vico/blob/v3.4.0/LICENSE)，12-22。[最低 24，编译 37](https://github.com/patrykandpatrick/vico/blob/v3.4.0/buildSrc/src/main/kotlin/Versions.kt)。 | 审阅示例的 rememberMarker 和动画方式。图形坐标、观测间断与选点由 Rust 计算，Compose Canvas 绘制，未引入图表运行库。 |
| [PixelPlayer 播放面板语义](https://github.com/PixelPlayerHQ/PixelPlayer/blob/daf781fc95ca70c2de99ca51b50c51b352443b28/app/src/main/java/com/pixel/player/presentation/components/PlayerSheetSemantics.kt)，[隐藏交互](https://github.com/PixelPlayerHQ/PixelPlayer/blob/daf781fc95ca70c2de99ca51b50c51b352443b28/app/src/main/java/com/pixel/player/presentation/components/scoped/MiniPlayerDismissGestureHandler.kt) | [GPL 3.0](https://github.com/PixelPlayerHQ/PixelPlayer/blob/daf781fc95ca70c2de99ca51b50c51b352443b28/LICENSE)，12-25。[最低 30，编译 37.1](https://github.com/PixelPlayerHQ/PixelPlayer/blob/daf781fc95ca70c2de99ca51b50c51b352443b28/app/build.gradle.kts)。 | 仅观察展开、收起和关闭的区分。独立实现，未复制代码、资源或依赖。 |
| [AndroidX Media3 Compose 官方长视频示例](https://github.com/androidx/media/blob/c2ad13e8f34b72c4b4bf63bfa0af811e0f129e14/demos/compose/src/main/java/androidx/media3/demo/compose/layout/LongFormPlayerScreen.kt) | [Apache 2.0](https://github.com/androidx/media/blob/c2ad13e8f34b72c4b4bf63bfa0af811e0f129e14/LICENSE)，12-24。[最低 23，编译 36](https://github.com/androidx/media/blob/c2ad13e8f34b72c4b4bf63bfa0af811e0f129e14/gradle/libs.versions.toml)。 | 真实 Player 状态可以驱动 rememberPlayPauseButtonState。本应用仅有作品标识，使用官方 HTTPS ACTION_VIEW。全屏播放、进度、权限和地区限制由平台控制。未使用 Media3 播放 YouTube 链接。 |

## 从实拍定位代码

| 要验证的交互 | 参考项目与组件 | 本应用里的操作结果 |
|---|---|---|
| 主导航与搜索 | Reply、AdaptiveJetStream、Now in Android 的导航与主题，对应 [MainActivity.kt](app/src/main/java/dev/roy/vtuber/MainActivity.kt) 和 [Design.kt](app/src/main/java/dev/roy/vtuber/Design.kt) | 由同一组选项构建底栏和侧栏。切换榜单分别保留滚动位置。点放大镜在当前页按名称或频道 ID 查询。[横向列表](screenshots/wide-list.png) · [深色艺人页](screenshots/android15-artists.png) |
| 排名和回放 | YouTube Music 的分类层级、Race Control 的排名行、Material 3 的 `Slider`，对应 [Board.kt](app/src/main/java/dev/roy/vtuber/Board.kt) 和 [rank.rs](core/src/rank.rs) | 先选指标，再选总量或增量。第 8 期第 5 名下方的「↑1」指比上一期上升一位。右侧绿色数值表示听众变化。[回放第 8 期](screenshots/music-replay.png) · [7 天增长榜](screenshots/now-growth.png) |
| 艺人详情与返回 | Apple Music 的艺人信息层次、Jetsnack 的共享过渡，对应 [Motion.kt](app/src/main/java/dev/roy/vtuber/Motion.kt) | 列表头像与详情头像使用同一频道 ID。进入详情后回放暂停，点返回复用列表位置。`sharedArtistTransitionKeepsTheRightChannel` [测试](app/src/test/java/dev/roy/vtuber/ComposeTest.kt)逐步验证进入和返回。 |
| 趋势与缺测 | JetLagged 的绘图、Vico 的标记方式，对应 [ArtistPage.kt](app/src/main/java/dev/roy/vtuber/ArtistPage.kt) 的 `Plot` | 日期按实测间隔排列。拖到缺测区间只会选中已有记录，也可点箭头或用无障碍操作切换。[频道播放](screenshots/now-trend.png) · [每月听众](screenshots/music-trend.png) |
| 作品卡片和日程 | Apple Music 的方形封面、YouTube 的视频层级，对应 [Player.kt](app/src/main/java/dev/roy/vtuber/Player.kt) 和 [Library.kt](app/src/main/java/dev/roy/vtuber/Library.kt) | 在艺人页切换原创、翻唱、歌回或全部。展开作品才显示完整播放入口。日程按直播状态显示独立的外链。[分类](screenshots/music-cover.png) · [日程](screenshots/android15-live.png) |
| 收起、切换、交给官方播放 | YouTube 的独立关闭操作、YouTube Music 的作品面板、Jetcaster 和 PixelPlayer 的状态分层，对应 `MiniPlayer` 与 `TrackSheet` | 从[播放选项](screenshots/play-options.png)收起到[选曲栏](screenshots/mini-player.png)，仍可换曲或关闭。选择播放平台后，[设备测试](app/src/androidTest/java/dev/roy/vtuber/AppEntryTest.kt)在系统边界核对官方 URL。全屏播放页由外部服务提供。 |

## 0.2.0 的榜期选择和对比

榜期和对比沿用原有的 Material 3 和 Compose Foundation 依赖。没有引入第三方播放器或绘图引擎。可对照[本版实拍](verification/0.2.0/README.md)与下列实现。

| 场景 | 组件选择 | 交互 |
|---|---|---|
| 想看人数较多的一期 | [CalendarSheet.kt](app/src/main/java/dev/roy/vtuber/CalendarSheet.kt) 使用 [ModalBottomSheet](https://developer.android.com/develop/ui/compose/components/bottom-sheets) 和 [LazyColumn](https://developer.android.com/develop/ui/compose/lists) | 单月只列有记录的日期，每行标出人数。若某月没有记录，翻页直接跳过。返回时保留原榜的关注筛选 |
| 想选一位有同期数据的艺人 | [Comparison.kt](app/src/main/java/dev/roy/vtuber/Comparison.kt) 的搜索框与按频道 ID 区分的列表 | 关注置顶，显示共同记录天数，区分本地缺数据和日期不重合。搜索不影响榜单原有关键字 |
| 两条曲线如何区分 | [ArtistPage.kt](app/src/main/java/dev/roy/vtuber/ArtistPage.kt) 使用 Compose Canvas 与[无障碍语义](https://developer.android.com/develop/ui/compose/accessibility/semantics) | 用圆形、方形和姓名标识两组数值。每次移动同步更新双方的日期和值，支持拖动、逐条切换和无障碍操作。由 Rust 负责实测交集和统一坐标范围 |
| 如何回到榜单 | [Board.kt](app/src/main/java/dev/roy/vtuber/Board.kt) 使用列表定位与选中行高亮 | 查看当日全榜时选择对应指标及总量，展开必要的日期范围，定位艺人。仅查看关注时仍显示全榜名次 |

## 界面复测与差异

1. 第一轮 Android 9 实拍中，白色进度轨占用了过多视觉空间，副数值缺少时间说明。第二轮使用 4 dp 轨道和 48 dp 操作高度，补上当前日期序号与变化周期。[Now 排行](screenshots/now-rank.png)
2. 听众历史存在非连续观测日。保留时间轴比例、实测点和跨日虚线，触摸只吸附到真实观测。按钮和无障碍自定义动作可以逐条移动。[Music 趋势](screenshots/music-trend.png)
3. 早期曲目行在窄屏上把观看数单位挤成孤字。精简行内文字，读屏与展开页保留完整语义。封面不可达时绘制程序化唱片图标。底栏保留可关闭的选曲，切换相邻项目不会自行启动外部应用。[曲目分类](screenshots/music-songs.png) · [播放入口](screenshots/play-options.png)
4. 列表和详情之间用频道头像过渡，轮播在进入详情、暂停或应用离开前台时停止推进。榜单、艺人列表和日程各自保留滚动位置。主机测试包括深色、横屏、大字号、读屏语义、打开和返回，设备测试见[验证记录](TESTING.md)。
5. 在听众趋势选中「较首日增减」后再切到首次采集的原创播放，应用显示 603,488,037 次实测。返回原创榜，选择「30 天增量」时给出基准日说明，点「查看总量」后恢复有记录的 62 行。[单日观测](screenshots/music-single.png) · [缺少历史](screenshots/music-empty.png)
6. Android 9 在 1.6 倍字号下将行内主指标移到姓名下方，横屏后底栏切换为可见侧栏，选中的 7 天增量保持不变。Android 15 模拟器分别检查了深色榜单、趋势、艺人页与刷新失败时的已缓存日程。[大字号](screenshots/large-font.png) · [横屏](screenshots/wide-nav.png) · [深色趋势](screenshots/android15-dark-trend.png) · [保留日程](screenshots/android15-live.png)

## 工程方案与官方文档

- [egui](https://github.com/emilk/egui/tree/74e4dac7ac472446af76e8e6ec85581bb777fdfb)（MIT 或 Apache 2.0，12-18）的 Rust 即时模式适合自行绘制数据图。采用原生 Compose 可以直接利用系统输入法、焦点、窗口边距、动态配色和语义树。Kotlin 处理呈现与 Android 生命周期，Rust 负责数据工作。[Material 3](https://developer.android.com/develop/ui/compose/designsystems/material3) · [无障碍默认行为](https://developer.android.com/develop/ui/compose/accessibility/api-defaults) · [共享元素](https://developer.android.com/develop/ui/compose/animation/shared-elements)
- [UniFFI](https://github.com/mozilla/uniffi-rs/tree/3c41e07ccb2e576b955ef0a3b5db4e652844b51c)（MPL 2.0，12-23）提供生成式跨语言绑定，适合多个语言目标。本应用只有三项 JNI 调用，使用 jni-rs 加 JSON 快照，省去额外生成阶段。当前代价是快照的编解码和保持两侧模型一致，测试覆盖真实 JNI 往返。[Android JNI 指南](https://developer.android.com/training/articles/perf-jni)
- [cargo-ndk](https://github.com/bbqsrc/cargo-ndk/tree/8cffdefbc9fc29b15ef50390b73258032b26734b)（Apache 2.0，10-17）展示了按 ABI 输出 jniLibs 的流程。本仓库的[构建脚本](tools/build-rust.sh)直接调用 NDK Clang、Cargo 及锁定的依赖。[NDK 外部构建](https://developer.android.com/ndk/guides/other_build_systems) · [16 KB 页面](https://developer.android.com/guide/practices/page-sizes) · [验签](https://developer.android.com/tools/apksigner)
- [YouTube 最低功能要求](https://developers.google.com/youtube/terms/required-minimum-functionality)与[官方播放控件文档](https://developer.android.com/media/media3/ui/compose)用于检查边界。应用不嵌播放器，不获取媒体文件，不猜测外部播放状态。
- 本应用直接和间接使用的软件许可见[离线 notices](app/src/main/assets/third-party.txt)。iOS 参考项目继续保留在[原第三方说明](../THIRD_PARTY_NOTICES.md)。

## 0.3.0 的节目与音乐入口

本次再按前述产品和组件核对从首页到观看的路径。具体修改在 [Discovery.kt](app/src/main/java/dev/roy/vtuber/Discovery.kt)、[ArtistPage.kt](app/src/main/java/dev/roy/vtuber/ArtistPage.kt) 和 [Rust 节目单](core/src/guide.rs)。未增加第三方 UI 库。

| 用户要找的内容 | 参考交互 | 本项目实现 |
|---|---|---|
| 看谁在播，找切片 | YouTube Android 的分类入口、单列视频卡片和时间信息 | Now 按官方直播标记展示有日期的节目，用 Material 3 Surface、可横向滚动的分类和 LazyColumn。烤肉卡片优先显示译者，详情保留来源和多人署名 |
| 找翻唱或整场歌会 | Apple Music Android 的发现页、作品与艺人入口 | Music 首页区分 MV、歌回、原创、翻唱及发行。艺人的节目与歌曲使用独立分页和筛选，趋势单独进入。设备允许加载时展示原平台公开缩略图 |
| 从作品回到艺人，保留选曲 | YouTube Music Android 的播放条和展开层 | ModalBottomSheet 提供作品、收藏和艺人入口，MiniPlayer 在切换标签后保留选曲。系统 ACTION_VIEW 把地址交给官方客户端。入口不显示虚构的播放进度 |
| 横屏与小屏 | Google Reply 的尺寸适配和 Now in Android 的内容筛选 | 窗口宽度达到 700 dp，或宽度至少 520 dp 且高度不足 480 dp 时显示可滚动侧栏。分类按可用宽度滚动。界面保留动态色和深色主题，控件目标至少 48 dp。大字号标题和导航分别测量 |
| 回看近期动态 | 上述榜单与图表研究 | 点排行后才进入榜期回放和个人趋势。节目与音乐流独立更新，缺少统计记录的艺人仍可出现 |

[YouTube 最低功能要求](https://developers.google.com/youtube/terms/required-minimum-functionality)适用于播放器集成。本版只提供外部链接，未使用 WebView、IFrame、音频抽取、后台播放或自建播放服务。用于核对公开页面的标识不会触发媒体请求。

## 0.3.2 的设备复查

在同一台模拟器对比 [0.3.0](verification/0.3.0/README.md#wide)、[0.3.1](verification/0.3.1/README.md) 和 [0.3.2](verification/0.3.2/README.md) 时，检查首张卡片在滚动前是否能看清时间、标题和艺人。横屏时让封面与说明并排。迷你栏占用的高度会影响节目列表的实际空间，窄矮窗口会将更新状态移到首张卡片之后。沿用 Material 3 的导航、底部弹层和系统主题。

复查切片详情时，还要核对每位嘉宾能否从署名进入相关节目。参与者身份来自明确的频道资料和节目字段，无法确认或没上榜时仍保留署名。模拟器离线时的实际封面和错误提示均保留在截图中。

## 0.3.3 的首屏检查

[原版 Now 和 Music](docs/ScriptingRegistry.md)用节目与新作带用户进入详情。在手机上，完整标题和署名决定这一场值不值得点开。我们用 [0.3.2 的首屏](verification/0.3.3/prior32-home.png)和[同机升级后的首屏](verification/0.3.3/tab33-home.png)核对这两项。320 × 568 dp 下，刷新失败时原来的提示把第一场节目的标题和艺人挤到了屏外。

[Discovery.kt](app/src/main/java/dev/roy/vtuber/Discovery.kt) 在有节目时先呈现首卡，再显示更新提示。矮横屏把封面和署名并排。[MainActivity.kt](app/src/main/java/dev/roy/vtuber/MainActivity.kt) 在快照时间已经滚出可见区域后才把时间放到标题栏。窄屏上会将「VTuber Now」缩成「Now」，仍可通过有明确名称的按钮进入排行。

从[歌回](verification/0.3.3/phone33-song.png)选定作品，回到[正在读的烤肉列表](verification/0.3.3/phone33-now-mini.png)，再点迷你栏展开[官方入口](verification/0.3.3/phone33-options.png)。清除选曲会保留浏览位置和稍后看。核对范围见[设备记录](TESTING.md#preview-033)。
