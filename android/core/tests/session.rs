//! Engine integration tests use private temp directories and controlled responses.
//! They never send a key, use media, or depend on the network.
use serde_json::{json, Value};
use std::{
    fs,
    path::{Path, PathBuf},
    sync::{
        atomic::{AtomicUsize, Ordering},
        Arc, Barrier, Mutex,
    },
};
use vtuber::{
    cache::{fresh, Store},
    model::*,
    session::{Action, Engine},
    sources::{dex::Channel, transport::*, Problem, Result},
    sync::Update,
};

const NOW: i64 = 1_736_899_200;
const ID: &str = "UC5CwaMl1eIgY8h02uZw7u8A";
const VIDEO: &str = "abcdefghijk";

struct Scratch(PathBuf);
impl Scratch {
    fn new() -> Self {
        static N: AtomicUsize = AtomicUsize::new(0);
        let path = std::env::temp_dir().join(format!(
            "vtuber-{}-{}",
            std::process::id(),
            N.fetch_add(1, Ordering::Relaxed)
        ));
        fs::create_dir(&path).unwrap();
        Self(path)
    }
    fn files(&self) -> PathBuf {
        self.0.join("v1/org-0")
    }
}
impl Drop for Scratch {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}
// The original integration suite exercises rankings. They are now opt-in.
fn chart_engine<T: Transport>(path: &Path, transport: T, now: i64) -> Engine<T> {
    let engine = Engine::new(path, transport, now);
    engine.dispatch(
        Action::Tab {
            value: vtuber::session::Tab::Now,
        },
        now,
    );
    engine
}
fn dispatch<T: Transport>(engine: &Engine<T>, action: Value) -> Value {
    engine.dispatch(serde_json::from_value(action).unwrap(), NOW)
}
#[derive(Clone)]
struct Reject(Problem);
impl Transport for Reject {
    fn request(&self, _: &str, _: Option<&str>, _: Option<&str>) -> Result<String> {
        Err(self.0.clone())
    }
}
fn setup(path: &Path) {
    let mut store = Store::open(path, 0, NOW);
    let mut p = Profile {
        history_at: NOW,
        songs_at: NOW,
        ..Profile::default()
    };
    for day in [0, 1, 7, 9, 30, 60] {
        let date = today(NOW - day * DAY);
        p.add(Metric::Subs, date, Sample(80 - day, None));
        p.add(Metric::Views, date, Sample(200 + day, None));
    }
    for (start, kind) in [
        (0, Kind::Original),
        (12, Kind::Original),
        (15, Kind::Original),
        (30, Kind::Original),
        (40, Kind::Cover),
        (50, Kind::Karaoke),
        (60, Kind::Unknown),
    ] {
        p.songs.push(Track {
            video: VIDEO.into(),
            start,
            kind,
            title: format!("Track {start}"),
            ..Track::default()
        });
    }
    store.profiles.insert(ID.into(), p);
    store.save_profile(ID).unwrap();
    let audience = [(
        ID.to_owned(),
        [(
            Metric::Listeners,
            [
                (today(NOW), Sample(123, None)),
                (today(NOW - 30 * DAY), Sample(99, None)),
            ]
            .into(),
        )]
        .into(),
    )]
    .into();
    store.update_audience(NOW, audience).unwrap();
}

#[test]
fn cache_expiry_excludes_future_and_uninitialized_times() {
    assert!(!fresh(0, NOW, DAY));
    assert!(!fresh(NOW + 1, NOW, DAY));
    for span in [55, 300, 600, 1800, DAY / 2, DAY, 7 * DAY] {
        assert!(fresh(NOW - span + 1, NOW, span));
        assert!(!fresh(NOW - span, NOW, span));
    }
}

#[test]
fn persisted_history_survives_shorter_upstream_windows_and_bad_refreshes() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let mut store = Store::open(&tmp.0, 0, NOW);
    let next = NOW + DAY;
    let audience = [(
        ID.to_owned(),
        [(Metric::Listeners, [(today(next), Sample(134, None))].into())].into(),
    )]
    .into();
    store.update_audience(next, audience).unwrap();
    assert_eq!(
        Update::History(ID.into(), Default::default()).apply(&mut store, next),
        Err(Problem::Format)
    );
    assert_eq!(
        Update::Songs(ID.into(), Default::default()).apply(&mut store, next),
        Err(Problem::Format)
    );
    let reloaded = Store::open(&tmp.0, 0, next);
    assert_eq!(reloaded.series(ID, Metric::Listeners).unwrap().len(), 3);
    assert_eq!(reloaded.series(ID, Metric::Subs).unwrap().len(), 6);
    assert_eq!(reloaded.profiles[ID].songs.len(), 7);
    assert_eq!(reloaded.profiles[ID].history_at, NOW);
    assert_eq!(reloaded.profiles[ID].songs_at, NOW);
    assert!(!reloaded.warning);
}

