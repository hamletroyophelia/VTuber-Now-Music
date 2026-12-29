# VTuber Now & Music · Android 0.3.0-preview

[使用和安装](../../README.md#preview-030) · [运行记录和校验值](../../TESTING.md#preview-030) · [公开内容来源](../../core/data/README.md) · [隐私](../../PRIVACY.md)

## 如何核对画面

- 本次预览包的 SHA-256 是 `9e121c43257425c5cfc9521c5c8a763eeed70c584ab7d15fdc5bbca18be5d8ef`。安装后用 `adb shell pm path dev.roy.vtuber` 定位 `base.apk`，拉回主机逐字节比较。
- 「采集时在播」描述官方日程里的标记。快照采于 2026-12-29 14:10 UTC，页面按设备时区显示。实际播放和回放权限以平台为准。
- 封面或头像请求失败时应用绘制备用图。选曲后迷你栏保留入口，打开官方播放选项后由用户决定是否跳转。应用不会自行开始播放。

## Android 9 升级后的节目首页

API 28，x86_64，720 × 1560 像素，300 dpi（384 × 832 dp）。从 0.2.0-preview 覆盖升级，首次启动落在 Now。旧版关注的成员与公开历史记录仍然可见。下方是操作应用得到的模拟器原图，点开可以查看细节。

| Now 首页 | 采集时在播 | 直播预告 | 中文烤肉 |
|:--:|:--:|:--:|:--:|
| [<img src="app28-home.png" width="192" alt="Now 首页">](app28-home.png) | [<img src="app28-live.png" width="192" alt="采集时在播">](app28-live.png) | [<img src="app28-next.png" width="192" alt="直播预告">](app28-next.png) | [<img src="app28-clips.png" width="192" alt="中文烤肉">](app28-clips.png) |

首张卡为ときのそら的歌回。来源连接失败时保留节目和原采集时间，可点「重试」。烤肉标题下方标明译制组。下方的窄屏实测中还检查了翻译视频、文章和原直播三种入口。

### 从 MV 找到歌回

| Music 精选 | MV | 原创 | 翻唱 |
|:--:|:--:|:--:|:--:|
| [<img src="app28-music.png" width="192" alt="Music 精选">](app28-music.png) | [<img src="app28-mv.png" width="192" alt="MV">](app28-mv.png) | [<img src="app28-original.png" width="192" alt="原创">](app28-original.png) | [<img src="app28-cover.png" width="192" alt="翻唱">](app28-cover.png) |

「めにしゅき♡ラッシュっしゅ!」在翻唱列表只出现一次。该作品的无障碍说明列出不知火フレア、尾丸ポルカ、儒烏風亭らでん和虎金妃笑虎四人。进入歌回分类，打开桃鈴ねね的整场节目，点「选作当前曲目」后返回列表。官方发行另有独立栏目。

| 整场歌回 | 节目与参与成员 | 选中歌回后的迷你栏 | 官方发行 |
|:--:|:--:|:--:|:--:|
| [<img src="app28-karaoke.png" width="192" alt="整场歌回">](app28-karaoke.png) | [<img src="app28-song.png" width="192" alt="节目与参与成员">](app28-song.png) | [<img src="app28-mini.png" width="192" alt="选中歌回后的迷你栏">](app28-mini.png) | [<img src="app28-release.png" width="192" alt="官方发行">](app28-release.png) |

### 追看一位艺人

从节目或作品可进入艺人页。这里用星街すいせい核对「节目」与「歌曲」的区别，点「だって僕は」展开 YouTube 和 YouTube Music 的官方选项。选择「收起到下方」后回到 Now，之前浏览的往期节目和所选作品都还在。未发出播放请求。

| 往期节目 | 艺人节目 | 艺人歌曲 |
|:--:|:--:|:--:|
| [<img src="app28-archives.png" width="192" alt="往期节目">](app28-archives.png) | [<img src="app28-artist-shows.png" width="192" alt="艺人节目">](app28-artist-shows.png) | [<img src="app28-artist-songs.png" width="192" alt="艺人歌曲">](app28-artist-songs.png) |

| 官方播放选项 | 收起后的艺人页 | 切回 Now |
|:--:|:--:|:--:|
| [<img src="app28-artist-options.png" width="192" alt="官方播放选项">](app28-artist-options.png) | [<img src="app28-artist-mini.png" width="192" alt="收起后的艺人页">](app28-artist-mini.png) | [<img src="app28-now-mini.png" width="192" alt="切回 Now">](app28-now-mini.png) |

### 需要时查看排行和趋势

用 Now 与 Music 各自的右上角「排行」进入。以下四张图来自该模拟器已保存的公开历史记录。Now 选择 12 月 23 日的频道视频播放，点第二名。Music 选择 12 月 24 日的每月听众，点第一名。两次查看的都是星街すいせい，前者有 28 个日期，后者有 11 个日期。数值和日期均以画面为准。

| Now 视频播放 | Now 个人趋势 | Music 每月听众 | Music 个人趋势 |
|:--:|:--:|:--:|:--:|
| [<img src="app28-nviewsfull.png" width="192" alt="Now 视频播放">](app28-nviewsfull.png) | [<img src="app28-ntrend.png" width="192" alt="Now 个人趋势">](app28-ntrend.png) | [<img src="app28-mboard.png" width="192" alt="Music 每月听众">](app28-mboard.png) | [<img src="app28-mtrend.png" width="192" alt="Music 个人趋势">](app28-mtrend.png) |

设备缓存的最新一期 Now 订阅数据只覆盖 1 人。选择「查看 12.23 · 76 人」可以查看覆盖更完整的历史榜单。界面标明是历史记录，可以选择「回到最新」。两幅截图使用同一份缓存，缺失日期没有补零。

| 最新一期只有一人 | 手动切换至有 76 人记录的 12 月 23 日 |
|:--:|:--:|
| [<img src="app28-nboard.png" width="192" alt="最新一期只有一人">](app28-nboard.png) | [<img src="app28-nfull.png" width="192" alt="手动切换至有 76 人记录的 12 月 23 日">](app28-nfull.png) |

## Android 15 · 直播、音乐与中文烤肉

API 35，720 × 1560 像素，300 dpi。先从 0.2.0 更新，确认应用用 x86_64 库启动。进入 Now 首页后切换到中文烤肉。下面两张记录了按日期排列的节目和译制视频。

| 直播与节目首页 | 中文烤肉 |
|:--:|:--:|
| [<img src="app35x-home.png" width="192" alt="直播与节目首页">](app35x-home.png) | [<img src="app35x-clips.png" width="192" alt="中文烤肉">](app35x-clips.png) |

### 深色模式下选一场歌回

在同一台模拟器上指定 ARM64 安装这份 APK。重启模拟器后，核对设备上的文件，点桌面应用图标进入。该系统使用 `libndk_translation.so` 运行 ARM64 库。画面由 Android SDK 模拟器直接截取。第一张的系统时钟尚未显示，第二张的进度条表示 Music 正在检查来源。

| Now 首页 | Music 精选 | 翻唱 | 歌回 |
|:--:|:--:|:--:|:--:|
| [<img src="app35arm-home.png" width="192" alt="Now 首页">](app35arm-home.png) | [<img src="app35arm-music.png" width="192" alt="Music 精选">](app35arm-music.png) | [<img src="app35arm-cover.png" width="192" alt="翻唱">](app35arm-cover.png) | [<img src="app35arm-karaoke.png" width="192" alt="歌回">](app35arm-karaoke.png) |

打开桃鈴ねね的歌回，点「选作当前曲目」。回到 Now，歌回留在底部。切到烤肉列表，仍能从这里回到同一作品。

| 整场歌回 | 选作当前曲目 | 切到 Now | 切到烤肉 |
|:--:|:--:|:--:|:--:|
| [<img src="app35arm-song.png" width="192" alt="整场歌回">](app35arm-song.png) | [<img src="app35arm-mini.png" width="192" alt="选作当前曲目">](app35arm-mini.png) | [<img src="app35arm-now-mini.png" width="192" alt="切到 Now">](app35arm-now-mini.png) | [<img src="app35arm-clips-mini.png" width="192" alt="切到烤肉">](app35arm-clips-mini.png) |

### 从译制片段找到艺人

第一条中文烤肉有译制视频、原直播和出处三个入口。点宙科そぴあ进入她的节目页，可继续找有关她的片段。此时点底部的歌名，能看到桃鈴ねね这场歌回的 YouTube 和 YouTube Music 选项。再点「收起到下方」回到宙科そぴあ的节目。收起后的画面与打开选项前逐字节相同，图中只列出一次。未请求播放。

| 烤肉来源与参与艺人 | 艺人节目 | 保留的歌回及官方选项 |
|:--:|:--:|:--:|
| [<img src="app35arm-clip-detail.png" width="192" alt="烤肉来源与参与艺人">](app35arm-clip-detail.png) | [<img src="app35arm-clip-artist.png" width="192" alt="艺人节目">](app35arm-clip-artist.png) | [<img src="app35arm-mini-options.png" width="192" alt="保留的歌回及官方选项">](app35arm-mini-options.png) |

### 恢复浅色

恢复到测试前的浅色设置。艺人、节目列表和之前选中的歌回都还在。向上滚动后，页尾的 YouTube 按钮完整出现在迷你栏上方。

| 恢复浅色后的节目页和选曲 |
|:--:|
| [<img src="app35arm-light-shows.png" width="192" alt="恢复浅色后的节目页和选曲">](app35arm-light-shows.png) |

Android 15 的系统服务曾在测试期间超时。以上 ARM64 画面均来自重新启动模拟器后的同一应用进程。该映像为应用模拟 16 KB 页，内核报告 4 KB 页。详细操作、故障和限制见[安装与兼容性](../../TESTING.md#preview-030)。

<a id="wide"></a>
## 全新安装 · 800 × 600 dp

Android 8.0，x86_64，1200 × 900 像素，240 dpi。在另一台没有安装过本应用的 Android SDK 模拟器上直接安装。设备没有导入关注、收藏、图片或历史记录。先用启动器打开，然后用左侧导航切换频道。

### 首屏问题

| 初次打开 Now | 初次打开 Music |
|:--:|:--:|
| [<img src="clean26-home.png" width="400" alt="初次打开 Now">](clean26-home.png) | [<img src="clean26-music.png" width="400" alt="初次打开 Music">](clean26-music.png) |

0.3.0 的宽屏首图占用了过多垂直空间。打开 Now 后可见ときのそら的封面，节目名称和时间要下滑才能看到。Music 精选也需要滚动才能看到合作艺人的署名。下面是切换到独立分类后的实际画面。

| 采集时在播的节目 | 中文烤肉和译制组 |
|:--:|:--:|
| [<img src="clean26-live.png" width="400" alt="采集时在播的节目">](clean26-live.png) | [<img src="clean26-clips.png" width="400" alt="中文烤肉和译制组">](clean26-clips.png) |

| 直播预告 | 往期节目 |
|:--:|:--:|
| [<img src="clean26-next.png" width="400" alt="直播预告">](clean26-next.png) | [<img src="clean26-archives.png" width="400" alt="往期节目">](clean26-archives.png) |

| 合作 MV | 原创曲 |
|:--:|:--:|
| [<img src="clean26-mv.png" width="400" alt="合作 MV">](clean26-mv.png) | [<img src="clean26-original.png" width="400" alt="原创曲">](clean26-original.png) |

| 翻唱 | 整场歌回 |
|:--:|:--:|
| [<img src="clean26-cover.png" width="400" alt="翻唱">](clean26-cover.png) | [<img src="clean26-karaoke.png" width="400" alt="整场歌回">](clean26-karaoke.png) |

| 官方发行 | 首次打开稍后看 |
|:--:|:--:|
| [<img src="clean26-release.png" width="400" alt="官方发行">](clean26-release.png) | [<img src="clean26-saved.png" width="400" alt="首次打开稍后看">](clean26-saved.png) |

关注页和稍后看提示如何添加内容。0.3.0 在空关注和本地收藏页仍显示更新进度与网络错误。图中日程、文章、作品和发行来自随包的公开选录。时间与来源状态见画面。

## Android 8.0 窄屏

API 26，x86_64，480 × 960 像素，240 dpi（320 × 640 dp）。预览包覆盖安装在测试包之上，已有收藏和公开缓存仍能使用。首屏明确标出快照时间和网络状态。打开烤肉后向上滑动，能看到原直播、字幕组出处和参与艺人。点击图片可查看原始分辨率。

| Now 首页与重试 | 中文烤肉 | 标题与译制组 | 原直播与出处 |
|:--:|:--:|:--:|:--:|
| [<img src="app26-home.png" width="192" alt="Now 首页与重试">](app26-home.png) | [<img src="app26-clips.png" width="192" alt="中文烤肉">](app26-clips.png) | [<img src="app26-clip-detail.png" width="192" alt="标题与译制组">](app26-clip-detail.png) | [<img src="app26-attribution.png" width="192" alt="原直播与出处">](app26-attribution.png) |

| 保留的稍后看 | Music 精选 | 歌回列表 | 选作当前曲目 |
|:--:|:--:|:--:|:--:|
| [<img src="app26-saved.png" width="192" alt="保留的稍后看">](app26-saved.png) | [<img src="app26-music.png" width="192" alt="Music 精选">](app26-music.png) | [<img src="app26-karaoke.png" width="192" alt="歌回列表">](app26-karaoke.png) | [<img src="app26-song.png" width="192" alt="选作当前曲目">](app26-song.png) |

| 歌回迷你栏 | 返回烤肉页 | 官方播放选项 | 重启后的最近选择 |
|:--:|:--:|:--:|:--:|
| [<img src="app26-mini.png" width="192" alt="歌回迷你栏">](app26-mini.png) | [<img src="app26-now-mini.png" width="192" alt="返回烤肉页">](app26-now-mini.png) | [<img src="app26-options.png" width="192" alt="官方播放选项">](app26-options.png) | [<img src="app26-history.png" width="192" alt="重启后的最近选择">](app26-history.png) |

通过 `uiautomator dump` 读取应用节点。在首页，节目分类、日程、刷新、重试、搜索和排行入口的可点击区域高度均为 48 dp，底部导航为 80 dp。详情滚动到操作区后，实测「查看原直播」「烤肉出处」与收藏按钮高度均为 48 dp。此项验证可访问性树和可点击区域，尚未完成 TalkBack 朗读或外接键盘的人工走查。

从歌回选中桃鈴ねね的作品，切换到 Now 时保留同一作品和上次浏览的烤肉分类。完全停止进程并再次从启动器进入，首屏为 Now 首页。「艺人 → 最近选择」首条仍是这场歌回。

[回到 Android 使用说明](../../README.md) · [查看测试、安装包签名和未核实的项目](../../TESTING.md#preview-030) · [启动日志和原图 SHA-256](CheckOutput.txt)
