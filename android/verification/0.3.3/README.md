# VTuber Now & Music · Android 0.3.3-preview

[安装与使用](../../README.md#安装与操作) · [构建和设备验证](../../TESTING.md#preview-033) · [原始输出节选与 SHA-256](CheckOutput.txt) · [上一版横屏与收藏升级](../0.3.2/README.md)

以下均为在 Android SDK 模拟器中实际操作 APK 得到的 PNG 原图。升级前对照使用 0.3.2，其余界面来自 0.3.3。点击缩略图查看。测试从系统入口启动，逐台将安装后的 `base.apk` 取回，与试用包按字节比较。界面含公开节目、日期和署名。能否观看及当前是否在播请查看官方平台。

模拟器无法稳定连接内容源。主页使用采集于 2026-12-29 14:10 UTC 的公开节目单，时间按设备时区显示，部分图片为应用绘制的备用封面。上版保留了[全新安装的对照图](../0.3.2/README.md#刚安装时的横屏)。收录了 0.3.3 全新安装、从旧版覆盖升级及明确标明版本的升级前对照。

## 320 × 568 dp，先看节目

Android 8.0，API 26，480 × 852 像素，240 dpi，x86_64。以下三组对照使用同一台模拟器、相同显示尺寸、同一批公开节目和已有收藏。左列是旧包，右列是用 `adb install -r` 直接覆盖后从系统启动器进入的画面，期间没有卸载、清除数据或安装调试包。另有一台从未安装过此应用的同尺寸模拟器。

升级前，更新提示和失败信息占了首屏两行，只看得到封面和部分开播状态。升级后，标题有三行，接着是艺人ときのそら。系统可访问性树中，列表下边界为 660 px，标题范围为 513–621 px，署名为 629–656 px。两次进入 0.3.3 的首页都没有滑动。

| 0.3.2 升级前 · 节目首页 | 0.3.3 升级后 · 节目首页 |
|:--:|:--:|
| [<img src="prior32-home.png" width="239" alt="升级前的节目首页">](prior32-home.png) | [<img src="tab33-home.png" width="239" alt="升级后的节目首页">](tab33-home.png) |

| 0.3.2 升级前 · 百灯キョーコ的预告 | 0.3.3 升级后 · 百灯キョーコ的预告 |
|:--:|:--:|
| [<img src="prior32-following.png" width="239" alt="升级前的百灯キョーコ的预告">](prior32-following.png) | [<img src="tab33-following.png" width="239" alt="升级后的百灯キョーコ的预告">](tab33-following.png) |

| 0.3.2 升级前 · 已收藏的中文烤肉 | 0.3.3 升级后 · 已收藏的中文烤肉 |
|:--:|:--:|
| [<img src="prior32-saved.png" width="239" alt="升级前的已收藏的中文烤肉">](prior32-saved.png) | [<img src="tab33-saved.png" width="239" alt="升级后的已收藏的中文烤肉">](tab33-saved.png) |

两版中的预告和稍后看标题按界面节点提取后逐字相同。打开已收藏的切片可继续查看署名、原片和嘉宾。

### 同尺寸全新安装

安装前列出所有包，确认包含系统包且没有 `dev.roy.vtuber`。首次启动直接显示节目。音乐精选中的合作作品保留四位艺人署名。

| 首次打开 Now | 合作翻唱 MV | 翻唱 | 歌回 |
|:--:|:--:|:--:|:--:|
| [<img src="clean33-home.png" width="188" alt="首次打开 Now">](clean33-home.png) | [<img src="clean33-music.png" width="188" alt="合作翻唱 MV">](clean33-music.png) | [<img src="clean33-cover.png" width="188" alt="翻唱">](clean33-cover.png) | [<img src="clean33-karaoke.png" width="188" alt="歌回">](clean33-karaoke.png) |

| 还没关注成员 | 还没有收藏 | 点「去 Now 找节目」 |
|:--:|:--:|:--:|
| [<img src="clean33-following.png" width="243" alt="还没关注成员">](clean33-following.png) | [<img src="clean33-saved.png" width="243" alt="还没有收藏">](clean33-saved.png) | [<img src="clean33-return-now.png" width="243" alt="点「去 Now 找节目」">](clean33-return-now.png) |

## 在烤肉里找到嘉宾，再去 Music 选一场歌回

Android 8.0，API 26，480 × 960 像素，240 dpi，x86_64。此设备先由 0.3.0 更新到 0.3.3 调试构建执行测试，再覆盖安装 0.3.3 试用 APK。表格中使用的是最后一份 APK 的运行截图。

| 节目首页 | 中文烤肉 | 切片详情 | 原片、译制组和嘉宾 |
|:--:|:--:|:--:|:--:|
| [<img src="phone33-home.png" width="188" alt="节目首页">](phone33-home.png) | [<img src="phone33-clips.png" width="188" alt="中文烤肉">](phone33-clips.png) | [<img src="phone33-clip-info.png" width="188" alt="切片详情">](phone33-clip-info.png) | [<img src="phone33-clip-guests.png" width="188" alt="原片、译制组和嘉宾">](phone33-clip-guests.png) |

| Music 精选 | 歌回列表 | 桃鈴ねね的歌回 |
|:--:|:--:|:--:|
| [<img src="phone33-music.png" width="243" alt="Music 精选">](phone33-music.png) | [<img src="phone33-karaoke.png" width="243" alt="歌回列表">](phone33-karaoke.png) | [<img src="phone33-song.png" width="243" alt="桃鈴ねね的歌回">](phone33-song.png) |

| 选作当前曲目 | 回到 Now 的烤肉 | 展开播放选项 | 清除选曲后 |
|:--:|:--:|:--:|:--:|
| [<img src="phone33-mini.png" width="188" alt="选作当前曲目">](phone33-mini.png) | [<img src="phone33-now-mini.png" width="188" alt="回到 Now 的烤肉">](phone33-now-mini.png) | [<img src="phone33-options.png" width="188" alt="展开播放选项">](phone33-options.png) | [<img src="phone33-clear.png" width="188" alt="清除选曲后">](phone33-clear.png) |

窄屏页头显示「Now」。截图检查最初要求长标题「VTuber Now」，因此停在跨频道选曲的页面。复查后用系统节点中的选中标签、页面专属按钮和作品名定位。从这个状态继续展开官方入口、收起、清除选曲、打开译制切片，均通过。

## 从收藏回到烤肉里的四位参与者

回到直接升级的 480 × 852 像素手机，在「稍后看」打开索菲婭的切片。标题和译制组署名随内容保留。滑过视频与文章入口可以核对两颗已关注的心形图标。其余两位嘉宾保持未关注。

| 已收藏的切片 | 原片和出处 | 四位嘉宾和关注状态 |
|:--:|:--:|:--:|
| [<img src="tab33-clip-info.png" width="243" alt="已收藏的切片">](tab33-clip-info.png) | [<img src="tab33-clip-guests.png" width="243" alt="原片和出处">](tab33-clip-guests.png) | [<img src="tab33-clip-credit.png" width="243" alt="四位嘉宾和关注状态">](tab33-clip-credit.png) |

## 矮横屏的直播、烤肉与歌回

Android 8.0，API 26，1152 × 540 像素，240 dpi，x86_64。在[原有的 0.3.2 设备](../0.3.2/fresh32-home.png)上覆盖安装 0.3.3。旧版的快照时间曾在顶部和首条直播下方同时出现。升级后，滑到烤肉时快照时间移到顶栏，滑回首卡时回到节目下方。下列三个停留位置的应用节点中都只出现一次快照时间。

| 升级后打开 Now | 滚动到中文烤肉 | 滑回直播首卡 |
|:--:|:--:|:--:|
| [<img src="fresh33-home.png" width="243" alt="升级后打开 Now">](fresh33-home.png) | [<img src="fresh33-scrolled.png" width="243" alt="滚动到中文烤肉">](fresh33-scrolled.png) | [<img src="fresh33-unpin.png" width="243" alt="滑回直播首卡">](fresh33-unpin.png) |

| 四人合作翻唱 | 切到歌回 |
|:--:|:--:|
| [<img src="fresh33-music.png" width="368" alt="四人合作翻唱">](fresh33-music.png) | [<img src="fresh33-karaoke.png" width="368" alt="切到歌回">](fresh33-karaoke.png) |

| 空的关注动态 | 还没有收藏 | 点「去 Now 找节目」返回 |
|:--:|:--:|:--:|
| [<img src="fresh33-following.png" width="243" alt="空的关注动态">](fresh33-following.png) | [<img src="fresh33-saved.png" width="243" alt="还没有收藏">](fresh33-saved.png) | [<img src="fresh33-return-now.png" width="243" alt="点「去 Now 找节目」返回">](fresh33-return-now.png) |

## Android 9 的节目与音乐

API 28，720 × 1560 像素，300 dpi，x86_64。此设备保留了[0.3.0 的节目单与公开历史](../0.3.0/README.md)。从系统入口重开，直播卡下方可见中文烤肉。打开 Music 可以直接进入合作翻唱和歌回。

| Now 首页 | 烤肉与字幕组 | Music 精选 | 歌回 |
|:--:|:--:|:--:|:--:|
| [<img src="v28p33-home.png" width="188" alt="Now 首页">](v28p33-home.png) | [<img src="v28p33-clips.png" width="188" alt="烤肉与字幕组">](v28p33-clips.png) | [<img src="v28p33-music.png" width="188" alt="Music 精选">](v28p33-music.png) | [<img src="v28p33-karaoke.png" width="188" alt="歌回">](v28p33-karaoke.png) |

| 采集时在播 | 按时间排列的预告 | 有标题的往期节目 |
|:--:|:--:|:--:|
| [<img src="v28p33-live.png" width="243" alt="采集时在播">](v28p33-live.png) | [<img src="v28p33-next.png" width="243" alt="按时间排列的预告">](v28p33-next.png) | [<img src="v28p33-archives.png" width="243" alt="有标题的往期节目">](v28p33-archives.png) |

| 全部 MV | 原创 | 翻唱 | 官方发行 |
|:--:|:--:|:--:|:--:|
| [<img src="v28p33-mv.png" width="188" alt="全部 MV">](v28p33-mv.png) | [<img src="v28p33-original.png" width="188" alt="原创">](v28p33-original.png) | [<img src="v28p33-cover.png" width="188" alt="翻唱">](v28p33-cover.png) | [<img src="v28p33-release.png" width="188" alt="官方发行">](v28p33-release.png) |

### 从 Music 选中歌回，回到上一页的往期节目

在歌回详情选择「选作当前曲目」。返回 Now 后仍停在上次选中的「往期」。点迷你栏看平台入口，收起选项，再清除当前选择。最后检查原来的节目仍在，当前选曲已经清空。未启动外部播放器。

| 节目详情与选曲 | 迷你栏 | 切回 Now |
|:--:|:--:|:--:|
| [<img src="v28p33-song.png" width="243" alt="节目详情与选曲">](v28p33-song.png) | [<img src="v28p33-mini.png" width="243" alt="迷你栏">](v28p33-mini.png) | [<img src="v28p33-now-mini.png" width="243" alt="切回 Now">](v28p33-now-mini.png) |

| 官方播放选项 | 清除选曲后 |
|:--:|:--:|
| [<img src="v28p33-options.png" width="300" alt="官方播放选项">](v28p33-options.png) | [<img src="v28p33-clear.png" width="300" alt="清除选曲后">](v28p33-clear.png) |

### 从节目页进入排行，核对已有历史

原有数据取自这台设备之前保存的公开历史。先点 Now 右上角的「排行」，切到视频播放。最新一期只有一人有数据，选择「查看 12.23 · 76 人」再打开星街すいせい。返回节目页，切到 Music 进入每月听众排行，点同一位艺人。

| Now 初次进入 | 最新一期仅有 1 人 | 回到 76 人有记录的日期 |
|:--:|:--:|:--:|
| [<img src="v28p33-nboard.png" width="243" alt="Now 初次进入">](v28p33-nboard.png) | [<img src="v28p33-nviews.png" width="243" alt="最新一期仅有 1 人">](v28p33-nviews.png) | [<img src="v28p33-nviewsfull.png" width="243" alt="回到 76 人有记录的日期">](v28p33-nviewsfull.png) |

| 视频播放趋势 | Music 排行 | 月听众趋势 |
|:--:|:--:|:--:|
| [<img src="v28p33-ntrend.png" width="243" alt="视频播放趋势">](v28p33-ntrend.png) | [<img src="v28p33-mboard.png" width="243" alt="Music 排行">](v28p33-mboard.png) | [<img src="v28p33-mtrend.png" width="243" alt="月听众趋势">](v28p33-mtrend.png) |

两次安装前后，按 UI Automator 的原始文字和无障碍标签逐项比较了榜单中的整行数值、日期、关注状态、趋势总量和记录数。目录从 76 增到 77 个频道。没有记录的频道不会进入当日排行。

| 已保存的观察 | 日期 | 总量 | 榜单变化 | 趋势记录 | 升级前的原图 |
|---|---|---:|---:|---:|---|
| Now 视频播放 | 2026-12-23 | 1,875,872,680 | 7 天增加 10,197,584 | 28 | [排行](../0.3.0/app28-nviewsfull.png) · [趋势](../0.3.0/app28-ntrend.png) |
| Music 每月听众 | 2026-12-24 | 976,173 | 30 天增加 159,630 | 11 | [排行](../0.3.0/app28-mboard.png) · [趋势](../0.3.0/app28-mtrend.png) |

## Android 15 的 ARM64 转译测试

官方 Google APIs 16 KB 模拟器，API 35，720 × 1560，300 dpi。使用 Android 15 系统的 libndk_translation.so 在 x86_64 上执行 arm64-v8a。应用环境报告 16,384 字节，内核仍报告 4 KB。两个 ABI 的 APK 对齐和 14 个 ELF LOAD 段另做了静态检查。尚未测试实体 ARM64 或真实 16 KB 页内核。

在装有 0.3.0 的设备上覆盖安装 0.3.3。安装前后回读的 APK 各自与交付文件相同。原生加载日志确认 ARM64 Rust 库已载入。首次启动时系统界面已出现超时。应用从 Now 成功切换到 Music。等待期间系统界面多次无响应，曾通过提示重启 System UI。应用进程仍为 2258，UI Automator 取不到根节点，首次翻唱检查未完成。

| 首次启动后打开的直播与烤肉 | 点 Music 打开精选与歌回 |
|:--:|:--:|
| [<img src="v35a33-home.png" width="294" alt="首次启动后打开的直播与烤肉">](v35a33-home.png) | [<img src="v35a33-music.png" width="294" alt="点 Music 打开精选与歌回">](v35a33-music.png) |

### 重新开机后浏览深色节目单

同一台模拟器保留安装和数据重启，再次回读 APK、核对包信息，并从桌面入口冷启动。系统记录确认本次使用 ARM64 库。首次从深色首页切到 Music 时，系统界面的等待提示挡住了应用。选择等待并再点一次 Music 后继续。此时系统状态栏还在恢复，翻唱按钮随之下移，按实际位置重新点了一次。

| 深色首页 | Music 精选 | 翻唱 MV | 歌回列表 |
|:--:|:--:|:--:|:--:|
| [<img src="v35a33-dark.png" width="188" alt="深色首页">](v35a33-dark.png) | [<img src="v35a33-nightmusic.png" width="188" alt="Music 精选">](v35a33-nightmusic.png) | [<img src="v35a33-cover.png" width="188" alt="翻唱 MV">](v35a33-cover.png) | [<img src="v35a33-karaoke.png" width="188" alt="歌回列表">](v35a33-karaoke.png) |

### 把一场歌回带回 Now

点桃鈴ねね的歌回，选择「选作当前曲目」，再点 Now。返回 Now、查看与收起播放选项时都遇到了系统界面的等待提示。选「等待」后继续。歌名与详情一致，可以跳转到 YouTube 或 YouTube Music。这里只核对入口，不在模拟器上播放。收起面板再清除选曲，原来的直播、烤肉和「首页」选中状态仍在。

| 桃鈴ねね歌回详情 | Music 迷你栏 | 切回 Now 后的同场歌回 |
|:--:|:--:|:--:|
| [<img src="v35a33-song.png" width="243" alt="桃鈴ねね歌回详情">](v35a33-song.png) | [<img src="v35a33-mini.png" width="243" alt="Music 迷你栏">](v35a33-mini.png) | [<img src="v35a33-now-mini.png" width="243" alt="切回 Now 后的同场歌回">](v35a33-now-mini.png) |

| 官方播放入口 | 清空迷你栏后回到节目单 |
|:--:|:--:|
| [<img src="v35a33-options.png" width="276" alt="官方播放入口">](v35a33-options.png) | [<img src="v35a33-clear.png" width="276" alt="清空迷你栏后回到节目单">](v35a33-clear.png) |

### 异常记录

下图是首次回到 Now 时系统界面的提示，只用来说明为什么中断。上面的正常画面是在同一次应用启动中继续操作得到的。

| 系统界面无响应，选等待后继续 |
|:--:|
| [<img src="v35a33-now-interrupted.png" width="233" alt="系统界面无响应，选等待后继续">](v35a33-now-interrupted.png) |

### 打开带四位嘉宾的中文烤肉

在 Now 点「烤肉」，进入宵夜烤肉鋪的切片。面板提供译制视频、原直播和烤肉出处。向上滑动可以看到四个独立的艺人入口与关注按钮。逐项检查了系统返回的操作名称和触控区域。此流程也有系统界面提示，选择等待后继续。

| 按时间找烤肉 | 字幕组与原直播入口 | 四位嘉宾各自的关注按钮 |
|:--:|:--:|:--:|
| [<img src="v35a33-nightclips.png" width="243" alt="按时间找烤肉">](v35a33-nightclips.png) | [<img src="v35a33-clip-info.png" width="243" alt="字幕组与原直播入口">](v35a33-clip-info.png) | [<img src="v35a33-clip-guests.png" width="243" alt="四位嘉宾各自的关注按钮">](v35a33-clip-guests.png) |

### 恢复原来的浅色设置

仍在同一条切片的同一滚动位置。切回浅色时遇到系统界面提示，选择等待后继续。对比深色与浅色两份无障碍树，应用中带文字、带说明或可点击的 34 个节点，其文字、说明、坐标、可点击与选中等状态全部相同。四个关注按钮的名称各自带有艺人名。

| 恢复浅色后的嘉宾和关注按钮 |
|:--:|
| [<img src="v35a33-restored-clip.png" width="252" alt="恢复浅色后的嘉宾和关注按钮">](v35a33-restored-clip.png) |