#[test]
fn corrupt_file_does_not_disable_other_metrics() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    fs::write(tmp.files().join("audience.json"), "{\"").unwrap();
    let store = Store::open(&tmp.0, 0, NOW);
    assert!(store.warning);
    assert_eq!(store.series(ID, Metric::Views).unwrap().len(), 6);
    assert!(store.audience.items.is_empty());
    assert_eq!(store.save_profile("../escape"), Err(Problem::Format));
}

#[test]
fn incomplete_activity_never_overwrites_complete_activity() {
    let tmp = Scratch::new();
    let mut store = Store::open(&tmp.0, 0, NOW);
    store
        .update_activity(Activity {
            at: NOW,
            complete: true,
            ..Default::default()
        })
        .unwrap();
    assert_eq!(
        store.update_activity(Activity {
            at: NOW + 1,
            complete: false,
            ..Default::default()
        }),
        Err(Problem::Partial)
    );
    assert_eq!(Store::open(&tmp.0, 0, NOW + 1).activity.at, NOW);
}

#[test]
fn stale_live_flags_and_passed_start_times_disappear() {
    let tmp = Scratch::new();
    let mut store = Store::open(&tmp.0, 0, NOW);
    let events = vec![
        Event {
            video: VIDEO.into(),
            start: NOW - 10,
            live: true,
            ..Default::default()
        },
        Event {
            video: "12345678901".into(),
            start: NOW + 60,
            ..Default::default()
        },
    ];
    store.update_live(NOW, events, false).unwrap();
    assert_eq!(store.visible_events(NOW).len(), 2);
    assert_eq!(store.visible_events(NOW + 60).len(), 1);
    assert_eq!(store.visible_events(NOW + 1800).len(), 0);
}

#[test]
fn app_initial_offline_retry_cancel_and_rate_limit() {
    let tmp = Scratch::new();
    let engine = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    let first = engine.dispatch(Action::Open, NOW);
    assert_eq!(first["busy"], true);
    assert_eq!(first["ranked"], 0);
    let epoch = first["epoch"].as_u64().unwrap();
    for _ in 0..3 {
        assert!(engine.work(epoch, NOW));
    }
    assert!(!engine.work(epoch, NOW));
    let offline = engine.dispatch(Action::View, NOW);
    assert_eq!(offline["busy"], false);
    assert_eq!(offline["errors"], 3);
    assert_eq!(offline["partial"], true);
    assert_eq!(offline["message"], Problem::Offline.message());
    let retry = engine.dispatch(Action::Refresh, NOW);
    assert_eq!(retry["busy"], true);
    assert!(!engine.work(epoch, NOW));
    let cancel = engine.dispatch(Action::Cancel, NOW);
    assert_eq!(cancel["busy"], false);
    assert!(cancel["message"].is_null());
    assert!(!engine.work(retry["epoch"].as_u64().unwrap(), NOW));
    let limited = chart_engine(&tmp.0, Reject(Problem::Limited(90)), NOW);
    let epoch = limited.dispatch(Action::Open, NOW)["epoch"]
        .as_u64()
        .unwrap();
    assert!(limited.work(epoch, NOW));
    assert!(!limited.work(epoch, NOW));
    assert_eq!(
        limited.dispatch(Action::View, NOW)["message"],
        Problem::Limited(90).message()
    );
}

#[test]
fn cached_rows_remain_readable_after_refresh_fails() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let e = chart_engine(&tmp.0, Reject(Problem::Http(502)), NOW);
    let music = dispatch(&e, json!({"cmd":"tab","value":"music"}));
    assert_eq!(music["rows"][0]["score"], 123);
    assert_eq!(music["busy"], false);
    let epoch = e.dispatch(Action::Refresh, NOW)["epoch"].as_u64().unwrap();
    assert!(e.work(epoch, NOW));
    let old = e.dispatch(Action::View, NOW);
    assert_eq!(old["message"], Problem::Http(502).message());
    assert_eq!(old["rows"], music["rows"]);
    assert_eq!(old["at"], NOW);
}

