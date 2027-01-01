# Public guide captures

Checksums cover the unmodified HTTP response bodies. The timestamps identify the start of collection. These sites change frequently, so a new download is expected to differ. Only parsed public metadata ships with the app.

| Source | Response file | 2026-12-29 14:10 UTC | 2027-01-01 01:14 UTC |
|---|---|---|---|
| [schedule](https://schedule.hololive.tv/lives/hololive) | `site1.html` | `3c62976eb7bfd0cff4fb46c3ecd7fed3ba9f2edd2f0ea2561311aabe1e4792b2` | `fe45ee2b813d3664adcd89ec27c6481803ec77138634faef6b0fed29775c7dc7` |
| [current](https://www.vstats.jp/realtime) | `vstats-realtime.html` | `af9eccea649543d67599c10249a3e572cb4bd7bde409368013678fe0930bf5b1` | `ae5628c6ae0ae27b36d95ede568fe73e09b39c0082f0a7b2181d51f1be5f5903` |
| [next](https://www.vstats.jp/upcoming) | `vstats-upcoming.html` | `a29d0d6ca7cf61ac25c34f67159c2057d634a40321bca4c6f537b7eb3f30920f` | `9312e18259b056346fe82fc4193664ed2c9978a2aa353cb4178ac7639745db66` |
| [recent](https://www.vstats.jp/leaderboard/today) | `vstats.html` | `0328cf69837f26cad30652c40606e2ade518bca8f5c7370349dac60a2d9ba31d` | `50b23093687b1c3d27f242b365674ea73be89a3fdb3324f684fd711348902e37` |
| [clips](https://holo-clips.com/feed/) | `stream2` | `1ecceebcf23d4332fdc0b401e8457a4fcfee5f76a9aa8a48275569ec6648fd29` | `ce255c9f7560223a44fec708b2b399e86062ed27b80debba20798e3b6da47e94` |
| [moreClips](https://holo-clips.com/feed/?paged=2) | `stream8` | `7e56c2a2b1ca1b140114e16c3f0c5d3d1ed47ec6200d483c6b8f053de7b85a22` | `7dcdaec9150f9ede89fd5a64e90a208a516b6089879634a01af3289f6129056a` |
| [releases](https://hololive.hololivepro.com/en/music/feed/) | `stream4` | `2ea3eccafb6c56643dab392c950cfed573c8e63006a49dfe1fa442d563f5887b` | `2ea3eccafb6c56643dab392c950cfed573c8e63006a49dfe1fa442d563f5887b` |
| [videos](https://vtuber.lunaety.com/new/) | `chart-new.html` | `b903f4802fb96827e7ef37889d4b739b20cf30bb3427e4df494afa85491cfa28` | `359acccdb7512045948a470d340c40a10bcb44042683a7a74cbf5c8b5b22d729` |
| [singing](https://vtuber.lunaety.com/singing/) | `chart-singing.html` | `6697bd2431d5c8abb75bb58803efcb80c1e24b65f983c004e4888dce4d4626a6` | `d58d1e3947213263934d9f27b493cea1090e9077d5d47de9ff202aba7f6cf53c` |

[Replay harness](../Tools/prepare_guide.py) · [Results](Verification.md)

## Second Jan 1 observation

At 04:51:43 UTC (12:51 in Beijing), eight public responses were collected again. The last one arrived at 04:52:11 UTC. The separate official release feed still had time remaining in its 12-hour cache window. There was no request to that feed. This is a later test observation. The interactive preview still shows the 09:14 guide.

| Source | Response file | Bytes | SHA-256 |
|---|---|---:|---|
| schedule | `site1.html` | 464056 | `dc569ebf33893878d75917be7210d3273b5d7c1a2c9c025a68eb395948b15dce` |
| current | `vstats-realtime.html` | 817374 | `5daf9ffe23efd62eafbf6e3c175498d07f2b14dec2ae60cf7b00c4ea96b70383` |
| next | `vstats-upcoming.html` | 972171 | `1a8ef0583e166b243dd13366b34068c8c35383abbc6a4300c3b88274384fb248` |
| recent | `vstats.html` | 439006 | `63411b09efe03b3478e90fdc15ba85ec4ce2a48d2c4de822dd6cd9ab7ecdb2cd` |
| clips | `stream2` | 35354 | `f4e4675e594ef5c6ff1a5427ae4e22717a0d4ad17c84dfaa7db5b1c19398ba55` |
| moreClips | `stream8` | 30937 | `7ddb55a6b0d4fc7ea10aa1da621662573c762dd04a1e5765cc8b66e8706ccd13` |
| videos | `chart-new.html` | 138233 | `359acccdb7512045948a470d340c40a10bcb44042683a7a74cbf5c8b5b22d729` |
| singing | `chart-singing.html` | 118721 | `d58d1e3947213263934d9f27b493cea1090e9077d5d47de9ff202aba7f6cf53c` |

[Expected schedule](../Tools/RefreshSchedule.tsv) records 68 unique video IDs, observed states and Unix start times, in that order. A separate Python HTML parser read each schedule anchor and its time zone. The provider’s explicit red border identifies a live stream. An unmarked future entry is scheduled. An unmarked past entry needs a matching title from either capture and a gap of at least 20 minutes. Previously confirmed archives are retained. A stream passing its scheduled time never counts as proof of a live broadcast.

Seven morning streams moved to the archive, seven scheduled shows gained live flags, and three scheduled shows moved to the archive. For 鷹嶺ルイ, `HDUqeXNsOhk` changed from live to past, while `wJucq5sGT7E` changed from scheduled to live. The latter has a revised start time of 10:18:45 in Beijing. [The replay](../Tools/RefreshCheckApp.swift) applies an injected schedule outage before supplying the eight captured responses. It checks the saved shows, the open detail, followed channel, selected work and an encoded cache before and after the retry. It runs without device networking or playback.
