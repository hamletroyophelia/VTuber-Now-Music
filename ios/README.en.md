# VTuber Now & Music for iPhone and iPad

[简体中文](README.md) · [Screens and test evidence](Documentation/Verification.md) · [Scripting installation](../README.en.md#install)

**Now** opens on live shows, upcoming streams, Chinese-subtitled clips and past broadcasts. **Music** brings together music videos, originals, covers, karaoke streams and releases. Tap a card to see credits, follow a creator or save something to watch later. Each tab has a separate 排行 button for its charts.

| Now | Subtitled clips | Music | Karaoke streams |
|:--:|:--:|:--:|:--:|
| <img src="Documentation/Images/home.png" width="200" alt="A featured stream and the subtitled clips section"> | <img src="Documentation/Images/clips.png" width="200" alt="Translated clips with credits"> | <img src="Documentation/Images/discover.png" width="200" alt="A collaboration and recent karaoke shows"> | <img src="Documentation/Images/singing.png" width="200" alt="Karaoke shows by artist and date"> |

These are browser captures of the SwiftUI app running in Codex Cloud with dated public metadata and the app’s own fallback artwork. The iOS 17+ project is version 0.1.0. Native thumbnail loading, handoff, storage, signing, simulator and hardware checks still require Apple tooling.

## Find something to watch

- **Now** shows when the schedule was observed in Beijing time (UTC+8). Check YouTube for current live status and archive availability. A [clip detail](Documentation/Images/clip-detail.png) links the translated video, article and original stream separately when provenance is clear.
- **Music** groups [collaborations](Documentation/Images/collaboration.png) by video ID. Open a creator to browse shows, recordings and personal trends. Karaoke entries lead to the full show. [Releases](Documentation/Images/releases.png) link to the publisher.
- **[Selected work](Documentation/Images/mini.png)** keeps one music video or karaoke show above the tab bar. Tap 收至迷你栏 in the [show details](Documentation/Images/singing-detail.png) to keep it there. Return to the details from any tab. Clearing the bar leaves saved shows intact. Playback takes place on the official service.
- **关注** holds followed creators, their latest programs and a watch-later list. The heart follows people and the bookmark saves individual programs across both tabs.
- **[Try it on a small screen](Documentation/Verification.md#从直播到歌回)**. Save a stream, a translated clip and a karaoke show. Follow a guest from the clip. Even if you remove the clip from Watch Later, the guest’s shows still appear in Following.
- **搜索** searches titles, aliases, artists and translation groups. Try [`sora`](Documentation/Images/typed-search.png) to find shows with ときのそら. Returning to the list preserves your query. The artist directory also offers category filters for works.
- To **try the preview on a phone**, open the private session link with the account that created it. Full window expands the viewer. The WebAssembly preview runs a subset of SwiftUI and displays destination addresses. Reload app resets the session, including follows, bookmarks and the selected work. If the viewer reports a startup timeout, try Reload app. [Startup and interaction results](Documentation/Verification.md#云端预览复测) include interrupted runs and retries. The link depends on the Cloud workspace and stays out of the repository. No IPA is included.

## From a translated clip to a guest’s next show

Open Now → 烤肉 and choose the first clip. Scroll past the translation and original links to see [all four credited guests](Documentation/Images/clip-guests.png). Follow 百灯キョーコ and open [her program list](Documentation/Images/guest-shows.png). Her upcoming broadcast and both clips also appear in [Following](Documentation/Images/guest-followed.png). Try [百灯响子](Documentation/Images/guest-search.png), 百燈響子 or Hyakuto Kyoko in search. The program guide includes her even though this snapshot has no chart history for her.

In [landscape](Documentation/Images/lead-812.png), the title and artist sit beside the cover. In shorter windows, the [selected song](Documentation/Images/wide-mini.png) shares a row with navigation. Return from a detail page to pick up where you left off.

## Schedule and releases

The snapshot at **2026-12-29 22:10 UTC+8** contains 7 streams marked live at collection, 16 upcoming shows, 17 identified past programs, 20 translated clips and 5 official releases. There are 451 distinct music videos and recordings, including 163 originals, 157 covers, 114 karaoke streams and 17 videos without a verified subcategory. The directory spans 77 Hololive channels, including former members and shared accounts.

Of the 451 videos, 38 have more than one credited artist. The [content check](Tools/check_content.py) verifies the bundled aliases, programs and artist credits against the matching [Android files](https://github.com/hamletroyophelia/VTuber-Now-Music/tree/7afa76da832da5cdb6d491d92bd95eec73f4f067/android/core/data). Run `python3 ios/Tools/check_content.py /path/to/android/core/data` from this repository's root.

| Public source | Native refresh policy |
|---|---|
| [hololive schedule](https://schedule.hololive.tv/lives/hololive) and [VSTATS](https://www.vstats.jp/) | Check every five minutes. Use an explicit live indicator and only join titles on the same video ID |
| [Holo Clips](https://holo-clips.com/feed/) | Check the first two feed pages every 30 minutes. Use the media thumbnail ID for the translation and require a single credited source video for the original |
| [New MVs](https://vtuber.lunaety.com/new/) and [karaoke](https://vtuber.lunaety.com/singing/) | Check hourly. Only add items matched to a verified artist identifier. Include new music in profiles and search |
| [Official releases](https://hololive.hololivepro.com/en/music/feed/) | Check every twelve hours and link to the publisher |

The native app checks due feeds on launch, on return to the foreground and during active browsing. Refresh is also available manually. A failed source retains its earlier rows and timestamp. Cloud preview reads the same initial snapshot offline. The app bundles no music, recordings, subtitles, third-party cover images or credentials. Playback remains with each provider.

## Charts and personal trends

The guide and artist catalogues open independently of the bundled chart history. The first visit to 排行 or 个人趋势 loads the observations. Local corrections for the same date still take precedence. Use 返回内容 to return to the previous category with the selected work intact.
- **Now → 排行 → 增长** opens the ranking. Choose subscriptions or channel views, total or growth. For growth, switch between seven and thirty days. Tap the date to browse the horizontal strip, swipe to step through observations, or press the replay button to start, pause and resume.
- Tap a row to expand a trend. Drag on the bars to inspect a date. Tap the large number to switch between the total and the change from the first visible observation. The latter has a different baseline from the seven- or thirty-day ranking.
- **成员主页** and **艺人主页** open the same profile. Open 个人趋势 to switch between Now and Music, with a separate latest date for each metric. Use the heart to follow the artist. **趋势对比** uses the intersection of two artists' observation dates.
- **Music → 排行 → 音乐榜** tracks monthly listeners and views of original songs. **关注者** tracks Spotify followers. The bottom **关注** tab is your own list. Profiles and search include originals, covers, karaoke streams and an all-works filter.
- **历史快照** shows coverage and sources. On iOS, refresh the current ranking from this panel or update one artist from a profile. You can stop an update early.

<details>
<summary>Show chart definitions, coverage and missing values</summary>


The snapshot assembled on **2026-12-29 UTC** contains **11,164 observations** and **503 artist–video entries**. Song lists are excerpts. The same collaboration may appear on multiple profiles. Search deduplicates by video ID.

| Series | Public source | Observations | Latest date | Channels then |
|---|---|---:|---|---:|
| Subscribers | [DigitalCreators](https://digitalcreators.jp/) | 2,569 | Dec 29 | 56 |
| Channel views | DigitalCreators | 2,569 | Dec 29 | 56 |
| Monthly listeners | [Hololive Spotify Stats](https://kunesj.github.io/holo-spotify-stats/stats.json) | 2,920 | Dec 27 | 73 |
| Spotify followers | Hololive Spotify Stats | 2,920 | Dec 27 | 73 |
| Original song views | [VTUBER CHART LOG](https://vtuber.lunaety.com/v/) | 186 | Dec 29 | 62 |

The [channel directory](../android/core/data/README.md) links YouTube channels to Spotify IDs and verified artist pages. The palette draws on [Scripting's member colors](../scripts/vtuber-now/oshi.ts). Dates are integer UTC days. Real zeros remain visible. Missing values display as a dash. A published monthly report can supply a matched end total and change. The latest original-song **total** may explicitly show yesterday's pending number. Growth always requires evidence for the period. The three original-song dates in this snapshot do not support a thirty-day change.

Movement compares members observed on both dates. Replay uses at most 31 frames roughly 850 ms apart and skips sparse dates under the Scripting rules. If the latest coverage is sparse the app may open on a better-covered date. Use 最新 to jump to the newest eligible day. Manual navigation preserves all eligible dates. Static bars scale to their date and replay uses a shared scale. Original-song totals use exact counters across complete pages, with collaborations included once per video per artist.

</details>

## Preview, device data and privacy

The Cloud preview shows one entry per shelf below the featured program. Tap 查看全部 to browse five at a time. The native home shows up to two translated clips and two karaoke entries on their respective tabs. Cloud preview uses initials, full-screen details, stepwise replay, visible destination addresses and session-only follows, bookmarks and music selections. The iOS target uses lazy scrolling, [official profile images](https://hololive.hololivepro.com/en/talents/) with initials as fallback, native sheets, animated movement, Dynamic Type, adjustable VoiceOver charts and reduced motion. It stores follows, bookmarks and the selected work in UserDefaults and writes history atomically to Application Support.

Manual chart refresh reads public metadata, with twelve-hour channel and catalogue caches and a twenty-four-hour audience cache. The app keeps independent series when a source fails, stops polling a restricted or rate-limited source in that run and never executes site scripts. Provider changes can break refresh. [History backup](Documentation/History.md) is limited to statistics and can fill gaps from selected Scripting JSON keys. The app has no access to Scripting's sandbox or user credentials. Media opens through official destinations. The app contains no music or media extraction code.

## Build and test

Open `ios/VTuber.xcodeproj` in Xcode 15 or later and choose the shared `VTuber` scheme. For hardware deployment, choose your own team and confirm the provisional `dev.roy.vtuber` identifier is available. No signing credentials are included. From the repository root, with an available Apple simulator UDID for the last command, run

```sh
swift test --package-path ios
xcodebuild -project ios/VTuber.xcodeproj -scheme VTuber \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcrun simctl list devices available
xcodebuild -project ios/VTuber.xcodeproj -scheme VTuber \
  -destination 'platform=iOS Simulator,id=<UDID>' test
```

The Swift package tests the core. The Xcode project contains the UI test target. For Cloud preview choose `ios/VTuber` only. See [verification](Documentation/Verification.md) for what actually ran, including the independent Scripting adapters.

This unofficial app has no third-party Swift dependency. Existing [notices](../THIRD_PARTY_NOTICES.md), platform rights, source terms and the rights of creators still apply. This branch makes no new licensing grant. Android, Scripting installation and existing releases are unchanged.