#[test]
fn filters_keep_independent_metric_period_and_selection() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let e = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    let views = dispatch(&e, json!({"cmd":"metric","value":"views"}));
    assert_eq!(views["days"], 4);
    let growth = dispatch(&e, json!({"cmd":"sort","value":"7"}));
    assert_eq!(growth["rows"][0]["score"], -7);
    assert_eq!(growth["days"], 1);
    e.dispatch(Action::Range, NOW);
    let music = dispatch(&e, json!({"cmd":"tab","value":"music"}));
    assert_eq!(music["period"], 30);
    assert_eq!(music["growth"], false);
    let growth = dispatch(&e, json!({"cmd":"sort","value":"30"}));
    assert_eq!(growth["rows"][0]["score"], 24);
    assert_eq!(
        dispatch(&e, json!({"cmd":"sort","value":"7"}))["period"],
        30
    );
    let now = dispatch(&e, json!({"cmd":"tab","value":"now"}));
    assert_eq!(now["all"], true);
    assert_eq!(now["metric"], "views");
    assert_eq!(now["period"], 7);
    assert!(now["growth"].as_bool().unwrap());
}

#[test]
fn playback_seek_and_trend_follow_board_anchor() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let e = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    e.dispatch(Action::Open, NOW);
    let playing = e.dispatch(Action::Toggle, NOW);
    assert_eq!(playing["playing"], true);
    assert_eq!(playing["index"], 0);
    assert_eq!(e.dispatch(Action::Tick, NOW)["index"], 1);
    assert_eq!(e.dispatch(Action::Seek { value: 2 }, NOW)["playing"], false);
    let detail = e.dispatch(Action::Artist { id: ID.into() }, NOW);
    let trend = &detail["detail"]["trend"];
    assert_eq!(
        trend["points"].as_array().unwrap().last().unwrap()["date"],
        today(NOW - DAY).to_string()
    );
    assert_eq!(detail["busy"], false);
    let first = e.dispatch(Action::Inspect { value: -0.1 }, NOW);
    assert_eq!(first["detail"]["trend"]["index"], 0);
    let next = e.dispatch(Action::Move { value: 1 }, NOW);
    assert_eq!(next["detail"]["trend"]["index"], 1);
    assert_eq!(
        e.dispatch(Action::Relative, NOW)["detail"]["relative"],
        true
    );
    assert_eq!(e.dispatch(Action::TrendRange, NOW)["detail"]["all"], true);
    let track = dispatch(&e, json!({"cmd":"trendMetric","value":"listeners"}));
    assert_eq!(track["detail"]["trend"]["points"][1]["value"], 123);
    assert_eq!(e.dispatch(Action::Back, NOW)["index"], 2);
}

#[test]
fn categories_three_per_page_and_precise_start_survive_restart() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let e = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    let artist = dispatch(&e, json!({"cmd":"artist","id":ID}));
    assert_eq!(artist["detail"]["artist"]["id"], ID);
    let songs = dispatch(&e, json!({"cmd":"panel","value":"songs"}));
    assert_eq!(songs["detail"]["songs"].as_array().unwrap().len(), 3);
    assert_eq!(songs["detail"]["pages"], 2);
    let last = dispatch(&e, json!({"cmd":"page","value":10}));
    assert_eq!(last["detail"]["songs"][0]["start"], 30);
    for (kind, n) in [("cover", 1), ("karaoke", 1), ("all", 7)] {
        let s = dispatch(&e, json!({"cmd":"kind","value":kind}));
        assert_eq!(s["detail"]["page"], 0);
        assert_eq!(s["detail"]["count"], n);
    }
    for start in [12, 30, 12] {
        let selected = dispatch(&e, json!({"cmd":"pick","video":VIDEO,"start":start}));
        assert_eq!(selected["selection"]["track"]["start"], start);
    }
    let s = dispatch(&e, json!({"cmd":"pick","video":"bogus","start":999}));
    assert_eq!(s["selection"]["track"]["start"], 12);
    let next = e.dispatch(Action::Skip { value: 1 }, NOW);
    assert_eq!(next["selection"]["track"]["start"], 15);
    e.dispatch(Action::Star { id: ID.into() }, NOW);
    let library = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    let state = dispatch(&library, json!({"cmd":"tab","value":"library"}));
    assert_eq!(state["artists"][0]["id"], ID);
    assert_eq!(state["recent"].as_array().unwrap().len(), 3);
    let search = dispatch(&library, json!({"cmd":"query","value":"hoshimachi"}));
    assert_eq!(search["artists"].as_array().unwrap().len(), 1);
    let cleared = library.dispatch(Action::ClearRecent, NOW);
    assert!(cleared["recent"].as_array().unwrap().is_empty());
}

