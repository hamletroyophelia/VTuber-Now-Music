# Hololive 频道目录

`hololive.tsv` 是 Android 的身份索引。2026-12-29 补齐一位艺人的频道后，目录共有 77 个不同的 YouTube 频道、65 个 Chart Log 艺人标识和 73 个 Spotify ID。正在活动、毕业和共享频道的情况会变化。这个数字只代表本次匹配到的频道。

### 从烤肉找到参与者

[百灯キョーコ的官方艺人页](https://hololive.hololivepro.com/en/talents/hyakuto-kyoko/)对应个人账号 `@HyakutoKyoko`。核对 [hololive 日程](https://schedule.hololive.tv/lives/hololive)和 [VSTATS 频道页](https://www.vstats.jp/channels/1:UCSjQDxud2HkAO2DVD3lwxmw/overall)时，两处都列出了她的[同一场直播](https://www.youtube.com/watch?v=vzaTGNEhTAU)。据此将 [Holo Clips 的四人合作切片](https://holo-clips.com/archives/727135)及另一条署名中的百灯キョーコ关联到该频道。搜索也支持「百燈響子」和「百灯响子」。

0.3.2 读取旧节目单和稍后看时，只按原有的署名字段核对频道。保留原片与译制视频的独立链接、采集时间、关注和已有署名，不从标题猜测出场人。无对应频道的署名仍显示原文。未确认的音乐平台标识与历史观测保持空缺。

| 字段 | 核对方式 |
|---|---|
| `channel` | [hololive 艺人页](https://hololive.hololivepro.com/en/talents/)的频道链接。若只指向团体主页，则核对该艺人在 [Chart Log](https://vtuber.lunaety.com/v/) 的独立频道链接。一个频道保留一行，FUWAMOCO 合并。 |
| `name`、`alias`、`official`、`avatar` | 官方名单的显示名、英文或日文别名、官方艺人页路径和公开头像相对路径。应用仅在需要时加载头像。 |
| `chart` | 与该频道关联的 [VTUBER CHART LOG](https://vtuber.lunaety.com/v/) 路径。加载详情时再次验证页面规范地址和频道 ID。 |
| `spotify`、`color` | [Hololive Spotify Stats](https://kunesj.github.io/holo-spotify-stats/) 中相应艺人的 Spotify ID 和六位十六进制配色。确认别名后保存 ID。运行时按 ID 对应历史，名称变化不会把不同艺人的数据拼在一起。 |

没有可靠对应项时保留空字段。文件不包含观测值、图片二进制、音视频或用户数据。更新时应核对艺人和频道的实际关系，并运行 `cargo test --locked --test data roster_links_are_unique_and_valid`。

## 0.3.0 节目单和作品选录

初次离线打开也可以浏览 2026-12-29 留存的公开节目和作品元数据。图片、音频、视频、字幕和网页原文都不随 APK 分发。艺人、字幕组与发行方保留原有权利。除测试外，应用只打开本地校验过的视频 ID、文章编号和发行编号组成的官方链接。

| 文件 | 内容与来源 |
|---|---|
| `home-programs.psv` | 第一行是采集时间 1798553403（北京时间 2026-12-29 22:10:03）。随后每行依次为类型、公开 ID、Unix 秒、艺人频道、署名、标题、译制者、文章编号、原片 ID 和发行封面相对路径。标题中的竖线转为全角。 |
| `home-aliases.psv` | 直播和字幕组标签出现的日文简称或其他可核实别名与频道 ID。未匹配的名字仍显示，不自动绑定相似艺人。 |
| `home-works.psv` | [CHART LOG 艺人目录](https://vtuber.lunaety.com/v/)公开作品选录。依次为频道 ID、视频 ID、分类、公开日期、可用的播放计数和标题。503 条艺人署名合并为 451 个视频。合作作品保留全部已知署名。选录不参与原创曲总播放计算。 |
| `cover-titles.tsv` | 从艺人作品页按视频 ID 核对的 470 个标题。只修复旧缓存中误记为“動画を見る”的按钮文字，不修改日期、播放量和历史观测。 |

- 7 场采集时在播、16 场预告、17 场已匹配标题的往期节目来自 [hololive 日程](https://schedule.hololive.tv/lives/hololive)。只用日程明确标记判断采集时的直播状态。[VSTATS](https://www.vstats.jp/) 的实时、预告及当天列表仅按同一视频 ID 补充标题。直播是否仍在进行、是否可回看均以 YouTube 为准。
- 20 条中文烤肉来自 [Holo Clips](https://holo-clips.com/feed/) 的前两页 RSS。文章的媒体缩略图标识译制视频，只有正文标注了原片且仅找到一个不同的有效视频 ID 时才显示原直播链接。本次有 12 条通过该检查。
- 5 条[官方发行](https://hololive.hololivepro.com/en/music/feed/)与[新 MV](https://vtuber.lunaety.com/new/)和[歌回](https://vtuber.lunaety.com/singing/)各自独立检查更新。后两页按已有艺人标识补充新作品，忽略省略单位的播放量。历史以完整艺人目录和原有时间序列为准。未分类的视频只列入 MV 和全部作品。
- 公开快照不包含用户关注和稍后看。刷新后按实际获取时间分别显示版本，单一来源失败时，其他来源仍可更新。具体测试见[验证记录](../../TESTING.md)。
