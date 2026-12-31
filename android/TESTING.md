# Android · 0.3.3-preview

<a id="preview-033"></a>
## 先读节目标题与署名

[本次提交](https://github.com/hamletroyophelia/VTuber-Now-Music/commit/8f8521405f89d042396392baad667f77fe86de9c) · [模拟器实拍](verification/0.3.3/README.md) · [运行记录与每张图的校验值](verification/0.3.3/CheckOutput.txt) · [安装与构建](README.md#preview-033) · [上一次全新安装](verification/0.3.2/README.md#刚安装时的横屏)

打开 Now 或 Music 后，手机竖屏先展示直播或作品。首次加载、没有节目和刷新失败是三种不同情况。已有节目时保留原来的卡片，更新时间和重试紧挨着显示。直播标记以节目单采集时刻为准。

### 小屏和横屏

在 [0.3.2 的横屏原图](verification/0.3.2/fresh32-home.png)里，同一快照时间出现两次。在窄屏上，如果来源暂不可用或底部有已选作品，标题和署名可能被挤到下一屏。为此补充了 [Compose 布局测试](app/src/test/java/dev/roy/vtuber/ComposeTest.kt)。这些测试用的是明确构造的长标题和多人署名，截图集用的都是公开节目。

| 操作 | 发现和复测 |
|---|---|
| 打开小屏手机的直播或合作 MV | 对照 320 × 568 dp、360 × 640 dp、较大字号和保留迷你栏的场景。修正前有 3 组长标题只露出一部分或完全在屏外。调整后，先测量标题和署名的可见高度，再进行任何滑动 |
| 旋转并浏览短横屏 | 修正前有 2 组出现重复的时间节点。更新行移出视野后，顶部才显示时间。测试还会滑到往期节目再返回 |
| 网络失败后重试 | 使用可滚动列表定位「重试」。小屏有选曲时此行可能尚未创建。等它进入屏幕再点按并确认发送刷新操作 |
| 打开每栏的「查看全部」 | 分别检查烤肉、预告、往期、歌回、原创、翻唱、发行的分类参数。切换时不会打开排行 |

首轮 10 项有 6 项未通过，包含一处测试选择器同时选中两行同名艺人。修正为检查标题下的署名后，修正前 5/10，第一轮布局修正后 9/10，改为滚动到按钮后 10/10。最终构建还覆盖七个栏目入口与滚动后的时间显示。

### 在 320 dp 宽的手机上安装

所有设备都是无账号的 Android SDK 模拟器。直接覆盖前、覆盖后分别通过 `pm path` 获取已安装的 APK，从设备回读文件，用 `cmp` 与对应的试用 APK 比较。更新时没有清数据，前后核对同一个包的系统用户 ID 和首次安装时间。所有截图保留原始像素。图集中的日期按设备时区显示。

| 设备 | 安装流程 | 实测结果 |
|---|---|---|
| Android 8.0，x86_64，480 × 852，240 dpi | 全新安装 0.3.3 | 安装前检查包列表，确认应用尚未安装，首次安装和启动成功。直播标题与署名都可见。浏览合作 MV、翻唱和歌回分类。从空的「稍后看」返回 Now |
| 同尺寸，另一个 AVD | 0.3.2 → 0.3.3，版本代码 6 → 7 | 先回读 0.3.2 并检查原有的关注和稍后看。覆盖前后首条预告和已收藏切片的标题逐字一致。进入烤肉详情后，「从稍后看移除」、原片入口与两位已关注的嘉宾仍在 |
| Android 8.0，x86_64，480 × 960，240 dpi | 0.3.0 → 0.3.3 调试包 → 0.3.3 试用包 | 单项冷启动通过，设备套件 5/5 通过。随后覆盖安装试用包并实拍。选中桃鈴ねね的歌回，切回 Now 的烤肉，重新展开两个官方入口，再收起和清除选曲 |

- **看图对照**　[升级前](verification/0.3.3/prior32-home.png) · [同机升级后](verification/0.3.3/tab33-home.png) · [全新安装](verification/0.3.3/clean33-home.png) · [升级后仍关注的两位嘉宾](verification/0.3.3/tab33-clip-credit.png)
- **记录边界**　设备测试在调试包执行。单项测试已包含在 5 项套件内，测试中的外部链接用 Android Intent 拦截检查。试用 APK 用系统主入口直接启动，在应用内核对真实可访问性节点和截图。没有启动受保护媒体或模拟播放进度。第一次跨频道截图检查误把宽屏的「VTuber Now」当成固定文案，已用窄屏选中的「Now」、专属控件和歌曲名复核。
- **联网边界**　模拟器连接部分内容源时遇到 TLS 错误，未修改信任设置。图集使用 12 月 29 日随包的公开节目、已有本地缓存和备用封面。实时刷新及远程封面仍需在网络可用的 Android 设备上复核。

### 矮横屏和跨版本历史

- **横屏只显示一次时间**。Android 8.0，1152 × 540，240 dpi。回读并确认旧包为 0.3.2 后安装同签名的 0.3.3。与[原版同机画面](verification/0.3.2/fresh32-home.png)比较。原先两个时间标签的纵坐标中心是 92 和 405 像素。新版的[首卡下方](verification/0.3.3/fresh33-home.png)、[滚动后顶栏](verification/0.3.3/fresh33-scrolled.png)和[滑回首卡后](verification/0.3.3/fresh33-unpin.png)分别只检测到一个时间标签，纵坐标为 405、89 和 376。另从歌回列表切到关注，确认空收藏页的「去 Now 找节目」可用。
- **Android 9 直接覆盖安装**。720 × 1560，300 dpi，x86_64。选择 0.3.0 的升级设备，首次安装时间为 2026-12-27 04:20:32。检查安装前后版本代码 4 → 7 和两份 APK 的逐字节一致性。另一台同分辨率设备运行早期 0.2.0 候选包，回读的摘要与留存的 0.2.0 不同，未对其安装，不计入升级结果。
- **浏览节目、切换频道**。通过界面依次打开首页、直播、预告、烤肉、往期、精选、MV、原创、翻唱、发行和歌回。[选中节目](verification/0.3.3/v28p33-song.png)再[切回 Now](verification/0.3.3/v28p33-now-mini.png)，仍然选中「往期」。展开官方入口、收起、清除并检查迷你栏消失。
- **原有关注与历史**。升级时没有重新导入历史。进入 [Now 视频播放](verification/0.3.3/v28p33-nviewsfull.png)与 [Music 月听众](verification/0.3.3/v28p33-mboard.png)，分别展开星街すいせい的个人趋势。用两轮采集的系统可访问性节点比较完整排名行、关注标记、日期、总量和记录数，12 个对应值相同。Now 的 2026-12-23 保留 28 条视频播放记录，Music 的 2026-12-24 保留 11 条月听众记录。目录新增一位频道成员后，前者仍只有 76 人具备记录，后者为 73 人。

### Android 15 在 ARM64 转译下的升级和深色界面

- 使用 Android SDK 的 Google APIs 16 KB 系统镜像，API 35，720 × 1560，300 dpi。先回读设备上的 APK，确认与留存的 0.3.0 相同。用 `adb install -r --abi arm64-v8a` 覆盖安装本次 0.3.3。系统分配的 UID 10207 和首次安装时间 2026-12-26 03:36:58 保持不变。安装后及模拟器重启后分别从设备取回 APK，均与交付文件按字节相同。两次从 MAIN / LAUNCHER 入口冷启动，系统日志均确认 `lib/arm64-v8a/libvtuber.so` 载入成功。
- 第一次从 [Now](verification/0.3.3/v35a33-home.png) 切到 [Music 精选](verification/0.3.3/v35a33-music.png) 后，先前出现的系统界面超时再次发生。通过系统提示关闭了 System UI。其后窗口失去焦点，UI Automator 无法读取页面，没能确认翻唱分类。程序本身的进程仍为 2258。诊断时模拟器里的 `grep` 进程 2386 另有一次 SIGSEGV。
- 保留应用和数据重启同一台模拟器，从系统设置切换至深色。中途仍有 [System UI 提示](verification/0.3.3/v35a33-now-interrupted.png)，选等待后从原页面继续。通过屏幕和可访问性节点复核[翻唱](verification/0.3.3/v35a33-cover.png)、[歌回](verification/0.3.3/v35a33-karaoke.png)、[选曲](verification/0.3.3/v35a33-mini.png)和[切回 Now](verification/0.3.3/v35a33-now-mini.png)的标题。展开[官方播放入口](verification/0.3.3/v35a33-options.png)再收起，[清除选曲](verification/0.3.3/v35a33-clear.png)后首页仍有同一场直播和同一条烤肉。
- 打开[中文烤肉](verification/0.3.3/v35a33-nightclips.png)，分别检查[字幕组署名和出处](verification/0.3.3/v35a33-clip-info.png)及[四位参与者](verification/0.3.3/v35a33-clip-guests.png)。滚动后 12 个可用操作的触控区域均至少为 90 × 90 像素（48 × 48 dp）。四个关注按钮带有不同的艺人名，各自与左侧主页入口分开。头像缺失时，设备无障碍树另列一个首字节点。尚未测试 TalkBack 的实际朗读效果。恢复[浅色设置](verification/0.3.3/v35a33-restored-clip.png)后，面板仍然停留在相同位置。
- 未启用 KVM。重启前后分别以 QEMU `-icount shift=1` 和 `-icount shift=0` 运行。模拟器日志有图形缓冲区错误、系统界面和 Google 服务超时，另有 Google 搜索进程崩溃。两次应用启动的事件记录均未见 `dev.roy.vtuber` 的 ANR 或崩溃。两次请求关闭模拟器后，模拟器进程都以 139 退出。这里记录分段恢复后的功能，耗时不适合衡量设备性能。
- 在 x86_64 宿主上通过 `libndk_translation.so` 执行 ARM64 指令。`getconf PAGE_SIZE` 返回 16384，内核 `KernelPageSize` 仍是 4 KB。APK 及 ELF 对齐另有检查。真实 16 KB 内核和实体 ARM64 设备仍需验证。

### 元数据和历史核对

- 主机在 2026-12-30 00:23 UTC 运行公开元数据测试。读取 97 条日程，按视频 ID 匹配到 39 个标题。20 条中文烤肉中有 10 条能核实单一原片。另有 12 支新作 MV、24 场歌回与 5 条官方发行。
- 随包节目单采集于 2026-12-29 14:10 UTC。将当时保存的原始响应交给 Rust 重新解析，65 条日程、烤肉和发行逐项一致。另匹配 14 支 MV 和 24 场歌回。实际请求与历史回放分开运行。详见[数据说明](core/data/README.md)。
- 这批用来复核历史的公开缓存覆盖 76 个频道。当前目录有 77 个频道。缺少历史的成员仍可在节目中显示和关注，不凭空生成订阅、播放或听众数。
- 东京、洛杉矶和基里蒂马蒂三个时区下，分别通过 25 项数据、16 项节目与作品（含新增的标题缺失用例）、23 项会话测试和 104 项 TypeScript 对照。原 Scripting 测试 112 项通过。不同来源的日期边界、并列、缺失观测和过期缓存仍分别校验。

### 有多少节目能读到标题

首屏需要真实的节目名。官方日程能提供频道、视频 ID、时间和开播标记，标题另从公开列表按**同一视频 ID** 匹配。2026-12-31 17:13 UTC 的主机请求中，102 条日程仅匹配 7 个标题。因此在[独立的 Rust 测试](https://github.com/hamletroyophelia/VTuber-Now-Music/commit/525b678c97ab77639a80df497e79f0ae4aaa9d08)中加了逐类核对和来源计数。这次只改了测试文件。

| 输入 | 读取到响应的来源 | 有标题的直播 | 有标题的预告 | 有标题的往期 |
|---|---:|---:|---:|---:|
| 12 月 31 日 17:17 UTC，主机联网 | 9/9 | 7/8 | 33/33 | 1/60 |
| 12 月 31 日 17:26 UTC，回归检查 | 9/9 | 6/7 | 33/33 | 3/62 |
| 12 月 29 日 14:10 UTC，原始响应回放 | 9/9 | 7/7 | 16/16 | 17/105 |

每次联网的节目范围和可用标题会随时间变化。上表按匹配结果统计，未加入已有缓存。当天榜无法覆盖全部往期节目。应用保留能按视频 ID 找回的旧标题，不用同一艺人的其他节目名填空。没有标题也没有缓存的往期节目不加入往期列表。第二次联网另读到 20 条中文烤肉，其中 11 条有单一可核实原片，以及 10 支 MV、24 场歌回、5 条发行。主机上的请求未替换 APK 内的历史选录，也不代表 Android 设备端能联网。

另用明确构造的三个同艺人节目，模拟直播标题页可用、预告标题页断网。先核对直播、预告与往期各自缺失的标题，再核对缓存只补全同一视频，先前的往期条目仍在。三个时区分别执行一次，结果均通过。这个用例和公开元数据检查分开记录，没有用于截图。

### 构建与安装包

| 检查 | 本次结果 |
|---|---|
| Android | 49 项 Compose、3 项 JVM/JNI 测试通过，Android Lint 输出 `No issues found`。构建时工具提示 SDK XML 版本较新，三份 APK 都成功生成 |
| Rust | `cargo fmt`、Clippy 全目标检查通过。使用 NDK r28c 分架构编译并去除符号，两个 ABI 的 `libvtuber.so` 与 debug 和 preview 两份 APK 内的库逐字节一致 |
| 安装包 | `dev.roy.vtuber`，版本代码 7，最低 API 26，目标 API 35。文件大小 14,114,362 字节。SHA-256 为 `35ea758db0975f7766673bcfaf5e03d58dad876b6d36ee4f16a77b92e4181390` |
| 签名 | `apksigner` 验证 v2 通过。沿用 Android Debug 证书，SHA-256 为 `89c34c1cea13717675ee2352ad02373f3d8876b7c1c92eaf1109925c93be2239`。试用包启用 R8，关闭应用调试。未创建新签名身份 |
| 兼容性 | `zipalign -c -P 16 4` 通过。`arm64-v8a` 和 `x86_64` 中共四个原生库，14 个 ELF LOAD 段的对齐值均为 16384。仍需在原生 16 KB 页的 ARM 设备验证 |
| 包内容 | ZIP CRC、第三方声明和库文件检查通过。未发现音视频文件或签名密钥。播放器操作交给官方平台 |

### 复现 0.3.3

先按[构建说明](README.md#构建)准备环境，按[设备测试说明](#在专用模拟器上运行)获取公开缓存并设置 `NODE_PATH`。从仓库根目录开始。下面用到的 `VTUBER_PUBLIC_CACHE` 是包含 `v1/org-0` 的缓存根目录。省略该变量时只运行固定输入的对照。可选的 `GUIDE_SOURCES` 目录需要自行保存对应日期的原始响应，仓库没有附上外站完整页面。

```bash
node --test --test-concurrency=1 tests/*.cjs
export VTUBER_PUBLIC_CACHE=/path/to/public-cache
for zone in Asia/Tokyo America/Los_Angeles Pacific/Kiritimati
do
  (cd android/core && TZ="$zone" cargo test --locked --all-targets)
  TZ="$zone" node --test android/tools/parity.cjs
done
cd android
./gradlew :app:assembleDebug :app:assembleDebugAndroidTest :app:testDebugUnitTest :app:lintDebug :app:assemblePreview
bash tools/verify-apk.sh app/build/outputs/apk/preview/app-preview.apk
cd core
cargo fmt --all --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked --test program_sources fetch_nine_sources -- --ignored --nocapture
GUIDE_SOURCES=/path/to/recorded-inputs cargo test --locked --test program_sources replay_nine_sources -- --ignored --nocapture
```

## Android · 0.3.2-preview（历史）

<a id="preview-032"></a>
## 从烤肉追到艺人的节目

[运行原图](verification/0.3.2/README.md) · [测试输出与校验值](verification/0.3.2/CheckOutput.txt) · [频道核对方式](core/data/README.md#从烤肉找到参与者) · [0.3.1 横屏升级](verification/0.3.1/README.md) · [0.3.0 的记录](#preview-030)

本次验证对应 [Android 0.3.2 代码](https://github.com/hamletroyophelia/VTuber-Now-Music/commit/d909a96e3fde1ace816dbca3cf9a19d0090f8a61)。先从用户打开应用时能看到的页面检查，再核对公开节目信息和缓存。APK 单独交付，历史 Release 保持原样。

### 使用同一设备升级

Android 8.0 平板尺寸的模拟器（API 26，x86_64，800 × 600 dp）上连续安装三个版本。设备时钟为 UTC。

1. 用 0.3.0 收藏一条宵夜烤肉鋪的译制视频。首屏有两个问题。大封面挡住节目标题，空的关注列表会尝试连接内容源。保留了[第一轮画面](verification/0.3.0/README.md#wide)。
2. 用 0.3.1 升级。首屏可以同时看到节目名、艺人和下一栏标题。「稍后看」保留上一步的烤肉。「关注动态」在未关注成员时可离线打开。点进收藏，关注宙科そぴあ。检查参与者时发现百灯キョーコ没有个人入口，Rust 测试复现了四人署名仅关联三人的问题。
3. 用 0.3.2 再次升级。节目详情保留了原先的收藏和关注。点亮第三位成员百灯キョーコ的爱心，回到「关注动态」可见她的开播预告，再从同一条旧收藏进入她的「节目」页。按原有署名恢复关联时没有改变原片、字幕组、发布时间和采集时间。

用三次安装后的 `pm path` 定位 `base.apk`，回读并与对应交付文件逐字节对照。两次升级前后应用用户 ID 及首次安装时间一致。所有原图保留模拟器状态栏和应用实际显示的加载、离线提示。

### 来源和内容一致性

- 主机从公开站点读取 9 份元数据。2026-12-29 23:14 UTC 开始的一次请求返回 96 条日程，按相同视频 ID 匹配了 38 个标题。20 条烤肉中有 10 条能确认一个明确的原片。另匹配 5 条发行、12 支新 MV 和 24 场歌回。数量会随源更新。
- 对照首批存档的九份响应，Rust 和 Swift 分别回放，同一时点的 65 条节目及发行全部吻合。与后来实时请求分开记录。存档有 12 条烤肉带原片，14 支新 MV 和 24 场歌回可识别创作者。两端内置的 503 条作品署名合并成 451 个不同的视频。原有观测、收藏和后续更新彼此独立。
- 对未参加排行的嘉宾，测试从译制视频打开个人页、关注、重新启动和按中日英文名字搜索。两个含多人署名的切片和一场直播预告全部能检索到。另用故意缺少部分频道的缓存验证恢复，标题里提到的人不会自动成为参与者。
- 模拟器对外联网受限。当前内容源刷新与远程图片在设备端仍待验证。页面使用有日期的公开选录、已有缓存和应用绘制的备用图。未放宽 TLS 校验。未播放任何歌曲或视频。

### 代码、构建和签名

| 检查 | 结果 |
|---|---|
| Rust | 25 项数据、15 项节目与作品、23 项会话测试。`cargo fmt --all --check` 和 Clippy 全目标检查通过。另有 2 项公开元数据与原始响应回放测试 |
| 与脚本对照 | 在 `Asia/Tokyo`、`America/Los_Angeles` 和 `Pacific/Kiritimati` 各通过 63 项 Rust 测试和 104 项 TypeScript 对照。原 Scripting 测试 112 项通过。榜单、并列、时间窗、缺失记录与过期判断仍使用各自的指标 |
| Android | 42 项 Compose 和 3 项 JNI 主机测试通过。构建了 debug、androidTest 和 preview 三份 APK。Android Lint 报告 `No issues found`。工具输出过 SDK XML 版本提示，任务均正常结束 |
| 同一份 Rust | 两种 ABI 按 NDK r28c 重编译。去除符号后与 debug、preview 两份 APK 内的 `libvtuber.so` 分别逐字节一致 |
| 包 | `dev.roy.vtuber`，版本代码 6，最低 API 26，目标 API 35。14,114,358 字节。APK 的 SHA-256 为 `8e7106bc10d9edc1b1fea0cb49c245ebd2f0db7beacdb69761b5a0fdf4280eb1` |
| 证书 | `apksigner` 验证 v2 通过，沿用 Android Debug 证书。证书 SHA-256 为 `89c34c1cea13717675ee2352ad02373f3d8876b7c1c92eaf1109925c93be2239`。预览包经 R8 优化，应用未启用调试 |
| 兼容性 | `arm64-v8a`、`x86_64` 各有 Rust 和 AndroidX 两个原生库。`zipalign -c -P 16 4` 通过，14 个 ELF LOAD 段的对齐值均为 16384。真机仍需单独验证 |
| 内容 | ZIP CRC、第三方声明及原生库验证通过。检查安装包文件名，没有内置音视频、签名密钥或密钥库 |

### 复现 0.3.2

使用[构建文档](README.md#构建)要求的工具链和测试依赖。从仓库根目录执行。本次用 VTUBER_PUBLIC_CACHE 指向包含 v1/org-0 的公开缓存目录。离线运行时可省略这一设置，固定样例仍可执行，测试总数会相应减少。最后两项分别依赖主机网络和单独保存的历史响应目录。

```bash
node --test --test-concurrency=1 tests/*.cjs
for zone in Asia/Tokyo America/Los_Angeles Pacific/Kiritimati
do
  (cd android/core && TZ="$zone" cargo test --locked --all-targets)
  TZ="$zone" node --test android/tools/parity.cjs
done
cd android
./gradlew :app:assembleDebug :app:assembleDebugAndroidTest :app:testDebugUnitTest :app:lintDebug :app:assemblePreview
bash tools/verify-apk.sh app/build/outputs/apk/preview/app-preview.apk
cd core
cargo test --locked --test program_sources fetch_nine_sources -- --ignored --nocapture
GUIDE_SOURCES=/path/to/recorded-inputs cargo test --locked --test program_sources replay_nine_sources -- --ignored --nocapture
```

## Android · 0.3.0-preview（历史）


<a id="preview-030"></a>
## 从节目和音乐进入

[使用说明](README.md#preview-030) · [设备画面](verification/0.3.0/README.md) · [来源和字段](core/data/README.md) · [复现步骤](#复现) · [上一版](#preview-020)

### 实际节目与来源核对

- 在云端主机读取 [hololive 日程](https://schedule.hololive.tv/lives/hololive)，同视频 ID 才从 [VSTATS](https://www.vstats.jp/) 补标题。一次独立联网测试解析出 130 个日程条目，41 条有可匹配的标题。该数量含往期记录，不能当作在播人数。日程之后会继续变化。
- [Holo Clips](https://holo-clips.com/feed/) 两页共读到 20 个译制视频，其中 12 个有明确的单一原片。第一条的译制视频是 `yCXDwSNGUjU`，文章编号 `727135`，原直播是 `WzIIgU45u-M`。同一条剪辑的三个目标保持独立。
- [官方音乐 RSS](https://hololive.hololivepro.com/en/music/feed/) 读到 5 条发行。[CHART LOG 新作](https://vtuber.lunaety.com/new/)匹配到 14 支 MV，[歌回页](https://vtuber.lunaety.com/singing/)匹配到 24 场歌回。新作卡片不会写入累计播放量。另用星街すいせい的完整分页确认 46 支原创 MV、73 支翻唱和 30 场歌回，原创累计 604,556,198 次。分别解析到 73 个频道的听众数据和该成员的 30 条频道观测。
- 另以 2026-12-29 14:10 UTC 保留的公开响应跑离线回放。分区处理后 7 场采集时在播、16 场预告、17 场有标题的往期节目、20 条烤肉、5 条发行共 65 条与应用选录逐项一致。与 `ios/native-app` 逐字节核对 44 个别名、65 条内容及 503 条艺人作品。按视频合并后为 451 个作品，含 163 支原创 MV、157 支翻唱、114 场歌回与 17 支未明确分类的 MV。四人合作曲 `Y1OdONXfcjo` 在 MV 列表出现一次。

**跨日再检查**　北京时间 12 月 30 日 06:01 起，主机用同一份 Rust 程序重新请求 9 个公开来源。日程变为 95 条，其中 37 条按视频 ID 对上了标题。新作匹配到 12 支 MV，另有 24 场歌回、20 条烤肉和 5 条发行。紧接着用先前保存的响应回放，仍得到原来的 14 支 MV、24 场歌回和完全一致的 65 条节目选录。两次是不同采集时间，APK 内的选录未被本次联网结果替换。

### 核心和跨语言测试

| 范围 | 结果 |
|---|---|
| Rust | 25 项数据处理、12 项节目与作品、23 项会话逻辑全部通过。覆盖预告时区、明确的在播标志、翻译来源、分区缓存有效期、搜索分页、关注、稍后看、选曲、返回和旧缓存升级。另有 2 项联网测试和 1 项按日期回放测试，单独运行 |
| 原脚本行为 | 104 项对照通过。使用真实缓存和与应用隔离的固定输入分别核对两类排行榜与趋势。原 Scripting 测试 112 项通过 |
| 时区和升级 | 在 `Asia/Tokyo`、`America/Los_Angeles` 和 `Pacific/Kiritimati` 下分别通过 60 项 Rust 测试和 104 项对照。较旧的艺人目录可补上这版新收录的作品，原统计和缓存时间不变。更新到完整新目录后以新目录为准 |

### 构建和设备

本次验证的[应用源码](https://github.com/hamletroyophelia/VTuber-Now-Music/commit/7afa76da832da5cdb6d491d92bd95eec73f4f067)在 `android/content-home`。以下为 0.3.0-preview 的独立试用包，旧版发布页继续提供原版本。

| 检查 | 实际结果 |
|---|---|
| Gradle | `assembleDebug`、`assembleDebugAndroidTest`、`testDebugUnitTest`、`lintDebug`、`assemblePreview` 成功。Android Lint 报告为 `No issues found.`。构建期间 SDK 工具提示元数据 XML 版本 4 高于其支持的 3 |
| 主机测试 | 3 项 JNI、34 项 Compose 测试，37 项通过，0 项跳过。内容入口、烤肉的三个跳转目标、艺人作品、搜索无结果、窄屏、大字、迷你栏、无历史、离线和重试分别覆盖。测试任务现在将本机 Rust 动态库列为输入，Rust 改动也会触发重新测试 |
| 安装包 | `dev.roy.vtuber`，版本号 4，最低 API 26，目标 API 35。R8 优化。独立编译的两份 Rust 库用 NDK r28c 的 `llvm-strip --strip-unneeded` 处理后，分别与 debug 和 preview 包内的 `libvtuber.so` 逐字节相同。APK 的声明文件与仓库内的声明一致 |
| 签名 | `apksigner verify` 通过 v2。使用已有 Android Debug 证书，证书 SHA-256 为 `89c34c1cea13717675ee2352ad02373f3d8876b7c1c92eaf1109925c93be2239`。与 0.2.0-preview 对比，包名、签名一致，版本代码 3 升至 4。未使用正式签名 |
| 页对齐 | `zipalign -c -P 16 4` 通过。仅打包 `arm64-v8a` 和 `x86_64`。两种架构的 `libvtuber.so` 和 `libandroidx.graphics.path.so` 均按 16 KiB 对齐，14 个 ELF LOAD 段的对齐值均为 16,384 |

```text
9e121c43257425c5cfc9521c5c8a763eeed70c584ab7d15fdc5bbca18be5d8ef  VTuber-Now-Music-0.3.0-preview.apk
```

另从仓库的 [0.1.1 标签](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/android-v0.1.1-preview/android/distribution)核对当时的 APK 和 SHA-256。将该文件作为 [verify-apk.sh](tools/verify-apk.sh) 的第二个参数，确认包名和证书相同，版本代码由 2 增至 4。此项只核验签名和版本。以下升级测试从 0.2.0 开始。

### 从节目首页到作品详情

在 Android 8.0（API 26，x86_64，480 × 960，240 dpi）的专用模拟器运行 [AppEntryTest](https://github.com/hamletroyophelia/VTuber-Now-Music/blob/5597f3d73b9333f5b767b6ca6120fc6d714e97b5/android/app/src/androidTest/java/dev/roy/vtuber/AppEntryTest.kt)。使用可调试的应用包与测试 APK 运行 AndroidJUnitRunner。设备留有之前实采的公开历史缓存，包含 76 份频道资料。没有使用测试账号。

| 操作 | 实测结果 |
|---|---|
| 停止进程后单独检查入口 | 1 项通过，耗时 322.433 秒。第一次点击前 Now 首页已选中，有节目列表，未显示排行列表 |
| 同一进程跑完整套件 | 5 项全部通过，耗时 1,464.667 秒。包括 Activity 重建、跨页导航、分类和历史、节目收藏与官方链接、艺人对比及日期选择 |
| 烤肉与稍后看 | 从第一条烤肉打开节目页，捕获与所点视频 ID 匹配的 YouTube 地址和字幕组文章地址。在「关注 → 稍后看」找到同一个 ID |
| 歌回与迷你栏 | 选择整场歌回，展开并收起播放选项，清除选曲，再回到原先的烤肉分类 |
| 音乐平台 | 从艺人作品切换到下一首。两个官方入口发出的 HTTPS `ACTION_VIEW` 分别指向 YouTube 和 YouTube Music，参数都是被选中的视频 ID。测试在系统启动外部应用前截获 Intent |

单项冷启动重复了完整套件中的一个流程。以上为软件模拟器执行测试的总用时。首次合跑有两处失败。前一项测试会留下进程内的 Rust 导航状态，另一项在「回到最新」异步完成前就读取了上一期的日期。测试现已区分冷启动和已有会话，并在历史提示退出、下一期不可用后检查当前日期是否被日历选中。修正前后应用的 debug 和 preview APK 哈希均未改变。原始失败和最终状态都列在[输出摘要](verification/0.3.0/CheckOutput.txt)中。

设备请求公开站点时出现连接失败。节目页面使用有采集时间的公开选录，历史与头像来自此前采集的公开缓存。联网解析与设备 UI 分开验证。本次未确认设备上的实时刷新、外部平台实际播放、会员或地区限定内容。测试没有更改 TLS 校验。

### 试用包的安装与启动

以下结果来自上面这份 0.3.0-preview APK。用 MAIN 和 LAUNCHER 启动入口打开应用，通过 `pm path` 取出安装后的 `base.apk`。每个包与交付文件逐字节相同。对已有安装做升级时，另核对了应用用户 ID 与首次安装时间，升级前后一致。APK 中的应用未开启调试，设备自动化测试使用的 debug APK 另列于上节。

| 专用模拟器 | 操作与观察 |
|---|---|
| Android 8.0 · API 26 · 4 KB | x86_64，800 × 600 dp 宽屏。安装前包列表里没有本应用。使用 `adb install` 直接安装。启动后进入 Now 首页，左侧导航栏可进入 Music 和关注。逐项核对直播、预告、烤肉、往期、MV、原创、翻唱、歌回和发行 |
| Android 8.0 · API 26 · 4 KB | x86_64，320 dp 窄屏。将同版本的测试包覆盖为试用包。启动后打开烤肉和出处页、稍后看、歌回、迷你栏和官方入口。停止进程再启动，确认上次选中的歌回留在最近选择 |
| Android 9 · API 28 · 4 KB | x86_64，384 dp。先从设备回读 0.2.0-preview，确认与当时的交付文件字节相同。使用 `adb install -r` 更新，版本代码由 3 升至 4，启动后直接显示节目内容 |
| Android 15 · API 35 · `AE3A.240806.043` | 384 dp。先核对旧版回读文件，指定 x86_64 升级到 0.3.0 后进入首页和烤肉。再用 `adb install -r --abi arm64-v8a` 安装同一 APK，核对 `primaryCpuAbi`、冷启动和前台页面，检查深色模式下的 Now、Music、翻唱与歌回 |

[宽屏全新安装](verification/0.3.0/README.md#wide)使用另一台 AOSP 模拟器，从 SDK 提供的空白 userdata 建立 1,536 MiB 数据分区，启用与 Android 9 相同的模拟时钟参数。没有预填用户数据或网络缓存。0.3.0 实测有两个问题。大封面使 Now 首条节目的标题和 Music 合作艺人署名落在首屏下方。没有关注和收藏时，进入「关注」和「稍后看」仍会检查节目源并显示网络错误。原图保留了这两处现象。

Android 15 使用 Google 的 [16 KB 模拟器映像](https://developer.android.com/guide/practices/page-sizes)。应用所在的用户空间中，`getconf PAGE_SIZE` 报告 16384，内核的 `KernelPageSize` 为 4 kB。ARM64 测试使用 `libndk_translation.so`。这些结果覆盖安装包布局、ELF、模拟的 16 KB 用户空间和跨架构启动。仍需验证 ARM64 实体机和真正的 16 KB 内核。

[模拟器输出节选和校验值](verification/0.3.0/CheckOutput.txt)包含旧版和新版的回读、主机校验、单项和整套设备测试。安装可在保留原测试版本的专用模拟器上复现。以下命令适用于 x86_64 设备，在 APK 所在目录执行。

```sh
apk=VTuber-Now-Music-0.3.0-preview.apk
sha256sum -c "$apk.sha256"
adb shell dumpsys package dev.roy.vtuber | grep -E 'userId=|appId=|primaryCpuAbi=|versionName=|firstInstallTime='
adb install -r --abi x86_64 "$apk"
adb shell am start -W -S -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n dev.roy.vtuber/.MainActivity
adb shell dumpsys package dev.roy.vtuber | grep -E 'userId=|appId=|primaryCpuAbi=|versionName=|firstInstallTime='
p=$(adb shell pm path dev.roy.vtuber | tr -d '\r' | sed -n 's/^package://p')
d=$(mktemp -d)
adb pull "$p" "$d/base.apk"
cmp "$d/base.apk" "$apk"
```

### 软件模拟器的异常与恢复

云端没有 KVM。Android 8.0 的窄屏设备使用普通软件模拟时钟。Android 9 和 15 在默认时钟下启动系统服务时出现 Watchdog 超时。没有清空用户数据或更换系统镜像。采用 Android SDK 自带 QEMU 的 `-icount shift=2,align=off,sleep=on` 后可以安装并从启动器打开应用。切换 Android 15 到深色时，系统组件多次无响应，自动截图中断。系统服务重启后追加的一次启动超时，随后 Watchdog 记录系统主线程阻塞。该轮不计作完整交互通过。

保留原模拟器和已安装的 ARM64 包，使用 `-icount shift=1,align=off,sleep=on` 重新开机，确认用户环境就绪后再次拉回 APK 比对。点桌面图标进入，核对系统原生加载器读到了同一路径下的 `lib/arm64-v8a/libvtuber.so`。用模拟器触控事件依次打开 Now、Music、翻唱和歌回，选中桃鈴ねね的节目，回到 Now，打开中文烤肉和参与者的节目页，从迷你栏展开官方选项后收起，最后恢复系统浅色设置。所查节点使用同一应用进程。System UI 的无响应提示有时会遮挡应用，选「等待」后继续。日志中该次操作未见应用崩溃或应用无响应事件。Android 15 的两次测试结束后，分别用 `adb emu kill` 和 `adb shell svc power shutdown` 请求关机，两次宿主机上的模拟器进程退出码均为 139。该问题尚未定位。设备使用 UTC，虚拟时钟会落后于墙上时间，此处的时间不能用来判断真机性能。

## Android · 0.2.0-preview

<a id="preview-020"></a>
## 关注筛选、按日回看和同日对比

[功能与构建](README.md#preview-020) · [实际界面](verification/0.2.0/README.md) · [复现命令](#复现) · [上一版记录](#preview-011)

2026-12-27 在 Linux x86_64 上验证。测试用 Android 应用 ID 为 `dev.roy.vtuber`。旧版预览下载仍指向 0.1.1，下面的校验值仅对应本次测试用的构建。

### 如何核对数字

- 先在主机用仓库中的 `public_cache` 和 `public_art` 读取公开元数据与头像。通过 `tools/seed-emulator.py` 导入专用模拟器中的可调试应用，再覆盖安装预览包。导入文件不含关注、密钥、选曲历史或预设排行。滚动、关注、选期与对比均在应用内操作。
- 同一批记录覆盖 76 位频道艺人的频道指标、73 位艺人的每月听众和关注者、62 位艺人的原创 MV 总量。数据分批到达，各个日期的可用人数不同。图中名次只反映当期有数据的目录成员，不能当作全平台榜。
- 实测旧的听众 JSON 地址返回 HTTP 302，落点是 HTML 首页。Android 已切到[来源当前发布的 JSON](https://kunesj.github.io/holo-spotify-stats/stats.json)。按 Spotify ID、指标、日期和数值比较两次下载，目录中 73 个匹配 ID 的 24,811 条听众和 24,579 条关注者记录完全相同。最后观测日为 2026-12-24。[维护者](https://kunesj.github.io/holo-spotify-stats/)已预告会停止采集，已存历史仍然可用。
- 切换地址后再次运行 Rust 联网测试，读取到 30 次订阅及播放观测、73 条听众序列、46 条可见日程、19 条官方发行记录和 219 条榜站目录记录。星街すいせい的 46 个原创 MV 合计 603,843,398 次播放。实时日程会变化，测试使用当时的响应。
- 模拟器到公开站点的直连受云环境限制。使用主机联网和设备缓存分别验证，未移除 TLS 验证，未将观测数据打进 APK。没有使用个人 Holodex 密钥或测试受限账号。外部播放仅验证系统跳转请求，未播放、下载或提取音频。

### 自动化检查

| 范围 | 结果与边界 |
|---|---|
| Rust 1.91.1 | `cargo fmt --all --check` 与 Clippy 全目标零警告，25 项数据测试、23 项会话测试通过。另 1 项依赖真实网络的测试单独运行并通过 |
| TypeScript 和 Rust | Node 24.22.3、TypeScript 5.9.3，`VTUBER_PUBLIC_CACHE` 模式 104 项通过。40 项固定输入和 14 项公开数据分别检查单人趋势与榜单，额外 28 项固定输入和 14 项实采数据按双方 TypeScript 观测的日期交集核对双人趋势。另 8 项覆盖缓存过期、直播场次和时长、UTC 日期、作品去重与分类 |
| Scripting 回归 | 仓库 `tests/*.cjs` 的 112 项测试通过。没有改动脚本或使用 iOS 设备验证 |
| 时区切换 | 在 `Asia/Tokyo`、`America/Los_Angeles`、`Pacific/Kiritimati` 三个主机时区分别重跑上面 48 项 Rust 和 104 项对照测试，结果相同 |
| Android 主机 | 3 项 Kotlin 桥接与 29 项 Compose / Robolectric 测试通过，包含 320 dp 小屏、1.6 倍字号、双倍字号下日期与名次分行、对比人数与指标完整性、多种无数据状态、共同观测、榜期选择与外链限制。Android Lint 报告无问题 |
| 设备测试 | Android 8.0 上用同源 debug 和 AndroidJUnitRunner 运行 4 项，指定 `publicCache=true`，没有跳过真实缓存分支。测试用拦截器核对 YouTube 和 YouTube Music 的 HTTPS 地址、视频 ID 和 `ACTION_VIEW`，没有打开媒体 |
| 无障碍 | 在 320 dp 屏幕实测 1.6 倍、2 倍字号和分行布局。在 Android 9 用 UI Automator 检查双人趋势的两个人名、日期、数值、差值和前后切换语义。该屏 18 个已启用的可点击节点，宽高均至少为 90 px（300 dpi 下的 48 dp）。未做真人 TalkBack 听读评估 |
| 第三方声明 | 从锁定的两套 Android Rust 依赖树重建许可清单，121 个依赖包、75 个不同的声明文件。与源码及 APK 的 `assets/third-party.txt` 逐字节相同 |

### 安装包和升级检查

| 项目 | 结果 |
|---|---|
| 工具链 | Gradle Wrapper 8.11.1、JDK 17.0.21.1、AGP 8.9.2、Kotlin 2.1.21、Compose BOM 2025.05.01、SDK 35、Build Tools 35.0.0、NDK 28.2.13676358 |
| 构建 | `:app:clean :app:assembleDebug :app:assembleDebugAndroidTest :app:testDebugUnitTest :app:lintDebug :app:assemblePreview` 在已准备依赖的环境离线完成。AGP 提示 SDK 元数据 XML 版本差异，资源处理与构建均成功 |
| 安装包 | `VTuber-Now-Music-0.2.0-preview.apk`，13,333,762 字节，`versionCode=3`，最低 API 26、目标 API 35。R8 压缩，关闭调试 |
| APK SHA-256 | `6120856187812acb6024c355cf5bd1fe0f18516d7780fcac777c682962405acf` |
| 签名 | `apksigner verify --verbose --print-certs` 通过，签名方案 v2。使用现有 Android Debug 证书，供预览测试，尚无生产签名。证书 SHA-256 为 `89c34c1cea13717675ee2352ad02373f3d8876b7c1c92eaf1109925c93be2239` |
| 兼容性 | `arm64-v8a` 和 `x86_64` 各含 Rust 核心及 AndroidX 图形库，全部 ELF LOAD 段对齐为 16,384 字节。`zipalign -c -P 16 4` 通过。两套核心库都含新听众数据文件地址，均不含旧域名 |
| 上一版 | [公开 0.1.1](https://github.com/hamletroyophelia/VTuber-Now-Music/releases/tag/android-v0.1.1-preview) 原包 SHA-256 为 `0d75e7fb08479d3f49a37b2c62bf2fe5832d04814c0a71814dd9278edf0467ee`。传入前后两包运行 `tools/verify-apk.sh`，应用 ID、证书和 2 → 3 通过。交换参数时拒绝 3 → 2 |

### 应用入口和模拟器范围

所有设备均使用 Android SDK 官方模拟器，通过 `MAIN` / `LAUNCHER` 进入 `dev.roy.vtuber/.MainActivity`。每次核对安装包时，从系统的 `pm path` 找到安装后的 APK，使用 `adb pull` 拉回后与本页列出的文件逐字节比较。四台模拟器上的五次回读（含两种 Android 15 ABI）全部匹配。调试用 APK 仅用于准备缓存与执行 AndroidJUnitRunner。

| 设备 | 覆盖内容 |
|---|---|
| Android 8.0 · API 26 · `OSR1.180418.004` | 480 × 960、240 dpi、x86_64，最小支持版本。320 dp 窄屏上查看最新日期、近期覆盖、日期选择器、同日比较和榜单定位。分别检查标准、1.6 倍及 2 倍字体，完成后恢复原值 |
| Android 8.0 · API 26 · `OSR1.180418.004` | 1200 × 900、240 dpi、x86_64。单独使用空白系统数据分区，确认此前未安装目标包。全新安装，不导入缓存，验证加载、失败、重试、侧栏、空关注和内置目录 |
| Android 9 · API 28 · `PSR1.180720.012` | 720 × 1560、300 dpi、x86_64。新建独立模拟器，导入公开数据后覆盖为公开的 0.1.1 包，在旧版界面关注三人，直接升级 0.2.0。首次安装时间和应用 UID 未变，关注仍可用于两张榜。停止应用进程并重启后，关注和最近选曲都在。逐页回归见[截图](verification/0.2.0/README.md) |
| Android 15 · API 35 · `AE3A.240806.043` | 720 × 1560、300 dpi。使用 `adb install -r --abi` 分别指定 `x86_64` 和 `arm64-v8a`，核验 `primaryCpuAbi`、前台页面及加载的历史记录。ARM64 通过 `libndk_translation.so` 执行，切到深色后能看到完整的缓存曲线，已恢复系统原先的浅色设置 |

Android 15 使用 [16 KB 系统映像](https://developer.android.com/guide/practices/page-sizes)。`getconf PAGE_SIZE` 报告 16384，x86_64 内核的 `KernelPageSize` 仍为 4 kB。上述检查覆盖 APK、ELF、模拟的 16 KB 用户空间和原生桥接，尚未在 ARM64 真机或 16 KB 内核上测试。

云端没有 KVM 加速。模拟器启动时出现过 System UI 无响应，选择等待后继续。Android 15 的系统进程在测试期间多次无响应，系统媒体服务进程有一条终止记录。核查到的应用进程在打开 ARM64 榜单及切换深浅色后仍为同一个 PID，所查日志中未见该应用崩溃。运行完 `adb emu kill` 后，Android 15 模拟器宿主进程以 139 退出。以上结果只用于验证功能和兼容性，无法说明真机性能或稳定性。

### 操作回归

- 频道播放全榜筛选后保留第 1、2、5 名。对比在 2026-12-23 截止，双方有 28 个共同日期。对照两份源序列，12 月 23 日的总量差为 −698,360,130，从 11 月 26 日算起的增量差为 −12,067,422。定位 12 月 22 日第 2 名后，可回到最新一期，也可以跨月选 11 月 29 日。
- 每月听众近 30 天有 10 个可回放日期，个人趋势另含基准日。连续回放从 11 月 27 日走到 12 月 24 日，10 期日期、首位艺人数值和第 5 名变化与公开缓存一致，结束后停在最新一期。对比的 11 次共同观测中，12 月 24 日总量差为 444,963，增量差为 147,811。选到上一条观测，确认 12 月 21 日的当日榜和趋势均显示 934,579。用代称搜索两位艺人后，切换到订阅数，确认能从 Music 回到 Now 并选中 12 月 25 日第 3 名。
- 原创 MV 总量与月听众、关注者各使用独立的记录。在作品页检查原创、翻唱、歌回、全部及分页。选择第 2 页一首作品，打开并收起播放选项，切换页面后关闭选曲栏。在进程重启后验证关注和最近选曲。

### 从提交重新构建

在单独的工作目录从[代码提交 d0d3b57](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/d0d3b57014be31f147daff8e39a9db13667233a8/android)的 Git 归档解压源码，复用相同的 Android 工具链、离线依赖和现有测试签名。比较 APK 内每个路径对应的未压缩内容、签名块前后的字节、签名方案及证书。Android Gradle 插件默认将[加密的 SDK 依赖信息](https://developer.android.com/build/dependencies#dependency-info-play-console)写进签名块。本次重建的 116 个文件内容相同，签名块前后的字节相同，APK v2 签名者块相同。两次打包的差异仅出现在 `0x504b4453`，该项的 5,154 字节各自与对应构建的 `sdkDependencyData.pb` 完全相同。因此整包 SHA-256 不同。安装前应以收到的那份 APK 对应的校验文件为准。

还可以在相同的 SDK / NDK 环境用下列命令核对两份相同版本构建的内容。两次验签都应成功。比较内容不能替代证书核验。

```bash
./tools/verify-apk.sh "$FIRST_APK"
./tools/verify-apk.sh "$SECOND_APK"
python3 - "$FIRST_APK" "$SECOND_APK" <<'PY'
from hashlib import sha256
from sys import argv
from zipfile import ZipFile

def entries(path):
    with ZipFile(path) as apk:
        if len(apk.namelist()) != len(set(apk.namelist())):
            raise SystemExit("Duplicate APK entry")
        return {name: sha256(apk.read(name)).digest() for name in apk.namelist()}

a, b = map(entries, argv[1:])
if a != b:
    raise SystemExit("Different APK contents")
print(len(a), "matching entries")
PY
```

### 复测 0.2.0

下方的[编译、对照、模拟器与公开缓存命令](#复现)同样适用本分支。对照时设置 `VTUBER_PUBLIC_CACHE` 才会运行公开数据分支。`publicCache=true` 只传给准备好真实缓存的模拟器。可以用自有的同一测试签名依次构建两版，或在已有仓库预览版的设备上使用与它同签名的新包。请勿在有个人记录的设备上运行导入脚本。

1. 先在旧版手动关注三位具有两种指标的艺人。记录 `adb shell dumpsys package dev.roy.vtuber` 的 `firstInstallTime` 和应用 UID。用 `./tools/verify-apk.sh "$APK" "$OLDER_APK"` 检查两包，运行 `adb install -r "$APK"`，再核对时间、UID 和已关注名单。
2. 从最新一期点近期人数提示，或点日期选一条人较全的记录。确认只看关注后保留全榜的名次、增量和进度。切换至另一张榜，确认不会带入筛选。
3. 在详情选择另一位艺人，核对两个原始序列的日期交集。先看总量差，再算各自相对第一个共同日期的增量并相减。点前一条观测再打开当日全榜。查看的日期应相同，名次对应当日的全榜总量。榜单的 7 天或 30 天增量基准可能与趋势图首日不同。
4. 在 Music 比较不同指标，进入原创、翻唱、歌回和全部。翻到下一页后点作品，收起选项、切换页面、关闭底栏。复查最近选曲。外部 Intent 的验证由 AndroidJUnitRunner 拦截完成。

每次公开数据采集的时间不同，具体姓名、日期、数值和排序都可能变化。说明中的数值示例与[截图](verification/0.2.0/README.md)使用同一批缓存。

---

# Android · 0.1.1-preview（历史）

<a id="preview-011"></a>
## 0.1.0 → 0.1.1 覆盖升级

[GitHub 预览版](https://github.com/hamletroyophelia/VTuber-Now-Music/releases/tag/android-v0.1.1-preview) · [APK](https://raw.githubusercontent.com/hamletroyophelia/VTuber-Now-Music/refs/tags/android-v0.1.1-preview/android/distribution/VTuber-Now-Music-0.1.1-preview.apk) · [校验值](https://raw.githubusercontent.com/hamletroyophelia/VTuber-Now-Music/refs/tags/android-v0.1.1-preview/android/distribution/SHA256SUMS) · [源码](https://raw.githubusercontent.com/hamletroyophelia/VTuber-Now-Music/refs/tags/android-v0.1.1-preview/android/distribution/VTuber-Now-Music-0.1.1-preview-source.zip) · [本版实拍](verification/0.1.1/README.md)

2026-12-26 在 Android SDK 官方 Android 8.0 模拟器上，以发布用 APK 验证覆盖升级。系统为 `OSR1.180418.004`，x86_64，4 KB 页。窗口为 480 × 960、240 dpi，宽 320 dp。首发安装包从上一版的公开标签重新下载。系统已装有同签名的测试构建，先用公开首发包覆盖并回读核验，再从该首发包升级。

| 检查项 | 结果 |
|---|---|
| 应用 ID | `dev.roy.vtuber`，最低 API 26，目标 API 35 |
| 更新前 | `0.1.0-preview`，版本代码 1，SHA-256 为 `31a01e662cdd577246a0f90d988d60645e077db5f9bd269f2b799877ddf09ffa` |
| 更新后 | `0.1.1-preview`，版本代码 2，13,195,426 字节，SHA-256 为 `0d75e7fb08479d3f49a37b2c62bf2fe5832d04814c0a71814dd9278edf0467ee` |
| 签名 | 相同的 Android Debug 测试证书。两个 APK 均通过 `apksigner verify --verbose --print-certs` 验签，使用 APK v2 签名。证书 SHA-256 为 `89c34c1cea13717675ee2352ad02373f3d8876b7c1c92eaf1109925c93be2239`。开启 R8，关闭应用调试。 |
| 安装 | 两次均通过 `adb install -r` 安装。从 `pm path` 取回的两份 `base.apk` 分别与原始文件逐字节相同。升级前后 Android 分配的用户 ID 和首次安装时间均未改变，分别为 `10065` 和 `2026-12-26 04:46:18`。没有卸载、清除数据或重新导入缓存。 |
| 原生库 | `arm64-v8a` 和 `x86_64` 各有 `libvtuber.so` 与 `libandroidx.graphics.path.so`。验证 ELF 架构、三个 JNI 导出、原生库的所有 LOAD 段与对应的未压缩 ZIP 条目均满足 16 KB 对齐要求。`zipalign -c -P 16 4` 通过。 |
| 回归测试 | Rust 35 项离线、1 项公开接口、62 项 TypeScript 与 Rust 对照、112 项 Scripting 测试、17 项 Compose 主机测试和 3 项 JNI 测试均通过。`cargo fmt --check` 与 Clippy 的 `-D warnings` 通过。Lint 为 0 个错误和 2 个警告，内容与首发版相同。 |

0.1.0 与 0.1.1 各含 116 个 APK 归档条目，文件名集合相同。逐项比较，差异为清单、`classes.dex`、两份基准配置和两个 ABI 的 `libvtuber.so`。Rust 包版本随应用更新至 0.1.1。本次没有修改榜单算法或历史缓存格式。

在旧版从 Music 听众榜进入星街すいせい的详情页，点空心爱心，确认图标变为实心。升级后从 Now 视频播放榜和 Music 听众榜打开同一艺人，两个详情页仍显示实心爱心。对照的两条趋势如下。

| 页面 | 观测内容 | 结果 |
|---|---|---|
| [Now 排行](verification/0.1.1/now.png) → [个人趋势](verification/0.1.1/now-trend.png) | 2026-12-25，57 / 76 个频道入榜 | 30 条频道播放记录，最新值 1,450,327,216。榜单显示 7 天变化，[趋势页](verification/0.1.1/now-plot.png)显示相对 11 月 26 日的变化。 |
| [Music 排行](verification/0.1.1/music.png) → [个人趋势](verification/0.1.1/trend.png) | 2026-12-24，73 / 76 个频道入榜 | 月听众 976,173，较 11 月 24 日增加 159,630。11 条观测与升级前一致。 |

[首发版歌曲行](verification/0.1.1/before-songs.png)在「309.15」后断行，末尾的「万」单独一行。[新版歌曲行](verification/0.1.1/songs.png)把「309.15 万次」与「166.54 万次」分别放在完整一行。UI Automator 从前两行分别读到了分类、日期、播放次数和「查看播放选项」，并在本地关注按钮上读到了「取消关注」。从首行展开[官方播放选项](verification/0.1.1/options.png)，收起到[选曲栏](verification/0.1.1/mini.png)，再关闭选曲。测试后撤销了本轮新增的本地关注。

[系统字号 1.6 倍](verification/0.1.1/large.png)时，日期、回放操作、覆盖人数和筛选条件均可见。[滚动到榜单行](verification/0.1.1/large-list.png)后，每月听众数移到艺人名下方。UI Automator 记录第一行的读屏文本为「第1名，星街すいせい，每月听众976,173，30天变化+159,630」。上一期、回放、时间范围及排序按钮的可点击区域高度均为 72 像素，即 48 dp。结束后将系统字号恢复为 1.0。

升级测试的公开观测缓存由本项目的 Rust 工具在云端主机采集，已存在于专用模拟器上。公开网络回归独立运行，确认 73 条听众序列和 219 条艺人索引，星街すいせい的 46 支原创 MV 合计 603,488,037 次播放。应用不内置测试榜单或媒体。此次新 APK 的运行验证限于上述 Android 8.0 模拟器。下文的 Android 9、15、ARM64 转译与其他调试版测试保留原始版本信息。实体 ARM64 手机、个人 Holodex 授权、所有来源在设备端直接联网刷新及实际媒体播放仍未覆盖。

### 复核安装包

在两个已下载的不同版本 APK 所在目录中运行。先对比两个证书 SHA-256，并检查文件摘要。以下安装命令只用于专用测试设备。已从本仓库下载首发版的用户可以直接安装新版。

```bash
old=VTuber-Now-Music-0.1.0-preview.apk
new=VTuber-Now-Music-0.1.1-preview.apk
for file in "$old" "$new"; do
  apksigner verify --verbose --print-certs "$file"
  zipalign -c -P 16 4 "$file"
done
awk -v file="$new" '$2==file' SHA256SUMS | sha256sum --check -
adb install -r "$old"
adb shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n dev.roy.vtuber/.MainActivity
adb install -r "$new"
adb shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n dev.roy.vtuber/.MainActivity
adb shell dumpsys package dev.roy.vtuber | grep -E 'versionCode=|versionName=|firstInstallTime=|lastUpdateTime='
```

**English.** Both public builds share the same Android Debug test certificate. We reinstalled the downloaded 0.1.0 APK on a dedicated Android 8.0 emulator and updated directly to 0.1.1. The first-install timestamp and app UID stayed the same. We verified both installed files against the original APKs and retained the existing public cache and the locally followed artist. The 16 KB alignment checks cover both ABIs. This update was run on x86_64. Older test results below are version-specific.

---

# Android 0.1.0-preview 验证记录（历史）

本轮在 Linux x86_64 云端完成。系统没有 KVM，使用 Android SDK 官方模拟器和软件渲染。以下记录说明功能覆盖范围，不用于衡量手机帧率或启动速度。

## 构建和包检查

| 项目 | 核验结果 |
|---|---|
| 工具链 | Rust 与 Cargo 1.91.1，Temurin JDK 17.0.21，Android SDK 35、Build Tools 35.0.0、NDK 28.2.13676358，Gradle 8.11.1，AGP 8.9.2，Kotlin 2.1.21 |
| 应用 | `dev.roy.vtuber` · 版本代码 1 · Android 8.0+ · target SDK 35 · R8 压缩 · `debuggable=false` |
| 签名 | Android Debug 测试证书，`apksigner verify --verbose --print-certs` 通过 APK Signature Scheme v2 |
| 证书 SHA-256 | `89c34c1cea13717675ee2352ad02373f3d8876b7c1c92eaf1109925c93be2239` |
| 发布 APK SHA-256 | `31a01e662cdd577246a0f90d988d60645e077db5f9bd269f2b799877ddf09ffa` |
| 原生库 | `arm64-v8a` 和 `x86_64` 均含 Rust `libvtuber.so` 和 AndroidX `libandroidx.graphics.path.so`。检查四个库的 64 位 ELF 类型、真实处理器架构、所有 LOAD 段、ZIP 数据偏移、压缩状态和三项 JNI 导出。`zipalign -c -P 16 4` 通过。 |
| Lint | 离线模式 0 个错误、2 个警告。Espresso 测试依赖 3.5.0 有更新，启动图标目录的 `v26` 限定被标记为可省略。保留该限定以满足当前 AAPT 工具链的自适应图标检查。 |
| 安装和启动 | Android 9（4 KB 页）与 Android 15（16 KB 页）两台 x86_64 模拟器均从启动器入口运行同一预览 APK。Android 15 另一次指定 `arm64-v8a`，通过系统 `libndk_translation.so` 加载 ARM64 版 Rust 库。设备包信息、前台 Activity 和原生加载日志与架构相符。三次通过 `pm path` 和 `adb pull` 回读并使用 `cmp` 对比，均与发布文件逐字节一致。 |
| 独立构建 | 从 Git 导出的 `846353d` 重新编译 Rust 与 Android，另在独立构建目录从同一应用源码构建。两个 APK 均验签通过，116 个归档文件的顺序、名称和内容逐字节一致。差异仅限 APK 签名块。发布使用前者，后续变更为测试、验包脚本与文档。 |

签名信息用于对照本次下载。自行构建会用本机 Android Debug 密钥，不能保证与本次 APK 互相覆盖安装。没有创建或上传生产签名凭据。

## 对照版本

2026-12-26 核验了 [ScriptingApp/scripts 第 19 号合并请求](https://github.com/ScriptingApp/scripts/pull/19)及当时的[上游发布](https://github.com/ScriptingApp/scripts/releases/tag/scripts-51884025373-1) `scripts-51884025373-1`。直接从 latest 下载的两个包均通过 ZIP 完整性检查，文件摘要与 GitHub API 公布的值相同。

| 上游脚本 | 版本 | 安装包 SHA-256 |
|---|---|---|
| [VTuber Now](https://github.com/ScriptingApp/scripts/releases/latest/download/vtuber-now.scripting) | 2.1.0 | `5983f05f39737ecfc44bbfd73cc6f7d4c04f9dda01c0b329b74544c97da75ee4` |
| [VTuber Music](https://github.com/ScriptingApp/scripts/releases/latest/download/vtuber-music.scripting) | 3.1.0 | `0f7aed46586f59bdd7df31853daec165b53a7f590deb15e3d1a789f0c855e286` |

下载链接会随上游发布更新。交付前再次检查[后续版本](https://github.com/ScriptingApp/scripts/releases/tag/scripts-51895733555-1)，两份安装包的 SHA-256 均未改变。个人仓库的两份 `trend.tsx` 和 Music 的 `musicTrend.tsx` 与上述安装包逐字节相同。两份 `ranking.tsx` 只多了字体和成员配色的导入与渲染差异，排序、日期与回放逻辑相同。个人仓库原有脚本元数据保持不变。

## 验证范围

| 测试 | 结果和边界 |
|---|---|
| Rust 离线测试 | 35 项通过。日期、时区、缺失与负变化、准确基准、月报校验、延迟更新、分页中断、重复视频、分类、合计、存储、过期、取消、限流、组织隔离、请求失效、单日观测和动作状态。`cargo fmt --check` 与 Clippy 的 `-D warnings` 通过。 |
| TypeScript 与 Rust 对照 | 48 项固定样例、14 组实采数据对照通过。Node 24.22.3 + TypeScript 5.9.3 直接加载本仓库两套 `ranking.tsx`，并取出 `trend.tsx` 的日期取样函数。测试总量、差值、同分、稀疏日期、名次变化、回放帧、条形比例、7/30 天切换、300/600/1800 秒过期边界、直播时长、听众日期、原创跨页去重和 Musicdex 分类。 |
| 既有 Scripting 回归 | 103 项通过。未改动脚本、测试、截图或 `scripting-repo.json`。 |
| 主机端 Android | 3 项真实 JNI 和格式测试，13 项 Robolectric 原生绘图模式 Compose 测试通过。覆盖来源专用空状态、刷新失败保留旧数据、跨页共享头像、搜索、1.6 倍字体、宽屏深色、屏幕阅读语义、图表操作及两个外部 Intent。 |
| Android 设备测试 | Android 9 上的 3 项 AndroidJUnitRunner 仪器测试全部通过。使用可调试 APK 和真实 Rust JNI 库。重建 Activity 时保留所选指标并可切回，导航覆盖 Now、Music、艺人和歌曲。实采缓存路径核对前后日期、两种排行进入趋势、逐点查数与四类歌曲。使用 ActivityMonitor 拦截两种官方 HTTPS ACTION_VIEW 及底栏入口，验证换曲后的视频 ID 和 URL 一致，没有加载外部媒体。 |
| 公开网络 | Rust 客户端实测 30 天频道历史、73 条听众序列、40 场日程、19 个官方发行条目、219 条歌曲站艺人索引。星街すいせい为 46 支原创 MV，共 603,488,037 次播放。日程数和观看数会随采集时间变化。 |

实采对照按 APK 的频道目录读取同一份观测缓存，最多保留各序列最近 62 个观测点供近月榜和基准日使用。Now 两个指标各查 7 天与 30 天总量榜、增量榜，Music 三个指标各查 30 天总量榜和增量榜。检查每个日期的频道名次、总量、差值、分数、升降、暂用昨日值标记、柱长比例，以及回放序列和每位艺人的日期、数值、相对首日差值。实采测试关注相同输入下算法的一致性，网络来源解析另作测试。

合成测试数据仅用于 `core/tests`、`core/examples/parity.rs`、`tools/parity.cjs` 及 Android 测试源集。使用合成数据的主机测试没有生成展示截图。截图中的榜单由公开来源实采，安装包不带这些观测值。

## 实拍与复核

云端主机的 Rust 采集器于 2026-12-26 从公开来源抓取元数据。模拟器无法直接访问全部来源。主机仅将实采统计和头像缓存导入专用测试设备上的可调试应用，再使用同签名的预览 APK 覆盖安装。原图与操作路径见[完整图集](screenshots/README.md)。

- [Now 排行](screenshots/now-rank.png)和[个人趋势](screenshots/now-trend.png)对应 2026-12-25。当天有 57 个频道上报播放数。星街すいせい的频道总播放为 1,450,327,216。榜单相对 7 天前的 1,869,221,763 次，变化为 −418,894,547 次。趋势相对 11 月 26 日的 1,843,909,747 次，变化为 −393,582,531 次。保留来源的负变化，不推测原因。
- [Music 排行](screenshots/music-rank.png)和[个人趋势](screenshots/music-trend.png)对应 2026-12-24。73 个频道有听众记录。该艺人的每月听众为 976,173，相对 11 月 24 日的 816,543 人增加了 159,630 人。趋势图共展示 11 次实测，包括 30 天前的基准点。虚线只跨越缺失日期。[回放中的排名变化](screenshots/music-replay.png)显示第 8 期（12 月 18 日）第 5 名较上一期上升 1 位。
- [原创](screenshots/music-songs.png) · [翻唱](screenshots/music-cover.png) · [歌回](screenshots/music-karaoke.png) · [全部](screenshots/music-all.png)。在已采集的该艺人 156 条记录中，46 条原创、73 条翻唱、30 场歌回，另有 7 条分类不明，只保留在「全部」。
- [原创播放总量](screenshots/music-originals.png)覆盖 2026-12-26 实采完整的 62 个频道。[首次观测](screenshots/music-single.png)显示绝对值。[历史不足](screenshots/music-empty.png)不生成 30 天增量。
- [播放选项](screenshots/play-options.png)和[选曲栏](screenshots/mini-player.png)记录同一曲目。已检查翻页、换曲、收起、跨页保留及关闭。缩略图服务在该网络下不可用，界面使用程序绘制的唱片图标。未下载或播放受保护音乐。

## 复现

按[构建说明](README.md)准备环境。从仓库根目录开始。

```bash
# 核心、真实网络和跨语言对照
cd android/core
cargo fmt --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked --all-targets
cargo test --locked --test public -- --ignored --nocapture
cargo test --locked --test program_sources fetch_nine_sources -- --ignored --nocapture
# 若本机留有对应时点的公开响应，文件名见 core/tests/program_sources.rs
GUIDE_SOURCES=/path/to/2026-12-29-responses cargo test --locked --test program_sources replay_nine_sources -- --ignored --nocapture
cd ../..
tsdir="$(mktemp -d)"
npm install --prefix "$tsdir" typescript@5.9.3
export NODE_PATH="$tsdir/node_modules"
node --test --test-concurrency=1 tests/*.cjs
node --test android/tools/parity.cjs

# 构建、主机测试和静态检查
cd android
./gradlew :app:assembleDebug :app:assembleDebugAndroidTest :app:testDebugUnitTest :app:lintDebug :app:assemblePreview
./tools/verify-apk.sh app/build/outputs/apk/preview/app-preview.apk
```

### 在专用模拟器上运行

以下命令只在选定的测试设备上运行。未配置缓存时，设备测试中的实采数据路径会跳过。指定 `publicCache=true` 时，应先准备可用的公开缓存。代码使用相同的元数据解析器和缓存结构，不通过 WebView 加载数据。

```bash
# 在 android/ 目录，替换为 adb devices 返回的专用模拟器编号
serial=emulator-5554
adb -s "$serial" install -r app/build/outputs/apk/debug/app-debug.apk
adb -s "$serial" install -r app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk

# 独立冷启动。首次断言前不触碰底栏，检查 Now 首页及烤肉、收藏和迷你栏
adb -s "$serial" shell am force-stop dev.roy.vtuber
adb -s "$serial" shell am instrument -w -r -e coldEntry true \
  -e class 'dev.roy.vtuber.AppEntryTest#contentHomeAndOfficialHandoff' \
  dev.roy.vtuber.test/androidx.test.runner.AndroidJUnitRunner

# 默认全套用例允许跨 Activity 保留 Rust 会话
adb -s "$serial" shell am instrument -w dev.roy.vtuber.test/androidx.test.runner.AndroidJUnitRunner

# 可选，在允许访问公开站点的主机采集测试缓存
cache_dir="$(mktemp -d)"
(cd core && cargo run --locked --example public_cache -- "$cache_dir" --include-originals)
(cd core && cargo run --locked --example public_art -- "$cache_dir")
VTUBER_PUBLIC_CACHE="$cache_dir" node --test tools/parity.cjs
python3 tools/seed-emulator.py "$serial" "$cache_dir"
adb -s "$serial" shell am instrument -w -e publicCache true dev.roy.vtuber.test/androidx.test.runner.AndroidJUnitRunner

# 使用相同测试证书升级为不可调试的预览 APK
apk=app/build/outputs/apk/preview/app-preview.apk
adb -s "$serial" install -r "$apk"
adb -s "$serial" shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n dev.roy.vtuber/.MainActivity
path="$(adb -s "$serial" shell pm path dev.roy.vtuber | tr -d '\r' | sed 's/^package://')"
adb -s "$serial" pull "$path" "$cache_dir/installed.apk"
cmp "$apk" "$cache_dir/installed.apk"
adb -s "$serial" exec-out screencap -p > "$cache_dir/screen.png"
```

这里给出的是通用的 ADB 截图命令。本组模拟器也使用了 `adb -s "$serial" emu screenrecord screenshot /absolute/path/screen.png` 保存原始画面，未添加边框或替换界面元素。读取页大小可用 `adb -s "$serial" shell getconf PAGE_SIZE`，旧系统可用 `adb -s "$serial" shell 'grep -m1 KernelPageSize /proc/self/smaps'`。Android 设备上的实际库架构可在 `adb -s "$serial" shell dumpsys package dev.roy.vtuber` 的 `primaryCpuAbi` 字段查看。

`seed-emulator.py` 使用 `run-as`，仅能操作已安装可调试版本的专用模拟器。它会替换该测试环境的公开统计和图片缓存，不导入用户关注或密钥。采集器顺序请求并复用缓存。实时站点会变动，重新采集的数值不一定与这组截图一致。遇到限流请按网站要求等待。

## 发布后复核

从 [GitHub Release](https://github.com/hamletroyophelia/VTuber-Now-Music/releases/tag/android-v0.1.0-preview) 顶部的 APK 入口下载测试包。发布标签 `android-v0.1.0-preview` 指向 `94ceb26`，干净源码来自 [`91d8fbd`](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/91d8fbda3b6426a41f1816b7aaba5d6778f80aa5)。两次提交只相差 `android/distribution/` 下的五个文件。

- Chrome 从公共发布页面下载的 APK 为 13,179,034 字节。它与版本标签下的 APK、发布前验过的 APK 以及设备回读的 `base.apk` 逐字节相同。证书和摘要见上表。
- 逐项访问发布说明中的 18 个地址，检查图片原始字节、安装链接锚点以及下载完整性。另下载 GitHub 自动生成的两种标签归档，均含全部 30 张原图和五个发布文件。原有 Scripting 的 `main.zip` 链接有效，主分支不含 APK。
- [单独下载的源码 ZIP](https://raw.githubusercontent.com/hamletroyophelia/VTuber-Now-Music/refs/tags/android-v0.1.0-preview/android/distribution/VTuber-Now-Music-0.1.0-preview-source.zip) 解压后有 242 个文件，逐一与发布源码提交比较。在新目录使用本地已缓存依赖构建，85 个 Gradle 任务全数执行。两份 APK 都通过签名和 16 KB 对齐检查。116 个条目的名称、顺序、数据与偏移均相同。签名块前后的文件内容分别逐字节相同，8,192 字节的签名块存在差异。
- 在下载版源码上重跑 35 项 Rust 离线测试、1 项公开站点测试、62 项 TypeScript 与 Rust 对照、103 项 Scripting 回归和 16 项 Android 主机测试，全部通过。公开日程此时为 41 条。Lint 仍是 0 个错误和 2 个警告。
- Android 9 从已发布的下载包覆盖安装后，通过启动器进入 Now，切换视频播放并打开艺人趋势。确认当前值与此前实拍一致。
- 在 Android 8.0（API 26，`OSR1.180418.004`，x86_64，4 KB 页）重新使用 Chrome 下载的 APK，在 480 × 960、240 dpi 的模拟器验证最低支持版本。`pm path` 回读的文件与下载包一致。冷启动时没有导入缓存。无法连接公开站点时显示空榜，重试后进入加载状态，点停止后保留已核实的记录。UI Automator 在当前视口读到「无法连接数据源，请检查网络」与「重试」。错误栏重试按钮是 72 × 72 px（48 × 48 dp）。
- 使用同签名调试版本导入同一批 154 个公开缓存文件后，重新安装并回读浏览器下载的预览版，哈希仍相同。Now 视频播放榜首的读屏描述包含「第1名，星街すいせい，视频播放1,450,327,216，7天变化−418,894,547」。打开两张榜的首行，分别看到频道播放量 1,450,327,216 与每月听众 976,173。

### 最低支持版本的实拍

此处的补充原图来自 320 dp 宽的 Android 8.0 模拟器，独立于首发版的 [30 张截图](screenshots/README.md)。

| 首次启动无法联网 | 点击重试 | 停止更新后 |
|:---:|:---:|:---:|
| [<img src="verification/android8-offline.png" width="192" alt="连接失败，榜单为空">](verification/android8-offline.png) | [<img src="verification/android8-retrying.png" width="192" alt="重试，正在读取排行">](verification/android8-retrying.png) | [<img src="verification/android8-cancel.png" width="192" alt="手动停止，暂时无可用记录">](verification/android8-cancel.png) |

| Now 视频播放 | Now 个人趋势 | Music 每月听众 | Music 个人趋势 |
|:---:|:---:|:---:|:---:|
| [<img src="verification/android8-now-rank.png" width="185" alt="频道播放排行">](verification/android8-now-rank.png) | [<img src="verification/android8-now-trend.png" width="185" alt="星街すいせい的频道播放">](verification/android8-now-trend.png) | [<img src="verification/android8-music-rank.png" width="185" alt="每月听众排行">](verification/android8-music-rank.png) | [<img src="verification/android8-music-trend.png" width="185" alt="星街すいせい的每月听众">](verification/android8-music-trend.png) |

### 从终端核对下载

在同一个空目录中执行。`SHA256SUMS` 包含四项。以下命令只下载并检查 APK。

```bash
base="https://raw.githubusercontent.com/hamletroyophelia/VTuber-Now-Music/refs/tags/android-v0.1.0-preview/android/distribution"
apk="VTuber-Now-Music-0.1.0-preview.apk"
curl --fail --location --output "$apk" "$base/$apk"
curl --fail --location --output SHA256SUMS "$base/SHA256SUMS"
awk -v file="$apk" '$2==file' SHA256SUMS | sha256sum --check -
```

macOS 可将最后的 `sha256sum --check -` 换成 `shasum -a 256 -c -`。校验值用于发现下载损坏，签名证书另用 `apksigner` 核对。

<a id="compact"></a>
## 窄屏排版修正

以下结果对应发布后的[窄屏修正提交 `534e760`](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/534e760afc8b502323feb488a1f16c7b8bdb63df)。上面的 `android-v0.1.0-preview` 标签、下载文件和哈希保持原样。要复现首发版请用发布说明中的独立源码 ZIP。

1. 在同一台 Android 8.0 模拟器上，首发包的 Music 标题只显示了「VTuber M…」。Now 的「7 天变化」中，最后一个字单独换到了第二行。
2. 新增四项 320 dp 回归测试。其中两项在旧实现上能复现问题。首发包分别让「最新记录 · 30 天变化」和 1.6 倍字号下的「正在回放 · 7 天变化」占了两行。现在按可用宽度缩短标题和日期说明。日期旁无法并排放下三个 48 dp 按钮时，按钮整体移到下一行。
3. [Compose 测试](app/src/test/java/dev/roy/vtuber/ComposeTest.kt)核对标题、日期、变化说明的实际行数、可见字符、行边界和省略标记，并触发播放、暂停与下一期。歌曲行按字段换行，避免播放数字和单位分开。入榜人数和筛选菜单也分组排列。主机测试共 20 项通过，包含 17 项 Compose 和 3 项 JNI。Lint 仍为 0 个错误和 2 个警告。
4. [合入同期的 iOS 标签页和图片预览改动](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/e1ab13b9c65da6b168f11263d720064130d51683)后，Scripting 测试从首发版的 103 项增加到 112 项，全数通过。对照两份 TypeScript 脚本的 62 项测试也全部通过。
5. 在 Android 8.0 上启用实采缓存，使用调试构建运行 AndroidJUnitRunner。页面重建、跨页面导航、榜单与分类及播放跳转三项设备测试全部通过。最后一项使用系统 ActivityMonitor 捕获两种外部跳转，校验官方域名和所选视频 ID，未获取媒体。带起始秒数的链接另在主机测试中核对。
6. 使用相同测试证书，将主分支的 `assemblePreview` 安装到上述 Android 8.0 模拟器。APK 通过验签、16 KB ZIP 和 ELF 对齐检查，设备回读与安装文件逐字节相同。与首发版的 116 个归档项目逐项比较，只有 `classes.dex` 和 `assets/dexopt/` 下的两份配置文件发生变化。原生库、频道目录和其余文件未变。此构建仅用于本轮窄屏验证，版本代码仍为 1，文件摘要为 `855de488091ebca6659c1d967cca517b572e54dbd30259e5f459c67d44659eac`。

| 修正后 Now | 修正后 Music | 分类与播放次数 | 1.6 倍字号 |
|:---:|:---:|:---:|:---:|
| [<img src="verification/compact-now.png" width="185" alt="Now 标题、视频播放与回放日期">](verification/compact-now.png) | [<img src="verification/compact-music.png" width="185" alt="Music 标题与 30 天变化同屏">](verification/compact-music.png) | [<img src="verification/compact-songs.png" width="185" alt="歌曲播放次数与单位同一行">](verification/compact-songs.png) | [<img src="verification/compact-large.png" width="185" alt="大字号下的统计范围与回放操作">](verification/compact-large.png) |

在 1.6 倍字号下，[向上滚动查看完整榜单行](verification/compact-large-list.png)。UI Automator 读取到「第1名，星街すいせい，每月听众976,173，30天变化+159,630」。上一期、回放按钮和两个筛选按钮的可点击区域高度均为 72 px（48 dp）。


## 尚未覆盖

- 尚未在实体 ARM64 手机上实测。模拟器采用 CPU 转译，Android 15 初次启动时系统组件曾出现无响应提示，不据此估计真实设备性能。
- 没有个人 Holodex 密钥，未实测需要授权的额外组织、场次、时长和 Musicdex 接口。覆盖了离线解析、分页、失败与密钥隔离测试。公开元数据依赖来源的可用性和格式，未验证全部来源从 Android 终端端到端联网更新。
- 官方播放入口的验证止于系统 Intent。未登录第三方服务、播放或下载媒体。图表无障碍操作有自动测试，仍需在实体设备上结合 TalkBack 和外接键盘进行人工评估。

[界面评审及参考](REFERENCES.md) · [数据使用与隐私](PRIVACY.md) · [Android 16 KB 文档](https://developer.android.com/guide/practices/page-sizes) · [apksigner](https://developer.android.com/tools/apksigner)