#[test]
fn organizations_are_isolated_and_never_persist_credentials() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let engine = chart_engine(&tmp.0, Reject(Problem::Refused), NOW);
    let org = engine.dispatch(Action::Org { value: 1 }, NOW);
    assert_eq!(org["roster"], 0);
    assert_eq!(org["message"], Problem::NoKey.message());
    let key = String::from("only-a-unit-test");
    let connected = engine.dispatch(Action::Key { value: key.clone() }, NOW);
    assert_eq!(connected["connected"], true);
    assert!(!connected.to_string().contains(&key));
    assert!(engine.work(connected["epoch"].as_u64().unwrap(), NOW));
    assert_eq!(
        engine.dispatch(Action::View, NOW)["message"],
        Problem::Refused.message()
    );
    assert_eq!(fs::read_to_string(tmp.0.join("organization")).unwrap(), "1");
    assert!(!tmp.0.join("v1/org-1").exists());
    let restored = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    let s = restored.dispatch(Action::Open, NOW);
    assert_eq!(s["connected"], false);
    assert_eq!(s["org"], 1);
    assert_eq!(
        restored.dispatch(Action::Org { value: 0 }, NOW)["ranked"],
        1
    );
}

#[test]
fn verified_chart_index_survives_roster_updates_in_other_organizations() {
    let tmp = Scratch::new();
    let mut s = Store::open(&tmp.0, 1, NOW);
    let member = Channel {
        artist: Artist {
            id: ID.into(),
            name: "Artist / テスト".into(),
            ..Default::default()
        },
        subs: Some(4),
        views: None,
    };
    s.update_roster(NOW, vec![member], false).unwrap();
    s.update_index(NOW, [("test-artist".into(), "テスト".into())].into())
        .unwrap();
    assert_eq!(s.artist(ID).unwrap().chart, "test-artist");
    assert_eq!(
        Store::open(&tmp.0, 1, NOW).artist(ID).unwrap().chart,
        "test-artist"
    );
    assert_eq!(
        s.update_roster(NOW + 1, vec![], true),
        Err(Problem::Partial)
    );
}

#[test]
fn late_network_completion_cannot_replace_a_new_view() {
    struct Slow(Arc<Barrier>);
    impl Transport for Slow {
        fn request(&self, _: &str, _: Option<&str>, _: Option<&str>) -> Result<String> {
            self.0.wait();
            self.0.wait();
            Err(Problem::Offline)
        }
    }
    let tmp = Scratch::new();
    let barrier = Arc::new(Barrier::new(2));
    let e = chart_engine(&tmp.0, Slow(barrier.clone()), NOW);
    let epoch = e.dispatch(Action::Open, NOW)["epoch"].as_u64().unwrap();
    std::thread::scope(|scope| {
        let request = scope.spawn(|| e.work(epoch, NOW));
        barrier.wait();
        let new = dispatch(&e, json!({"cmd":"tab","value":"music"}));
        assert_ne!(new["epoch"], epoch);
        assert!(new["busy"].as_bool().unwrap());
        barrier.wait();
        assert!(!request.join().unwrap());
        assert!(e.dispatch(Action::View, NOW)["message"].is_null());
    });
}

