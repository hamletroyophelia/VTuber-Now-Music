# Scripting 版的节目入口与版本核对

2026 年 12 月 31 日复核了 [Scripting Registry 第 89 版](https://github.com/ScriptingApp/scripts/blob/e677d0b294cd245c17b3d3e3ade37edd14d33a0f/registry.json)，索引生成于 17:51:40 UTC，官方目录更新时间为 09:59:17 UTC。[官方脚本库](https://github.com/ScriptingApp/scripts/blob/ad7321e2535d83098e98a2f789f281de43c0ec55/Script%20Library/registry.ts)读取这份索引。在 189 个条目中，VTuber Now 和 Music 各有两种安装来源。

与[第 88 版](https://github.com/ScriptingApp/scripts/blob/23423ac3ffd58ecfec9bfc06b1cedd15974a4d34/registry.json)逐字段比较，两个官方条目仅下载统计变化，两个本仓库条目仅仓库最近推送时间变化。四个版本号、安装路径和许可标识都未变。按第 89 版再次验证两份官方安装包的长度、SHA-256 和归档完整性，结果与上次相同。

| 脚本 | 官方目录与安装包 | 本仓库的安装目录 | 清单差异 |
|---|---|---|---|
| VTuber Now | [2.1.0](https://github.com/ScriptingApp/scripts/tree/ad7321e2535d83098e98a2f789f281de43c0ec55/VTuber%20Now) · `official:vtuber-now` | [2.0.0](../../scripts/vtuber-now) · `hamletroyophelia-vtuber-now` | 官方的 `runInApp` 为 true，本仓库为 false |
| VTuber Music | [3.1.0](https://github.com/ScriptingApp/scripts/tree/ad7321e2535d83098e98a2f789f281de43c0ec55/VTuber%20Music) · `official:vtuber-music` | [3.0.0](../../scripts/vtuber-music) · `hamletroyophelia-vtuber-music` | 官方清单另有中英文 `localizedDescriptions` |

[上游更新](https://github.com/ScriptingApp/scripts/pull/19)已合并。Registry 将官方条目标为 `official`、`GPL-3.0-only`，以 Release 分发。本仓库条目指向 [main 在核对时的提交](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/f5478337b146b011c0f226bc01b094c1a56b730e/scripts)，以目录安装，标为 `unverified`、`NOASSERTION`。这两组标签只描述各自收录的内容。本次核对没有改写脚本、安装链接或仓库授权。相关组件见[第三方声明](../../THIRD_PARTY_NOTICES.md)。

## Version summary

Registry 89 lists four VTuber Now and Music entries among 189 scripts. Compared with Registry 88, only download counters and repository push times changed for these four entries. Its two official release packages contain Now 2.1.0 and Music 3.1.0. Their size, SHA-256 and ZIP integrity checks passed. The two directory installs point to this repository’s Now 2.0.0 and Music 3.0.0. The directories have additional desktop, typography and notification work. Both native branches preserve those files and lead with streams, translated clips and music. Playback goes to the official services. The Cloud SwiftUI preview shows the destination address.

## 从节目出发

| 打开位置 | Scripting 的手势与内容 | 两端的原生设计 |
|---|---|---|
| Now 首页 | [首页和关注](https://github.com/ScriptingApp/scripts/blob/ad7321e2535d83098e98a2f789f281de43c0ec55/VTuber%20Now/index.tsx#L371-L411)把直播和预告分组，顶部可横向选择，另有回放、视频、烤肉。[节目卡](https://github.com/ScriptingApp/scripts/blob/ad7321e2535d83098e98a2f789f281de43c0ec55/VTuber%20Now/mobile.tsx#L90-L131)分开标题、频道、关注与直接播放。 | 首页先看到节目标题和艺人。点烤肉可看译制视频、署名、可核实的原片和参与者，点人名追到其他节目。往期单独筛选。 |
| Music 首页 | [新发现](https://github.com/ScriptingApp/scripts/blob/ad7321e2535d83098e98a2f789f281de43c0ec55/VTuber%20Music/index.tsx#L555-L594)先介绍新作，提供歌回、MV 和更多作品。[艺人曲目](https://github.com/ScriptingApp/scripts/blob/ad7321e2535d83098e98a2f789f281de43c0ec55/VTuber%20Music/musicModel.ts#L32)按原创曲、翻唱、歌回或全部浏览。 | 精选页列出 MV、歌回、原创、翻唱与发行。合作作品能找到各位署名艺人。选曲后可换到 Now 再从迷你栏回来。 |
| 搜索与收藏 | Now 有关注和成员页，Music 有艺人、资料库和搜索。 | 跨频道保留关注，单条作品放进稍后看。艺人和选曲都能从作品详情进入。 |
| 排行和趋势 | [Now 历史](../../scripts/vtuber-now/channelHistory.ts)与 [Music 榜单](../../scripts/vtuber-music/musicRank.tsx)分别计算。 | 两个频道均从右上角进入。Now 的频道订阅和视频播放与 Music 的每月听众和原创曲播放分别展示。没有观测的日期留空。 |

原生版本用各自的平台控件。节目选录有采集日期，当前状态以来源页为准。用户点播放时交给官方平台。SwiftUI 云端预览只显示目标地址。两个开发分支都没有移植整套脚本内嵌播放、电台、组件或提醒，也没有把音频装进应用。

## 两份源代码有哪些不同

用 Registry 的 `package.sha256` 和字节数校验现有官方安装包。通过 ZIP 完整性检查后，按文件相对路径和原始字节比较。两份包各抽查 3 个安装文件与上方官方提交中的 Git blob 一致，分别是 `index.tsx`、`script.json`，以及 Now 的 `mobile.tsx` 或 Music 的 `musicModel.ts`。

| 包 | 字节 | 官方 / 本仓库文件数 | 内容相同 | 同名不同 | 仅本仓库 | 仅官方 |
|---|---:|---:|---:|---:|---:|---:|
| vtuber-now.scripting | 2,913,472 | 59 / 64 | 43 | 16 | 5 | 0 |
| vtuber-music.scripting | 2,720,681 | 55 / 58 | 45 | 10 | 3 | 0 |

- 两个本地目录都有 `desktop.tsx`、`typography.ts` 和英文说明。主界面另有桌面侧栏、字体和图片加载处理。直接覆盖会丢掉这些差异。
- Now 本地另有 `notification.tsx`、`intent.tsx`。Registry 列出的官方能力是 widget，本仓库还列出 notification、intent。官方首页也有提醒开关。两版 [频道历史](../../scripts/vtuber-now/channelHistory.ts)、[趋势](../../scripts/vtuber-now/trend.tsx)相同，`ranking.tsx` 只改了姓名样式。
- Music 本地 [musicModel.ts](../../scripts/vtuber-music/musicModel.ts) 另有首页分组 `homeSongs` 和同名演出查找 `relatedPerformances`。同名只用于发现相关作品，不能据此认定翻唱。两版 [排行](../../scripts/vtuber-music/musicRank.tsx)、[个人趋势](../../scripts/vtuber-music/musicTrend.tsx)、[播放](../../scripts/vtuber-music/playback.tsx)文件相同。

### 复核方法

在仓库根目录用 Python 3.10 或更新的版本执行下列命令。传入从 Scripting 官方取得、与这次索引对应的两个安装文件。`latest` 会变动，将来的文件如有不同，先核验当时的索引再比较。脚本只读取归档，不运行其中的代码。

```sh
python3 - vtuber-now.scripting vtuber-music.scripting <<'PY'
import hashlib, pathlib, sys, zipfile
expected = {
    'vtuber-now':   (2913472, '5983f05f39737ecfc44bbfd73cc6f7d4c04f9dda01c0b329b74544c97da75ee4'),
    'vtuber-music': (2720681, '0f7aed46586f59bdd7df31853daec165b53a7f590deb15e3d1a789f0c855e286'),
}
for key, name in zip(expected, sys.argv[1:], strict=True):
    package = pathlib.Path(name)
    if (package.stat().st_size, hashlib.sha256(package.read_bytes()).hexdigest()) != expected[key]:
        raise SystemExit(f'Unexpected package for {key}')
    root = pathlib.Path('scripts') / key
    local = {p.relative_to(root).as_posix(): p.read_bytes() for p in root.rglob('*') if p.is_file()}
    with zipfile.ZipFile(package) as z:
        if z.testzip() is not None:
            raise SystemExit(f'Invalid ZIP for {key}')
        official = {p.filename: z.read(p) for p in z.infolist() if not p.is_dir()}
    both = official.keys() & local.keys()
    changed = sorted(p for p in both if official[p] != local[p])
    print(key, len(official), len(local), len(both) - len(changed), len(changed),
          len(local) - len(both), len(official) - len(both))
    print('Changed', changed)
    print('Local only', sorted(local.keys() - both))
PY
```
