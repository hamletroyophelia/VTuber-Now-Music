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
