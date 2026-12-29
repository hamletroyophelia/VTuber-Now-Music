//! The first suite uses the shipped, dated public guide. The network contract
//! tests use small, isolated fixtures. Nothing here requests a video.
use serde_json::{json, Value};
use std::{
    fs,
    path::PathBuf,
    sync::atomic::{AtomicUsize, Ordering},
};
use vtuber::{
    cache::Store,
    guide::{self, Area, Browse, Bulletin, Section, CATALOGUE},
    model::*,
    session::{Action, Engine},
    sources::{
        programs::*,
        transport::{permitted, Transport},
        Problem, Result,
    },
};

const AT: i64 = 1_798_553_403;
const SORA: &str = "UCp6993wxpyDPHUpavwDFqgg";
struct Scratch(PathBuf);
impl Scratch {
    fn new() -> Self {
        static ID: AtomicUsize = AtomicUsize::new(0);
        let root = std::env::temp_dir().join(format!(
            "guide-{}-{}",
            std::process::id(),
            ID.fetch_add(1, Ordering::Relaxed)
        ));
        fs::create_dir(&root).unwrap();
        Self(root)
    }
}
impl Drop for Scratch {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

struct Offline;
impl Transport for Offline {
    fn request(&self, path: &str, key: Option<&str>, body: Option<&str>) -> Result<String> {
        assert!(ENDPOINTS.contains(&path));
        assert!(key.is_none() && body.is_none());
        Err(Problem::Offline)
    }
}
fn run(e: &Engine<Offline>, name: &str, value: &str) -> Value {
    let action = serde_json::from_value(json!({"cmd":name,"value":value})).unwrap();
    e.dispatch(action, AT)
}

#[test]
fn public_guide_has_same_entries_and_collaborations_as_swift() {
    let root = Scratch::new();
    let store = Store::open(&root.0, 0, AT);
    let now = Browse::items(&store, Area::Now);
    let music = Browse::items(&store, Area::Music);
    let all = Browse::items(&store, Area::Personal);
    assert_eq!((now.len(), music.len(), all.len()), (60, 456, 516));
    assert!(all.iter().all(|p| p.valid()));
    assert_eq!(CATALOGUE.values().map(Vec::len).sum::<usize>(), 503);
    for (kind, n) in [
        (Section::Live, 7),
        (Section::Planned, 16),
        (Section::Archive, 17),
        (Section::Clip, 20),
        (Section::Mv, 17),
        (Section::Original, 163),
        (Section::Cover, 157),
        (Section::Karaoke, 114),
        (Section::Release, 5),
    ] {
        assert_eq!(all.iter().filter(|v| v.kind == kind).count(), n, "{kind:?}");
    }
    assert_eq!(now[0].key, "CK6R7mxtX7w");
    assert_eq!(now[7].key, "HZTWUWq808U");
    assert_eq!(music[0].key, "noDa7fV9yew");
    let collab = music.iter().find(|v| v.kind.mv()).unwrap();
    assert_eq!(collab.key, "Y1OdONXfcjo");
    assert_eq!(collab.artists.len(), 4);
    assert_eq!(
        Browse::find(&store, Area::Music, "release:891")
            .unwrap()
            .title,
        "Burning hope"
    );
    assert!(store
        .profiles
        .values()
        .all(|v| v.series.is_empty() && v.songs_at == 0));
    assert!(Browse::items(&Store::open(&root.0, 1, AT), Area::Personal).is_empty());
}

#[test]
fn real_home_follows_bookmarks_queue_and_chart_are_independent() {
    let root = Scratch::new();
    let e = Engine::new(&root.0, Offline, AT);
    let ui = e.dispatch(Action::Open, AT);
    assert!(ui["rows"].is_null());
    assert_eq!(ui["guide"]["shelves"][0]["items"][0]["key"], "CK6R7mxtX7w");
    assert_eq!(ui["guide"]["shelves"][1]["section"], "clip");
    assert_eq!(ui["busy"], false);
    let clips = run(&e, "browse", "clip");
    assert_eq!(clips["guide"]["pages"], 2);
    assert_eq!(clips["guide"]["items"][0]["origin"], "WzIIgU45u-M");
    let next = e.dispatch(Action::FeedPage { value: 1 }, AT);
    assert_eq!(next["guide"]["items"].as_array().unwrap().len(), 8);
    let clip = run(&e, "programOpen", "yCXDwSNGUjU");
    assert_eq!(clip["guide"]["opened"]["article"], "727135");
    assert_eq!(clip["guide"]["canQueue"], false);
    assert_eq!(e.dispatch(Action::SaveProgram, AT)["guide"]["saved"], true);
    e.dispatch(Action::CloseProgram, AT);
    let found = run(&e, "query", "宵夜烤肉鋪");
    assert_eq!(found["guide"]["items"][0]["key"], "yCXDwSNGUjU");
    assert_eq!(found["guide"]["page"], 0);
    let music = run(&e, "discover", "music");
    assert_eq!(
        music["guide"]["shelves"][0]["items"][0]["key"],
        "Y1OdONXfcjo"
    );
    assert_eq!(
        run(&e, "browse", "karaoke")["guide"]["items"][0]["key"],
        "noDa7fV9yew"
    );
    run(&e, "programOpen", "noDa7fV9yew");
    let selected = e.dispatch(Action::QueueProgram, AT);
    assert_eq!(selected["selection"]["track"]["kind"], "karaoke");
    assert!(selected["guide"]["opened"].is_null());
    assert_eq!(run(&e, "discover", "now")["guide"]["section"], "clip");
    assert_eq!(run(&e, "discover", "music")["guide"]["section"], "karaoke");
    let person = e.dispatch(Action::Artist { id: SORA.into() }, AT);
    assert_eq!(person["detail"]["panel"], "songs");
    assert_eq!(person["detail"]["kind"], "all");
    assert!(!person["detail"]["songs"].as_array().unwrap().is_empty());
    e.dispatch(Action::Star { id: SORA.into() }, AT);
    let new = Engine::new(&root.0, Offline, AT);
    let mine = run(&new, "discover", "following");
    assert_eq!(mine["guide"]["items"][0]["key"], "CK6R7mxtX7w");
    assert_eq!(
        run(&new, "browse", "saved")["guide"]["items"][0]["key"],
        "yCXDwSNGUjU"
    );
    let ranks = run(&new, "tab", "now");
    assert!(ranks["guide"].is_null());
    assert_eq!(ranks["ranked"], 0);
    assert_eq!(
        new.dispatch(Action::Artist { id: SORA.into() }, AT)["detail"]["panel"],
        "trend"
    );
}

#[test]
fn expired_or_refused_sources_keep_programs_and_age_without_chart_jobs() {
    let root = Scratch::new();
    let now = AT + 1800;
    let e = Engine::new(&root.0, Offline, now);
    let open = e.dispatch(Action::Open, now);
    assert_eq!(open["total"], 2);
    let epoch = open["epoch"].as_u64().unwrap();
    while e.work(epoch, now) {}
    let result = e.dispatch(Action::View, now);
    assert_eq!(result["guide"]["at"], AT);
    assert_eq!(result["guide"]["recent"], false);
    assert_eq!(result["errors"], 2);
    assert_eq!(
        result["guide"]["shelves"][0]["items"][0]["key"],
        "CK6R7mxtX7w"
    );
    let reload = e.dispatch(Action::Refresh, now);
    e.dispatch(Action::Cancel, now);
    assert!(!e.work(reload["epoch"].as_u64().unwrap(), now));
    let before = Engine::new(&root.0, Offline, AT + 299);
    assert_eq!(before.dispatch(Action::Open, AT + 299)["busy"], false);
    assert_eq!(before.dispatch(Action::Open, AT + 300)["total"], 1);
}

#[test]
fn translated_video_is_not_its_source() {
    let xml = r#"<rss><channel><atom:link href="https://holo-clips.com/feed/"/><item>
      <title>Translation &amp; clip</title><link>https://holo-clips.com/archives/123</link>
      <category><![CDATA[字幕组]]></category><category><![CDATA[兎田ぺこら]]></category>
      <pubDate>Tue, 29 Dec 2026 20:00:13 +0900</pubDate>
      <content:encoded><![CDATA[元動画：<iframe src="https://www.youtube.com/embed/zyxwvutsrqp"></iframe>]]></content:encoded>
      <media:content url="https://img.youtube.com/vi/W1234567890/mqdefault.jpg"/>
    </item></channel></rss>"#;
    let item = &rss(xml, CLIPS, AT).unwrap()[0];
    assert_eq!(
        (item.key.as_str(), item.origin.as_str()),
        ("W1234567890", "zyxwvutsrqp")
    );
    assert_eq!(item.stamp, Some(1_798_542_013));
    assert_eq!(item.title, "Translation & clip");
    assert_eq!(item.credit, "字幕组");
    assert_eq!(item.artists.len(), 1);
    assert!(rss(
        &xml.replace("元動画：", "元動画：https://youtu.be/B1234567890 "),
        CLIPS,
        AT
    )
    .unwrap()[0]
        .origin
        .is_empty());
    assert!(rss(
        &xml.replace("https://img.youtube.com", "https://example.test"),
        CLIPS,
        AT
    )
    .is_err());
    assert!(rss(xml, RELEASES, AT).is_err());
    assert!(rss(xml, MORE, AT).is_err());
    assert!(rss(xml, CLIPS, AT - 86400).is_err());
    for endpoint in ENDPOINTS {
        assert!(permitted(endpoint, false));
        assert!(!permitted(endpoint, true));
        assert!(!permitted(&(endpoint.to_string() + "?other=1"), false));
    }
}

#[test]
fn schedule_time_title_and_explicit_live_marker() {
    let doc = r#"<div class="schedule-card"><a href="https://www.youtube.com/watch?v=abcdefghijk" style="border:3px red solid"><span data-start-time="2026-12-29T23:01:13+09:00"></span><div class="col name">ときのそら</div></a></div>"#;
    let mut rows = calendar(doc, AT).unwrap();
    assert_eq!(rows[0].kind, Section::Live);
    assert_eq!(rows[0].artists, [SORA]);
    assert_eq!(rows[0].stamp, Some(1_798_552_873));
    assert!(calendar(&doc.replace("red", "grey"), AT).is_err());
    assert!(calendar("<html>Loading</html>", AT).is_err());
    fill_titles(
        &mut rows,
        r#"<a href="/video/abcdefghijk" title="A &amp; B"></a><a href="/video/01234567890" title="wrong"></a>"#,
    );
    assert_eq!(rows[0].title, "A & B");
}

#[test]
fn release_metadata_allowlist_and_cache_round_trip() {
    let xml = r#"<rss><channel><atom:link href="https://hololive.hololivepro.com/en/music/feed/"/><item>
    <title>Release</title><link>https://hololive.hololivepro.com/en/music/500/</link>
    <category>IRyS</category><pubDate>Tue, 29 Dec 2026 11:00:13 +0000</pubDate>
    <description><![CDATA[<img src="https://hololive.hololivepro.com/wp-content/uploads/2026/x.png"/>]]></description>
    </item></channel></rss>"#;
    let releases = rss(xml, RELEASES, AT).unwrap();
    assert_eq!(releases[0].cover, "uploads/2026/x.png");
    let unsafe_path = xml.replace("2026/x", "../x");
    assert!(rss(&unsafe_path, RELEASES, AT).unwrap()[0].cover.is_empty());
    let root = Scratch::new();
    let mut store = Store::open(&root.0, 0, AT);
    store
        .save_bulletin(Section::Release, releases, AT + 1)
        .unwrap();
    let restored = Store::open(&root.0, 0, AT + 2);
    assert_eq!(restored.bulletin.releases[0].title, "Release");
    assert_eq!(restored.bulletin.clips_at, AT);
    assert_eq!(restored.bulletin.releases_at, AT + 1);
    assert_eq!(
        Store::open(&root.0, 0, AT).bulletin.releases_at,
        Bulletin::bundled().releases_at
    );
}

#[test]
fn upgrade_keeps_cached_credits_and_adds_missing_picks_until_refresh() {
    let root = Scratch::new();
    let mut store = Store::open(&root.0, 0, AT);
    let picks = &CATALOGUE[SORA];
    assert!(picks.len() > 1);
    let mut old = picks[0].clone();
    old.title = "Cached title".to_owned();
    let p = store.profile_mut(SORA).unwrap();
    p.songs = vec![old.clone()];
    p.songs_at = AT - DAY;
    store.save_profile(SORA).unwrap();
    let mut upgraded = Store::open(&root.0, 0, AT);
    {
        let visible: Vec<_> = guide::available(&upgraded, SORA).collect();
        assert_eq!(visible.len(), picks.len());
        assert_eq!(visible[0], &old);
        assert!(visible.contains(&&picks[1]));
        assert_eq!(upgraded.profiles[SORA].songs, vec![old.clone()]);
        assert_eq!(upgraded.profiles[SORA].songs_at, AT - DAY);
    }
    // A future-dated build must not overwrite an existing archive.
    let behind = Store::open(&root.0, 0, AT - 1);
    assert_eq!(guide::available(&behind, SORA).count(), 1);
    upgraded.profile_mut(SORA).unwrap().songs_at = AT + 1;
    assert_eq!(
        guide::available(&upgraded, SORA).collect::<Vec<_>>(),
        [&old]
    );
}

#[test]
fn migration_repairs_titles_by_exact_id_without_losing_history() {
    let root = Scratch::new();
    let mut store = Store::open(&root.0, 0, AT);
    let p = store.profile_mut(SORA).unwrap();
    p.add(Metric::Views, today(AT), Sample(42, None));
    let mut track = Track {
        video: "-4vCJggx2LY".into(),
        title: "動画を見る ›".into(),
        kind: Kind::Cover,
        ..Default::default()
    };
    p.songs.push(track.clone());
    p.songs_at = AT;
    store.save_profile(SORA).unwrap();
    let next = Store::open(&root.0, 0, AT);
    assert_eq!(next.profiles[SORA].songs[0].title, "晩餐歌");
    assert_eq!(next.profiles[SORA].songs_at, AT);
    assert_eq!(next.series(SORA, Metric::Views).unwrap()[&today(AT)].0, 42);
    track.video = "ZZZZZZZZZZZ".into();
    assert!(!guide::repair(&mut track));
}

#[test]
fn fresh_discoveries_are_unseen_tracks_not_profile_observations() {
    use vtuber::sources::chart::discoveries;
    let source = r#"<link rel="canonical" href="https://vtuber.lunaety.com/new/"><main>
      <div data-kind="original"><a href="/mv/abcdefghijk/">2023年10月2日 • Concert &amp; Me</a>
      <a href="/v/tokino-sora/">Sora</a><a href="/v/tokino-sora/">duplicate credit</a>
      <p>2026年12月28日公開</p><span>3.5万</span></div>
      <div data-kind="cover"><a href="/mv/Abcdefghijk/">Other</a>
      <a href="/v/other/">No matching member</a><p>2026年12月29日公開</p></div></main>"#;
    let kind = Section::Mv;
    let today = today(AT);
    let rows = discoveries(source, kind, today).unwrap();
    assert_eq!(rows.len(), 1);
    let new = &rows[0];
    assert_eq!(new.artists, [SORA]);
    assert_eq!(new.kind, Section::Original);
    assert_eq!(new.title, "2023年10月2日 • Concert & Me");
    assert_eq!(
        new.stamp.map(vtuber::model::today),
        Day::from_ymd_opt(2026, 12, 28)
    );
    for altered in [
        source.replace("2026", "2027"),
        source.replace("/new/", "/other/"),
        source.replace("tokino-sora", "unlisted"),
    ] {
        assert!(discoveries(&altered, kind, today).is_err());
    }
    let root = Scratch::new();
    let mut store = Store::open(&root.0, 0, AT);
    let old = guide::available(&store, SORA).count();
    assert!(store
        .save_bulletin(Section::Karaoke, rows.clone(), AT + 5)
        .is_err());
    for now in [AT + 5, AT + 6] {
        store.save_bulletin(kind, rows.clone(), now).unwrap();
    }
    assert!(store.save_bulletin(kind, vec![], AT + 7).is_err());
    let restored = Store::open(&root.0, 0, AT + 8);
    assert_eq!(guide::available(&restored, SORA).count(), old + 1);
    assert_eq!(restored.bulletin.videos_at, AT + 6);
    assert_eq!(restored.bulletin.singing_at, AT);
    assert_eq!(restored.profiles[SORA].songs_at, 0);
    assert!(restored.profiles[SORA].songs.is_empty());
    assert_eq!(new.selection(&restored).unwrap().track.views, None);
    assert_eq!(
        guide::works(&restored)
            .iter()
            .filter(|p| p.key == new.key)
            .count(),
        1
    );
}

#[test]
fn singing_cards_require_matching_canonical_video_and_artist() {
    use vtuber::sources::chart::discoveries;
    let source = r#"<link rel="canonical" href="https://vtuber.lunaety.com/singing/"><main>
        <div class="min-w-0"><iframe src="https://www.youtube.com/embed/kjihgfedcba?playsinline=1" title="Live session"></iframe>
        <a href="/v/tokino-sora/">Sora</a><p>2026年12月27日<!-- -->公開</p></div></main>"#;
    let parse = |s: &str| discoveries(s, Section::Karaoke, today(AT));
    let flow = parse(source).unwrap();
    assert_eq!(flow[0].kind, Section::Karaoke);
    assert_eq!(flow[0].key, "kjihgfedcba");
    assert!(parse(&source.replace("youtube.com", "example.com")).is_err());
    assert!(parse(&source.replace("kjihgfedcba", "kjihgfedcba1")).is_err());
    assert!(parse(&source.replace("/v/tokino-sora/", "/v/unknown/")).is_err());
    assert!(parse(&source.replace("/singing/", "/other/")).is_err());
    let root = Scratch::new();
    let engine = Engine::new(&root.0, Offline, AT + 3600);
    let discover = || serde_json::from_value(json!({"cmd":"discover","value":"music"})).unwrap();
    assert_eq!(engine.dispatch(discover(), AT + 3599)["busy"], false);
    let due = engine.dispatch(discover(), AT + 3600);
    assert_eq!(due["total"], 2);
    while engine.work(due["epoch"].as_u64().unwrap(), AT + 3600) {}
    let stale = engine.dispatch(Action::View, AT + 3600);
    assert_eq!(stale["errors"], 2);
    assert!(stale["guide"]["shelves"]
        .as_array()
        .is_some_and(|v| !v.is_empty()));
}

#[test]
fn live_card_opens_artist_shows_and_keeps_the_return_path() {
    let root = Scratch::new();
    let e = Engine::new(&root.0, Offline, AT);
    e.dispatch(Action::Open, AT);
    run(&e, "programOpen", "CK6R7mxtX7w");
    let view = e.dispatch(Action::Artist { id: SORA.into() }, AT);
    assert_eq!(view["detail"]["panel"], "shows");
    let entries = view["detail"]["shows"].as_array().unwrap();
    assert_eq!(entries[0]["key"], "CK6R7mxtX7w");
    assert!(entries
        .iter()
        .all(|p| p["artists"].as_array().unwrap().iter().any(|id| id == SORA)));
    let show = run(&e, "programOpen", "CK6R7mxtX7w");
    assert_eq!(show["guide"]["opened"]["key"], "CK6R7mxtX7w");
    assert_eq!(e.dispatch(Action::SaveProgram, AT)["guide"]["saved"], true);
    assert_eq!(
        e.dispatch(Action::CloseProgram, AT)["detail"]["panel"],
        "shows"
    );
    assert_eq!(run(&e, "panel", "songs")["detail"]["panel"], "songs");
    assert_eq!(run(&e, "panel", "trend")["detail"]["panel"], "trend");
    assert_eq!(e.dispatch(Action::Back, AT)["guide"]["section"], "home");
}

#[test]
fn programme_indexes_follow_new_metadata_and_resolve_each_tab_independently() {
    let root = Scratch::new();
    let mut store = Store::open(&root.0, 0, AT);
    let event = Browse::items(&store, Area::Now)[0].clone();
    assert_eq!(event.kind, Section::Live);
    assert!(Browse::find(&store, Area::Music, &event.key).is_none());

    // A singing stream can be listed as both a broadcast and a musical work.
    let song = Track {
        kind: Kind::Karaoke,
        video: event.key.clone(),
        title: "Singing programme".to_owned(),
        ..Default::default()
    };
    let artist = store.profile_mut(SORA).unwrap();
    artist.songs = vec![song];
    artist.songs_at = AT + 1;
    let play = Browse::find(&store, Area::Music, &event.key).unwrap();
    assert_eq!(play.kind, Section::Karaoke);
    assert!(play.selection(&store).is_some());
    assert_eq!(
        Browse::find(&store, Area::Now, &event.key),
        Some(event.clone())
    );
    assert_eq!(
        Browse::items(&store, Area::Personal)
            .iter()
            .filter(|s| s.key == event.key)
            .count(),
        1
    );

    let mut changed = event.clone();
    changed.title = "Updated broadcast".to_owned();
    store
        .save_bulletin(Section::Live, vec![changed.clone()], AT + 2)
        .unwrap();
    assert_eq!(Browse::find(&store, Area::Now, &event.key), Some(changed));
    assert_eq!(Browse::find(&store, Area::Music, &event.key), Some(play));
    store.profile_mut(SORA).unwrap().songs.clear();
    assert!(Browse::find(&store, Area::Music, &event.key).is_none());
}

#[test]
fn local_watch_later_and_empty_following_skip_feed_requests() {
    use vtuber::session::Tab;
    let root = Scratch::new();
    let now = AT + 86_400;
    let e = Engine::new(&root.0, Offline, now);
    let enter = || {
        e.dispatch(
            Action::Discover {
                value: Tab::Following,
            },
            now,
        )
    };
    let local = |ui: Value| {
        assert_eq!(ui["total"], 0);
        assert_eq!(ui["busy"], false);
        assert!(ui["message"].is_null());
        assert_eq!(ui["errors"], 0);
        ui
    };
    assert_eq!(local(enter())["guide"]["items"], json!([]));
    local(e.dispatch(Action::Refresh, now));
    local(e.dispatch(
        Action::Browse {
            value: Section::Saved,
        },
        now,
    ));
    e.dispatch(Action::Discover { value: Tab::Now }, now);
    e.dispatch(
        Action::ProgramOpen {
            value: "CK6R7mxtX7w".into(),
        },
        now,
    );
    e.dispatch(Action::SaveProgram, now);
    e.dispatch(Action::Star { id: SORA.into() }, now);
    let saved = local(enter());
    assert_eq!(saved["guide"]["items"][0]["key"], "CK6R7mxtX7w");
    local(e.dispatch(Action::Open, now + 300));
    let mine = e.dispatch(
        Action::Browse {
            value: Section::Home,
        },
        now,
    );
    assert_eq!(mine["total"], 5);
    assert_eq!(mine["guide"]["items"][0]["key"], "CK6R7mxtX7w");
    let epoch = mine["epoch"].as_u64().unwrap();
    local(e.dispatch(
        Action::Browse {
            value: Section::Saved,
        },
        now,
    ));
    assert!(!e.work(epoch, now));
    let live = e.dispatch(
        Action::Browse {
            value: Section::Home,
        },
        now,
    );
    assert!(live["busy"].as_bool().unwrap());
    let unfollowed = local(e.dispatch(Action::Star { id: SORA.into() }, now));
    assert_eq!(unfollowed["guide"]["items"], json!([]));
    let still_saved = local(e.dispatch(
        Action::Browse {
            value: Section::Saved,
        },
        now,
    ));
    assert_eq!(still_saved["guide"]["items"][0]["key"], "CK6R7mxtX7w");
}

const KYOKO: &str = "UCSjQDxud2HkAO2DVD3lwxmw";

#[test]
fn all_four_clip_guests_can_be_followed_without_chart_history() {
    let root = Scratch::new();
    let e = Engine::new(&root.0, Offline, AT);
    e.dispatch(Action::Open, AT);
    let info = run(&e, "programOpen", "yCXDwSNGUjU");
    let people = info["guide"]["artists"].as_array().unwrap();
    assert_eq!(people.len(), 4);
    assert_eq!(people[2]["id"], KYOKO);
    assert_eq!(people[2]["name"], "百灯キョーコ");
    assert_eq!(info["guide"]["opened"]["origin"], "WzIIgU45u-M");
    e.dispatch(Action::Star { id: KYOKO.into() }, AT);
    e.dispatch(Action::CloseProgram, AT);
    let reopened = Engine::new(&root.0, Offline, AT);
    let mine = run(&reopened, "discover", "following");
    let mut keys = mine["guide"]["items"]
        .as_array()
        .unwrap()
        .iter()
        .map(|v| v["key"].as_str().unwrap())
        .collect::<Vec<_>>();
    keys.sort_unstable();
    assert_eq!(keys, ["iuu8t8oJDaQ", "vzaTGNEhTAU", "yCXDwSNGUjU"]);
    run(&reopened, "discover", "now");
    for query in ["百灯キョーコ", "百燈響子", "百灯响子", "Hyakuto Kyoko"] {
        let ui = run(&reopened, "query", query);
        assert_eq!(ui["guide"]["items"].as_array().unwrap().len(), 3, "{query}");
    }
    let data = Store::open(&root.0, 0, AT);
    let artist = data.artist(KYOKO).unwrap();
    assert!(artist.chart.is_empty() && artist.spotify.is_empty());
    assert!(data.profiles[KYOKO].series.is_empty());
}

#[test]
fn older_clip_and_watch_later_recover_verified_credits_only() {
    let root = Scratch::new();
    let mut old = Bulletin::bundled();
    old.clips_at = AT + 10;
    old.schedule_at = AT + 10;
    for p in old.clips.iter_mut().chain(&mut old.schedule) {
        p.artists.retain(|id| id != KYOKO);
    }
    let mut other = old.clips[0].clone();
    other.key = "abcdefghijk".into();
    other.artists = vec![SORA.to_owned()];
    other.byline = "ときのそら".into();
    other.title = "百灯キョーコ".into();
    old.clips.push(other.clone());
    let dir = root.0.join("v1/org-0");
    fs::create_dir_all(&dir).unwrap();
    fs::write(dir.join("bulletin.json"), serde_json::to_vec(&old).unwrap()).unwrap();
    fs::write(
        dir.join("later.json"),
        serde_json::to_vec(&old.clips).unwrap(),
    )
    .unwrap();
    let store = Store::open(&root.0, 0, AT + 20);
    assert_eq!(store.bulletin.clips_at, AT + 10);
    assert_eq!(
        store.bulletin.clips[0].artists.get(2).map(String::as_str),
        Some(KYOKO)
    );
    assert_eq!(
        store.watch_later[0].artists,
        store.bulletin.clips[0].artists
    );
    let live = store
        .bulletin
        .schedule
        .iter()
        .find(|v| v.key == "vzaTGNEhTAU")
        .unwrap();
    assert_eq!(live.artists, [KYOKO]);
    assert_eq!(store.watch_later.last().unwrap().artists, [SORA]);
    assert_eq!(store.watch_later[0].origin, old.clips[0].origin);
    assert_eq!(store.watch_later.len(), old.clips.len());
}
