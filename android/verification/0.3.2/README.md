# VTuber Now & Music · Android 0.3.2-preview

[安装与使用](../../README.md#安装与操作) · [构建和设备验证](../../TESTING.md#preview-032) · [原始输出节选与 SHA-256](CheckOutput.txt) · [上版升级记录](../0.3.1/README.md)

以下均为在 Android SDK 模拟器中实际操作这份试用 APK 得到的 PNG 原图。点击缩略图查看。测试从系统入口启动，逐台将安装后的 `base.apk` 取回，与试用包按字节比较。界面含公开节目、日期和署名。能否观看及当前是否在播请查看官方平台。

模拟器无法稳定连接内容源。主页使用采集于 2026-12-29 14:10 UTC 的公开节目单，时间按设备时区显示，部分图片为应用绘制的备用封面。下文区分全新安装、以前的真实公开缓存和离线的收藏。

## 横屏阅读与旧收藏

Android 8.0，API 26，x86_64，1200 × 900 像素，240 dpi。用同一台设备从 0.3.0 升到 0.3.1，再升到 0.3.2。首次安装的日期、原先的收藏和后续关注都保留了。

| Now 首屏歌回和中文烤肉 | Music 合作 MV 和整场歌回 |
|:--:|:--:|
| [<img src="tab32-home.png" width="368" alt="Now 首屏歌回和中文烤肉">](tab32-home.png) | [<img src="tab32-music.png" width="368" alt="Music 合作 MV 和整场歌回">](tab32-music.png) |

| 之前收藏的烤肉 | 查看原直播和烤肉出处 |
|:--:|:--:|
| [<img src="tab32-saved.png" width="368" alt="之前收藏的烤肉">](tab32-saved.png) | [<img src="tab32-info.png" width="368" alt="查看原直播和烤肉出处">](tab32-info.png) |

### 四人合作的烤肉

展开「稍后看」里的烤肉，查看宵夜烤肉鋪提供的译制视频、原直播和文章三个入口。滑到署名区域，宙科そぴあ的爱心仍然点亮。点第三位嘉宾百灯キョーコ旁的心形，从「关注动态」看到她的直播预告。点击嘉宾名字进入「节目」，可以同时看见直播预告和烤肉。

| 四位参与者与已有关注 | 新增关注百灯キョーコ |
|:--:|:--:|
| [<img src="tab32-all-four.png" width="368" alt="四位参与者与已有关注">](tab32-all-four.png) | [<img src="tab32-stars.png" width="368" alt="新增关注百灯キョーコ">](tab32-stars.png) |

| 关注动态里出现她的预告 | 嘉宾主页先打开节目 |
|:--:|:--:|
| [<img src="tab32-following-two.png" width="368" alt="关注动态里出现她的预告">](tab32-following-two.png) | [<img src="tab32-guest.png" width="368" alt="嘉宾主页先打开节目">](tab32-guest.png) |

## 刚安装时的横屏

另用一台 Android 8.0 x86_64 模拟器，1152 × 540 像素、240 dpi。安装前确认包名不存在，安装后从系统启动器进入。两张首屏都能看到完整的节目标题。Now 在顶部与节目下方显示了相同的快照时间，后续将单独检查这个问题。

| Now 和烤肉入口 | 合作翻唱和歌回入口 |
|:--:|:--:|
| [<img src="fresh32-home.png" width="368" alt="Now 和烤肉入口">](fresh32-home.png) | [<img src="fresh32-music.png" width="368" alt="合作翻唱和歌回入口">](fresh32-music.png) |

| 打开歌回分类 | 未关注任何成员 |
|:--:|:--:|
| [<img src="fresh32-karaoke.png" width="368" alt="打开歌回分类">](fresh32-karaoke.png) | [<img src="fresh32-following.png" width="368" alt="未关注任何成员">](fresh32-following.png) |

| 空的稍后看 | 点「去 Now 找节目」回到首页 |
|:--:|:--:|
| [<img src="fresh32-saved.png" width="368" alt="空的稍后看">](fresh32-saved.png) | [<img src="fresh32-return-now.png" width="368" alt="点「去 Now 找节目」回到首页">](fresh32-return-now.png) |