#[test]
fn musicdex_short_overlapping_pages_deduplicate_without_losing_offsets() {
    struct Pages(Mutex<Vec<usize>>);
    impl Transport for Pages {
        fn request(&self, url: &str, key: Option<&str>, body: Option<&str>) -> Result<String> {
            assert!(url.ends_with("/musicdex/elasticsearch/search") && key.is_some());
            let q: Value = serde_json::from_str(body.unwrap().lines().nth(1).unwrap()).unwrap();
            let offset = q["from"].as_u64().unwrap() as usize;
            self.0.lock().unwrap().push(offset);
            let rows = match offset {
                0 => vec![0, 10],
                2 => vec![10, 20],
                4 => vec![30],
                _ => panic!("unexpected offset"),
            };
            let hits = rows
                .into_iter()
                .map(|start| {
                    json!({"_source":{"video_id":VIDEO,"channel_id":ID,
                "name":"Test","original_artist":"星街すいせい","is_mv":true,"start":start}})
                })
                .collect::<Vec<_>>();
            Ok(json!({"responses":[{"hits":{"total":5,"hits":hits}}]}).to_string())
        }
    }
    let tmp = Scratch::new();
    let mut store = Store::open(&tmp.0, 0, NOW);
    store.profile_mut(ID).unwrap().songs_at = NOW;
    store.save_profile(ID).unwrap();
    let e = chart_engine(&tmp.0, Pages(Mutex::default()), NOW);
    e.dispatch(
        Action::Key {
            value: "test".into(),
        },
        NOW,
    );
    e.dispatch(Action::Artist { id: ID.into() }, NOW);
    let state = dispatch(&e, json!({"cmd":"panel","value":"songs"}));
    let epoch = state["epoch"].as_u64().unwrap();
    assert!(e.work(epoch, NOW));
    assert!(e.work(epoch, NOW));
    let state = e.dispatch(Action::View, NOW);
    assert_eq!(state["detail"]["count"], 3);
    assert_eq!(state["detail"]["more"], true);
    let epoch = e.dispatch(Action::More, NOW)["epoch"].as_u64().unwrap();
    assert!(e.work(epoch, NOW));
    let state = e.dispatch(Action::Page { value: 1 }, NOW);
    assert_eq!(state["detail"]["songs"][0]["start"], 30);
    assert_eq!(state["detail"]["more"], false);
    assert_eq!(state["detail"]["count"], 4);
}

#[test]
fn relative_mode_never_replaces_a_single_observation_with_zero() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let mut store = Store::open(&tmp.0, 0, NOW);
    store
        .profile_mut(ID)
        .unwrap()
        .add(Metric::Originals, today(NOW), Sample(9001, None));
    store.save_profile(ID).unwrap();
    let e = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    dispatch(&e, json!({"cmd":"artist","id":ID}));
    let first = dispatch(&e, json!({"cmd":"relative"}));
    assert_eq!(first["detail"]["relative"], true);
    let single = dispatch(&e, json!({"cmd":"trendMetric","value":"originals"}));
    let detail = &single["detail"];
    assert_eq!(detail["relative"], false);
    assert_eq!(detail["trend"]["points"][0]["value"], 9001);
    assert_eq!(detail["trend"]["min"], 9001);
    let back = dispatch(&e, json!({"cmd":"trendMetric","value":"subs"}));
    assert_eq!(back["detail"]["relative"], true);
}

const OTHER: &str = "UCp6993wxpyDPHUpavwDFqgg";

fn pair_setup(path: &Path) -> Engine<Reject> {
    setup(path);
    let mut store = Store::open(path, 0, NOW);
    let other = store.profile_mut(OTHER).unwrap();
    other.history_at = NOW;
    other.songs_at = NOW;
    for n in [0, 1, 7, 30] {
        other.add(
            Metric::Subs,
            today(NOW - n * DAY),
            Sample(140 - 2 * n, None),
        );
        other.add(Metric::Views, today(NOW - n * DAY), Sample(190 + n, None));
    }
    store.save_profile(OTHER).unwrap();
    store
        .update_audience(
            NOW,
            [(
                OTHER.into(),
                [(
                    Metric::Listeners,
                    [
                        (today(NOW), Sample(105, None)),
                        (today(NOW - 30 * DAY), Sample(80, None)),
                    ]
                    .into(),
                )]
                .into(),
            )]
            .into(),
        )
        .unwrap();
    chart_engine(path, Reject(Problem::Offline), NOW)
}

#[test]
fn audience_redirect_preserves_cached_date_and_paired_values() {
    struct Relocated;
    impl Transport for Relocated {
        fn request(&self, url: &str, key: Option<&str>, body: Option<&str>) -> Result<String> {
            assert_eq!(url, AUDIENCE);
            assert_eq!((key, body), (None, None));
            Err(Problem::Http(302))
        }
    }
    let tmp = Scratch::new();
    drop(pair_setup(&tmp.0));
    let e = chart_engine(&tmp.0, Relocated, NOW);
    dispatch(&e, json!({"cmd":"tab","value":"music"}));
    e.dispatch(Action::Artist { id: ID.into() }, NOW);
    let before = dispatch(&e, json!({"cmd":"compare","value":OTHER}));
    let epoch = e.dispatch(Action::Refresh, NOW)["epoch"].as_u64().unwrap();
    assert!(e.work(epoch, NOW));
    let after = e.dispatch(Action::View, NOW);
    assert_eq!(after["message"], Problem::Http(302).message());
    assert_eq!(after["detail"]["trend"], before["detail"]["trend"]);
    let last = &after["detail"]["trend"]["points"][1];
    assert_eq!(last["date"], today(NOW).to_string());
    assert_eq!(last["peer"]["difference"], 18);
}

#[test]
fn following_is_a_view_on_the_whole_rank_and_is_independent_per_tab() {
    let tmp = Scratch::new();
    let e = pair_setup(&tmp.0);
    let initial = e.dispatch(Action::View, NOW);
    assert_eq!(initial["rows"][1]["artist"]["id"], ID);
    let empty = e.dispatch(Action::Following, NOW);
    assert_eq!(empty["ranked"], 2);
    assert_eq!(empty["followed"], 0);
    assert_eq!(empty["rows"], json!([]));
    let only = e.dispatch(Action::Star { id: ID.into() }, NOW);
    assert_eq!(only["rows"][0], initial["rows"][1]);
    assert_eq!(only["followedRanked"], 1);
    assert_eq!(only["days"], initial["days"]);
    let none = e.dispatch(
        Action::Query {
            value: "Sora".into(),
        },
        NOW,
    );
    assert_eq!(none["rows"], json!([]));
    assert_eq!(none["followedRanked"], 1);
    assert_eq!(
        e.dispatch(
            Action::Query {
                value: "sui".into()
            },
            NOW
        )["rows"][0]["rank"],
        2
    );
    e.dispatch(Action::Step { value: -1 }, NOW);
    let music = dispatch(&e, json!({"cmd":"tab","value":"music"}));
    assert_eq!(music["following"], false);
    assert_eq!(music["rows"].as_array().unwrap().len(), 2);
    let back = dispatch(&e, json!({"cmd":"tab","value":"now"}));
    assert_eq!(back["following"], true);
    assert_eq!(back["day"], today(NOW - DAY).to_string());
    assert_eq!(back["rows"][0]["rank"], 2);
    let other = e.dispatch(Action::Org { value: 1 }, NOW);
    assert_eq!(other["following"], false);
    assert_eq!(other["followed"], 0);
    let again = e.dispatch(Action::Org { value: 0 }, NOW);
    assert_eq!(again["followed"], 1);
}

#[test]
fn comparison_picker_search_uses_cached_matches_and_keeps_board_query_private() {
    let tmp = Scratch::new();
    let e = pair_setup(&tmp.0);
    e.dispatch(Action::Star { id: OTHER.into() }, NOW);
    e.dispatch(
        Action::Query {
            value: "Suisei".into(),
        },
        NOW,
    );
    let before = e.dispatch(Action::Artist { id: ID.into() }, NOW);
    let open = dispatch(&e, json!({"cmd":"compareSearch","value":""}));
    let rows = open["detail"]["picker"]["candidates"].as_array().unwrap();
    assert_eq!(rows[0]["artist"]["id"], OTHER);
    assert_eq!(rows[0]["days"], 4);
    assert!(rows.iter().all(|r| r["artist"]["id"] != ID));
    let found = dispatch(
        &e,
        json!({"cmd":"compareSearch","value":"Ｔｏｋｉｎｏ　ＳＯＲＡ"}),
    );
    assert_eq!(found["detail"]["picker"]["candidates"], json!([rows[0]]));
    assert_eq!(found["query"], "Suisei");
    assert_eq!(found["epoch"], before["epoch"]);
    let closed = dispatch(&e, json!({"cmd":"compareSearch"}));
    assert!(closed["detail"]["picker"].is_null());
    for invalid in [ID, "unknown"] {
        let bad = dispatch(&e, json!({"cmd":"compare","value":invalid}));
        assert!(bad["detail"]["peer"].is_null());
        assert_eq!(bad["epoch"], before["epoch"]);
    }
    let pair = dispatch(&e, json!({"cmd":"compare","value":OTHER}));
    assert_eq!(pair["detail"]["peer"]["id"], OTHER);
    assert_eq!(
        pair["detail"]["trend"]["points"][3]["peer"]["difference"],
        -60
    );
    assert_eq!(pair["busy"], false);
    let rel = e.dispatch(Action::Relative, NOW);
    assert_eq!(
        rel["detail"]["trend"]["points"][3]["peer"]["difference"],
        -30
    );
    let one = dispatch(&e, json!({"cmd":"compare"}));
    assert!(one["detail"]["peer"].is_null());
    assert_eq!(
        one["detail"]["trend"]["points"].as_array().unwrap().len(),
        5
    );
    let back = e.dispatch(Action::Back, NOW);
    assert_eq!(back["query"], "Suisei");
    assert_eq!(back["rows"][0]["rank"], 2);
}

#[test]
fn shared_cursor_and_cross_tab_drilldown_reach_the_exact_baseline_day() {
    let tmp = Scratch::new();
    let e = pair_setup(&tmp.0);
    e.dispatch(Action::Following, NOW);
    e.dispatch(
        Action::Query {
            value: "suisei".into(),
        },
        NOW,
    );
    e.dispatch(Action::Artist { id: ID.into() }, NOW);
    dispatch(&e, json!({"cmd":"compare","value":OTHER}));
    let music = dispatch(&e, json!({"cmd":"trendMetric","value":"listeners"}));
    assert_eq!(music["detail"]["peer"]["id"], OTHER);
    assert_eq!(
        music["detail"]["trend"]["points"][1]["peer"]["difference"],
        18
    );
    e.dispatch(Action::Move { value: -1 }, NOW);
    let board = e.dispatch(Action::BoardAt, NOW);
    assert_eq!(board["tab"], "music");
    assert_eq!(board["day"], today(NOW - 30 * DAY).to_string());
    assert_eq!(board["all"], true);
    assert_eq!(board["growth"], false);
    assert_eq!(board["rows"].as_array().unwrap().len(), 2);
    assert_eq!(board["rows"][0]["total"], 99);
    assert_eq!(board["spotlight"], ID);
    assert_eq!(board["query"], "");
    e.dispatch(Action::Artist { id: OTHER.into() }, NOW);
    let browse = e.dispatch(Action::Back, NOW);
    assert_eq!(browse["day"], board["day"]);
    assert!(browse["spotlight"].is_null());
    let latest = e.dispatch(Action::Latest, NOW);
    assert_eq!(latest["day"], today(NOW).to_string());
    assert!(latest["spotlight"].is_null());
    let old = dispatch(&e, json!({"cmd":"tab","value":"now"}));
    assert_eq!(old["following"], true);
}

#[test]
fn comparison_respects_replay_anchor_and_cannot_fill_in_a_missing_artist() {
    let tmp = Scratch::new();
    let e = pair_setup(&tmp.0);
    e.dispatch(Action::Step { value: -1 }, NOW);
    e.dispatch(Action::Artist { id: ID.into() }, NOW);
    let pair = dispatch(&e, json!({"cmd":"compare","value":OTHER}));
    let points = pair["detail"]["trend"]["points"].as_array().unwrap();
    assert_eq!(points.last().unwrap()["date"], today(NOW - DAY).to_string());
    let missing = dispatch(
        &e,
        json!({"cmd":"compare","value":"UC-hM6YJuNYVAmUWxeIr9FeA"}),
    );
    assert_eq!(missing["detail"]["trend"]["points"], json!([]));
    assert_eq!(missing["total"], 1);
    assert!(e.work(missing["epoch"].as_u64().unwrap(), NOW));
    let offline = e.dispatch(Action::BoardAt, NOW);
    assert!(offline["message"].is_string());
    assert!(offline["detail"]["peer"].is_object());
    assert_eq!(offline["detail"]["trend"]["points"], json!([]));
    let solo = dispatch(&e, json!({"cmd":"compare"}));
    assert!(!solo["detail"]["trend"]["points"]
        .as_array()
        .unwrap()
        .is_empty());
}

#[test]
fn two_channel_refreshes_run_once_each_and_do_not_leak_into_song_requests() {
    let tmp = Scratch::new();
    let e = pair_setup(&tmp.0);
    e.dispatch(Action::Artist { id: ID.into() }, NOW);
    dispatch(&e, json!({"cmd":"compare","value":OTHER}));
    let refresh = e.dispatch(Action::Refresh, NOW);
    assert_eq!(refresh["total"], 2);
    let songs = dispatch(&e, json!({"cmd":"panel","value":"songs"}));
    assert_eq!(songs["detail"]["count"], 4);
    assert!(!e.work(refresh["epoch"].as_u64().unwrap(), NOW));
    assert_eq!(e.dispatch(Action::Refresh, NOW)["total"], 1);
    dispatch(&e, json!({"cmd":"panel","value":"trend"}));
    dispatch(&e, json!({"cmd":"trendMetric","value":"listeners"}));
    assert_eq!(e.dispatch(Action::Refresh, NOW)["total"], 1);
    let org = e.dispatch(Action::Org { value: 2 }, NOW);
    assert!(org["detail"].is_null());
    assert_eq!(org["rows"], json!([]));
}

#[test]
fn sparse_day_shortcut_keeps_follows_and_search_and_has_a_round_trip() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let mut store = Store::open(&tmp.0, 0, NOW);
    let yesterday = today(NOW - DAY);
    store
        .profile_mut(OTHER)
        .unwrap()
        .add(Metric::Subs, yesterday, Sample(180, None));
    store.save_profile(OTHER).unwrap();
    let engine = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    let initial = engine.dispatch(Action::View, NOW);
    assert_eq!(
        initial["coverage"],
        json!({"day":yesterday,"count":2,"latest":1})
    );
    engine.dispatch(Action::Star { id: OTHER.into() }, NOW);
    engine.dispatch(Action::Following, NOW);
    let empty = dispatch(&engine, json!({"cmd":"query","value":"sora"}));
    assert_eq!(empty["rows"], json!([]));
    let missing = engine.dispatch(
        Action::SeekDay {
            value: today(NOW - 2 * DAY),
        },
        NOW,
    );
    assert_eq!(missing["day"], today(NOW).to_string());
    let back = dispatch(
        &engine,
        json!({"cmd":"seekDay","value":initial["coverage"]["day"]}),
    );
    assert_eq!(back["rows"][0]["artist"]["id"], OTHER);
    assert_eq!(back["query"], "sora");
    assert_eq!(back["following"], true);
    assert_eq!(back["coverage"]["day"], back["day"]);
    let latest = engine.dispatch(Action::Latest, NOW);
    assert_eq!(latest["day"], initial["day"]);
    assert_eq!(latest["following"], true);
    assert_eq!(latest["rows"], json!([]));
}

#[test]
fn calendar_browses_only_observed_months_and_seeks_by_date() {
    let tmp = Scratch::new();
    setup(&tmp.0);
    let engine = chart_engine(&tmp.0, Reject(Problem::Offline), NOW);
    engine.dispatch(Action::Range, NOW);
    let replay = engine.dispatch(Action::Toggle, NOW);
    assert_eq!(replay["playing"], true);
    let at = today(NOW);
    let page = dispatch(&engine, json!({"cmd":"calendar","value":at}));
    let january = &page["calendar"];
    assert_eq!(page["playing"], false);
    assert_eq!(page["day"], replay["day"]);
    assert_eq!(january["month"], "2025-01");
    assert_eq!(january["days"].as_array().unwrap().len(), 4);
    assert_eq!(
        january["days"][0],
        json!({"date":at,"observed":1,"pending":0})
    );
    assert!(january["next"].is_null());
    let dec = dispatch(
        &engine,
        json!({"cmd":"calendar","value":january["previous"]}),
    );
    assert_eq!(dec["calendar"]["month"], "2024-12");
    assert_eq!(dec["calendar"]["next"], today(NOW - 9 * DAY).to_string());
    let cancel = dispatch(&engine, json!({"cmd":"calendar"}));
    assert!(cancel["calendar"].is_null());
    assert_eq!(cancel["day"], replay["day"]);
    dispatch(&engine, json!({"cmd":"calendar","value":at}));
    let date = today(NOW - DAY);
    let seek = dispatch(&engine, json!({"cmd":"seekDay","value":date}));
    assert!(seek["calendar"].is_null());
    assert_eq!(seek["day"], date.to_string());
    dispatch(&engine, json!({"cmd":"calendar","value":date}));
    let music = dispatch(&engine, json!({"cmd":"tab","value":"music"}));
    assert!(music["calendar"].is_null());
}
