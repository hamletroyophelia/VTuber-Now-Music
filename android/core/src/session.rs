//! Unidirectional session state. Compose sends intents and receives a snapshot.
//! Scrolling, system theme, sheets and ACTION_VIEW remain platform concerns.
use crate::{
    cache::{fresh, Store},
    guide::{self, Area, Browse, Section},
    model::*,
    rank::{self, Filter, Timeline, Trend},
    sources::{
        transport::{valid_key, Transport},
        Problem, Result,
    },
    sync::{Update, Work},
};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::{
    collections::{BTreeMap, VecDeque},
    path::{Path, PathBuf},
    sync::Mutex,
};

#[derive(Deserialize, Serialize, Copy, Clone, Default, PartialEq, Eq)]
#[serde(rename_all = "lowercase")]
pub enum Tab {
    #[default]
    Now,
    Music,
    Live,
    Following,
    Library,
}
#[derive(Deserialize, Serialize, Copy, Clone, Default, PartialEq, Eq)]
#[serde(rename_all = "lowercase")]
pub enum Panel {
    #[default]
    Trend,
    Songs,
    Shows,
    Releases,
}

#[derive(Deserialize)]
#[serde(tag = "cmd", rename_all = "camelCase")]
pub enum Action {
    View,
    Open,
    Refresh,
    Cancel,
    Tab { value: Tab },
    Discover { value: Tab },
    Browse { value: Section },
    FeedPage { value: i32 },
    ProgramOpen { value: String },
    CloseProgram,
    SaveProgram,
    QueueProgram,
    Metric { value: Metric },
    Growth,
    Sort { value: String },
    Period { value: u32 },
    Range,
    Following,
    BoardAt,
    Step { value: i32 },
    Seek { value: usize },
    SeekDay { value: Day },
    Calendar { value: Option<Day> },
    Toggle,
    Tick,
    Pause,
    Latest,
    Artist { id: String },
    Back,
    Panel { value: Panel },
    TrendMetric { value: Metric },
    TrendRange,
    CompareSearch { value: Option<String> },
    Compare { value: Option<String> },
    Relative,
    Inspect { value: f32 },
    Move { value: i32 },
    Kind { value: Kind },
    Page { value: i32 },
    More,
    Star { id: String },
    Query { value: String },
    ClearRecent,
    Pick { video: String, start: u32 },
    Skip { value: i32 },
    Dismiss,
    Key { value: String },
    Org { value: usize },
}

#[derive(Default)]
struct Detail {
    id: String,
    panel: Panel,
    metric: Metric,
    anchor: Option<Day>,
    cursor: Option<Day>,
    all: bool,
    relative: bool,
    kind: Kind,
    page: usize,
    peer: Option<String>,
    picker: Option<String>,
}
impl Detail {
    fn includes(&self, id: &str) -> bool {
        self.id == id || (self.panel == Panel::Trend && self.peer.as_deref() == Some(id))
    }

    fn eligible(&self, artist: &Artist) -> bool {
        self.id != artist.id
            && match self.metric {
                Metric::Listeners | Metric::Followers => !artist.spotify.is_empty(),
                Metric::Originals => !artist.chart.is_empty() || artist.official.is_empty(),
                Metric::Subs | Metric::Views => true,
                _ => false,
            }
    }

    fn end(&self, primary: &Series, now: i64) -> Day {
        let today = today(now);
        self.anchor
            .or_else(|| primary.keys().next_back().copied())
            .unwrap_or(today)
            .min(today)
    }

    fn trend(&self, s: &Store, now: i64) -> Trend {
        let Some(data) = s.series(&self.id, self.metric) else {
            return Trend::default();
        };
        let end = self.end(data, now);
        if let Some(id) = &self.peer {
            // No history is different from disabling the comparison.
            let Some(peer) = s.series(id, self.metric) else {
                return Trend::default();
            };
            return rank::aligned_trend(
                data,
                Some(peer),
                end,
                self.all,
                self.relative,
                self.cursor,
            );
        }
        rank::trend(data, end, self.all, self.relative, self.cursor)
    }

    fn candidates(&self, s: &Store, now: i64, query: &str) -> Value {
        let query = norm(query);
        let data = s.series(&self.id, self.metric);
        let mut rows: Vec<_> = s
            .artists
            .iter()
            .filter(|a| self.eligible(a) && a.matches(&query))
            .map(|a| {
                let peer = s.series(&a.id, self.metric);
                let days = data.zip(peer).map_or(0, |(primary, other)| {
                    rank::common_days(primary, other, self.end(primary, now), self.all)
                });
                (a, days, peer.is_some_and(|v| !v.is_empty()))
            })
            .collect();
        // Preserve roster order for equally useful matches. Search is local only.
        rows.sort_by_key(|(a, days, _)| {
            (
                !s.favorites.artists.contains(&a.id),
                std::cmp::Reverse(*days),
            )
        });
        Value::Array(
            rows.into_iter()
                .map(|(a, days, recorded)| json!({"artist":a, "days":days, "recorded":recorded}))
                .collect(),
        )
    }
}

#[derive(Default)]
struct Extra {
    id: String,
    mode: Kind,
    offset: usize,
    more: bool,
    tracks: Vec<Track>,
    at: i64,
    empty_pages: usize,
}
fn dex_mode(k: Kind) -> Kind {
    if k == Kind::Cover {
        Kind::Original
    } else {
        k
    }
}

pub struct Session {
    pub store: Store,
    path: PathBuf,
    key: String,
    tab: Tab,
    content: bool,
    browse: Browse,
    now_filter: Filter,
    music_filter: Filter,
    query: String,
    spotlight: Option<String>,
    calendar: Option<Day>,
    detail: Option<Detail>,
    selection: Option<Selection>,
    extra: Extra,
    timeline: Timeline,
    dirty: bool,
    queue: VecDeque<Work>,
    inflight: bool,
    epoch: u64,
    done: usize,
    errors: usize,
    issue: Option<Problem>,
    stopped: bool,
    offline: usize,
}
impl Session {
    pub fn new(path: &Path, now: i64) -> Self {
        let org = std::fs::read_to_string(path.join("organization"))
            .ok()
            .and_then(|s| s.parse().ok())
            .filter(|i: &usize| *i < GROUPS.len())
            .unwrap_or(0);
        Self {
            store: Store::open(path, org, now),
            path: path.to_owned(),
            key: String::new(),
            tab: Tab::Now,
            content: true,
            browse: Browse::default(),
            now_filter: Filter::new(Metric::Subs),
            music_filter: Filter::new(if org == 0 {
                Metric::Listeners
            } else {
                Metric::Originals
            }),
            query: String::new(),
            spotlight: None,
            calendar: None,
            detail: None,
            selection: None,
            extra: Extra::default(),
            timeline: Timeline::default(),
            dirty: true,
            queue: VecDeque::new(),
            inflight: false,
            epoch: 0,
            done: 0,
            errors: 0,
            issue: None,
            stopped: false,
            offline: 0,
        }
    }
    fn area(&self) -> Area {
        match self.tab {
            Tab::Music => Area::Music,
            Tab::Following => Area::Personal,
            _ => Area::Now,
        }
    }
    fn filter(&self) -> &Filter {
        if self.tab == Tab::Music {
            &self.music_filter
        } else {
            &self.now_filter
        }
    }
    fn filter_mut(&mut self) -> &mut Filter {
        if self.tab == Tab::Music {
            &mut self.music_filter
        } else {
            &mut self.now_filter
        }
    }
    fn rebuild(&mut self) {
        if !self.dirty {
            return;
        }
        let filter = self.filter();
        let m = filter.metric;
        self.timeline = if m.activity() {
            let mut series = BTreeMap::new();
            let history = &self.store.activity;
            for (id, (count, time, _)) in rank::aggregate(history, filter.period) {
                if self.store.artist(&id).is_none() {
                    continue;
                }
                let n = if m == Metric::Streams {
                    Some(count)
                } else {
                    time
                };
                if let Some(n) = n {
                    series.insert(id, Series::from([(today(history.at), Sample(n, None))]));
                }
            }
            Timeline::from_series(series.iter().map(|(k, v)| (k.as_str(), v)), filter)
        } else {
            Timeline::from_series(
                self.store
                    .artists
                    .iter()
                    .filter_map(|a| Some((a.id.as_str(), self.store.series(&a.id, m)?))),
                filter,
            )
        };
        self.dirty = false
    }
    fn stop(&mut self) {
        self.music_filter.playing = false;
        self.now_filter.playing = false
    }
    fn aggregate_at(&self) -> i64 {
        if self.content && self.detail.is_none() {
            let feed = &self.store.bulletin;
            return match self.tab {
                Tab::Now if self.store.org != 0 => self.store.schedule.at,
                Tab::Now if self.browse.now.section == Section::Clip => feed.clips_at,
                Tab::Now => feed.schedule_at,
                Tab::Music if self.browse.music.section == Section::Release => feed.releases_at,
                Tab::Music if self.browse.music.section == Section::Karaoke => feed.singing_at,
                Tab::Music => feed.videos_at,
                _ => 0,
            };
        }
        if self.tab == Tab::Live {
            return self.store.schedule.at;
        }
        let metric = self
            .detail
            .as_ref()
            .map(|d| d.metric)
            .unwrap_or(self.filter().metric);
        if let Some(d) = &self.detail {
            if let Some(p) = self.store.profiles.get(&d.id) {
                match d.panel {
                    Panel::Shows if self.store.org == 0 => return self.store.bulletin.schedule_at,
                    Panel::Shows => return self.store.schedule.at,
                    Panel::Songs => return p.songs_at.max(self.extra.at),
                    Panel::Releases => return p.releases_at,
                    Panel::Trend if metric == Metric::Originals => return p.songs_at,
                    Panel::Trend if !metric.music() => {
                        return p.history_at.max(self.store.roster.at)
                    }
                    _ => {}
                }
            }
        }
        if metric.audience() {
            return self.store.audience.at;
        }
        if metric.activity() {
            return self.store.activity.at;
        }
        if metric == Metric::Originals {
            return self
                .store
                .profiles
                .values()
                .map(|p| p.songs_at)
                .max()
                .unwrap_or(0);
        }
        self.store
            .profiles
            .values()
            .map(|p| p.history_at)
            .max()
            .unwrap_or(0)
            .max(self.store.roster.at)
    }
    /// Personal lists without a live feed have no network prerequisite.
    /// Bookmarks carry the original program when it leaves the current guide.
    fn local_list(&self) -> bool {
        self.tab == Tab::Following
            && self.detail.is_none()
            && (self.browse.personal.section == Section::Saved
                || self.store.favorites.artists.is_empty())
    }

    fn begin(&mut self, now: i64, force: bool) {
        self.stop();
        self.epoch += 1;
        self.queue.clear();
        self.inflight = false;
        self.done = 0;
        self.errors = 0;
        self.issue = None;
        self.stopped = false;
        self.offline = 0;
        if self.local_list() {
            return;
        }
        let need = |at, ttl| force || !fresh(at, now, ttl);
        let org = self.store.org;
        let connected = !self.key.is_empty();
        let m = self.filter().metric;
        if let Some(d) = &self.detail {
            let Some(a) = self.store.artist(&d.id).cloned() else {
                return;
            };
            let p = &self.store.profiles[&d.id];
            let mut work = vec![];
            match d.panel {
                Panel::Trend if d.metric.audience() && org == 0 => {
                    if need(self.store.audience.at, DAY) {
                        work.push(Work::Audience)
                    }
                }
                Panel::Trend if !d.metric.music() => {
                    for id in std::iter::once(&d.id).chain(d.peer.iter()) {
                        if need(self.store.profiles[id].history_at, DAY / 2) {
                            work.push(Work::History(id.clone()))
                        }
                    }
                }
                Panel::Trend | Panel::Songs => {
                    let peer = d
                        .peer
                        .as_deref()
                        .filter(|_| d.panel == Panel::Trend)
                        .and_then(|id| self.store.artist(id));
                    for artist in std::iter::once(&a).chain(peer) {
                        if artist.official.is_empty() && need(self.store.index.at, 7 * DAY) {
                            if !work.contains(&Work::ChartIndex) {
                                work.push(Work::ChartIndex)
                            }
                        } else if !artist.chart.is_empty()
                            && need(self.store.profiles[&artist.id].songs_at, DAY / 2)
                        {
                            work.push(Work::Songs(artist.clone()))
                        }
                    }
                    if d.panel == Panel::Songs && connected {
                        if self.extra.id != d.id
                            || self.extra.mode != dex_mode(d.kind)
                            || need(self.extra.at, 600)
                        {
                            self.extra = Extra {
                                id: d.id.clone(),
                                mode: dex_mode(d.kind),
                                more: true,
                                ..Extra::default()
                            };
                            work.push(Work::Performances(a.clone(), d.kind, 0));
                        }
                    } else if d.panel == Panel::Songs && a.chart.is_empty() && work.is_empty() {
                        self.issue = Some(Problem::NoKey)
                    }
                }
                Panel::Shows => {
                    if org == 0 {
                        if need(self.store.bulletin.schedule_at, guide::CAST_TTL) {
                            work.push(Work::Feed(Section::Live));
                        }
                        if need(self.store.bulletin.clips_at, guide::CLIP_TTL) {
                            work.push(Work::Feed(Section::Clip));
                        }
                    } else if connected && need(self.store.schedule.at, 55) {
                        work.push(Work::Live);
                    } else if !connected && self.store.schedule.items.is_empty() {
                        self.issue = Some(Problem::NoKey);
                    }
                }
                Panel::Releases => {
                    if !a.official.is_empty() && need(p.releases_at, DAY) {
                        work.push(Work::Releases(a.clone()))
                    }
                }
            }
            self.queue.extend(work);
            return;
        }
        if self.content {
            let feed = &self.store.bulletin;
            if org == 0 {
                if self.tab != Tab::Music {
                    if need(feed.schedule_at, guide::CAST_TTL) {
                        self.queue.push_back(Work::Feed(Section::Live));
                    }
                    if need(feed.clips_at, guide::CLIP_TTL) {
                        self.queue.push_back(Work::Feed(Section::Clip));
                    }
                }
                if self.tab != Tab::Now && need(feed.videos_at, guide::MUSIC_TTL) {
                    self.queue.push_back(Work::Feed(Section::Mv));
                }
                if self.tab != Tab::Now && need(feed.singing_at, guide::MUSIC_TTL) {
                    self.queue.push_back(Work::Feed(Section::Karaoke));
                }
                if self.tab != Tab::Now && need(feed.releases_at, guide::RELEASE_TTL) {
                    self.queue.push_back(Work::Feed(Section::Release));
                }
            } else if connected {
                if need(self.store.roster.at, DAY) {
                    self.queue.push_back(Work::Directory);
                }
                if self.tab != Tab::Music && need(self.store.schedule.at, 55) {
                    self.queue.push_back(Work::Live);
                }
            } else if self.store.artists.is_empty() {
                self.issue = Some(Problem::NoKey);
            }
            // A home visit never starts a full-roster history crawl.
            return;
        }
        if self.tab == Tab::Live {
            if org != 0 && !connected {
                self.issue = Some(Problem::NoKey)
            } else if need(self.store.schedule.at, 55) {
                self.queue.push_back(Work::Live)
            }
            return;
        }
        if connected
            && need(
                self.store.roster.at,
                if self.store.roster.partial { 300 } else { DAY },
            )
        {
            self.queue.push_back(Work::Directory);
        }
        if org != 0 && !connected && self.store.artists.is_empty() {
            self.issue = Some(Problem::NoKey)
        }
        if self.tab == Tab::Library {
            return;
        }
        if m.audience() && org == 0 {
            if need(self.store.audience.at, DAY) {
                self.queue.push_back(Work::Audience)
            }
        } else if m.activity() {
            if !connected {
                self.issue = Some(Problem::NoKey)
            } else if need(
                self.store.activity.at,
                if self.store.activity.complete {
                    1800
                } else {
                    300
                },
            ) {
                self.queue.push_back(Work::Activity)
            }
        } else {
            if m == Metric::Originals
                && (org != 0 || self.store.artists.iter().any(|a| a.official.is_empty()))
                && need(self.store.index.at, 7 * DAY)
                && (connected || !self.store.artists.is_empty())
            {
                self.queue.push_back(Work::ChartIndex);
            }
            let mut jobs: Vec<_> = self
                .store
                .artists
                .iter()
                .filter_map(|a| {
                    let p = self.store.profiles.get(&a.id)?;
                    let work = if m == Metric::Originals {
                        if a.chart.is_empty() || !need(p.songs_at, DAY / 2) {
                            return None;
                        }
                        Work::Songs(a.clone())
                    } else {
                        if !need(p.history_at, DAY / 2) {
                            return None;
                        }
                        Work::History(a.id.clone())
                    };
                    let last = self
                        .store
                        .series(&a.id, m)
                        .and_then(|s| s.last_key_value())
                        .map(|(_, v)| v.0)
                        .unwrap_or(0);
                    Some((!self.store.favorites.artists.contains(&a.id), -last, work))
                })
                .collect();
            jobs.sort_by_key(|t| (t.0, t.1));
            self.queue.extend(jobs.into_iter().map(|t| t.2))
        }
    }
    fn busy(&self) -> bool {
        self.inflight || !self.queue.is_empty()
    }
    fn tracks(&self) -> Vec<&Track> {
        let Some(d) = &self.detail else { return vec![] };
        let mut keys = std::collections::HashSet::new();
        let from_dex = self
            .extra
            .tracks
            .iter()
            .filter(|_| self.extra.id == d.id && self.extra.mode == dex_mode(d.kind));
        let public = guide::available(&self.store, &d.id);
        let mut tracks: Vec<_> = from_dex
            .chain(public)
            .filter(|t| d.kind == Kind::All || t.kind == d.kind)
            .filter(|t| keys.insert(t.key()))
            .collect();
        tracks.sort_by(|a, b| b.date.cmp(&a.date));
        tracks
    }
    fn more(&mut self) {
        if self.busy() || self.key.is_empty() || !self.extra.more {
            return;
        }
        let Some(d) = &self.detail else { return };
        if d.panel != Panel::Songs || self.extra.id != d.id || self.extra.mode != dex_mode(d.kind) {
            return;
        }
        let Some(a) = self.store.artist(&d.id) else {
            return;
        };
        self.issue = None;
        self.epoch += 1;
        self.queue
            .push_back(Work::Performances(a.clone(), d.kind, self.extra.offset))
    }
    fn merge_page(&mut self, tracks: Vec<Track>, next: usize, more: bool, now: i64) -> Result<()> {
        let old = self.extra.tracks.len();
        let mut seen: std::collections::HashSet<_> = self
            .extra
            .tracks
            .iter()
            .map(|t| (t.video.clone(), t.start))
            .collect();
        self.extra.tracks.extend(
            tracks
                .into_iter()
                .filter(|t| seen.insert((t.video.clone(), t.start))),
        );
        self.extra.at = now;
        self.extra.empty_pages = if self.extra.tracks.len() == old {
            self.extra.empty_pages + 1
        } else {
            0
        };
        if more && (next <= self.extra.offset || self.extra.empty_pages >= 2 || next > 9960) {
            self.extra.more = false;
            return Err(Problem::Partial);
        }
        self.extra.offset = next;
        self.extra.more = more;
        if let Some(d) = &self.detail {
            if more && self.tracks().len() < 3 * (d.page + 1) && self.done < 5 {
                if let Some(a) = self.store.artist(&d.id) {
                    self.queue
                        .push_back(Work::Performances(a.clone(), d.kind, next))
                }
            }
        }
        Ok(())
    }
    fn finish(&mut self, work: Work, update: Result<Update>, now: i64) {
        self.inflight = false;
        self.done += 1;
        let result = match update {
            Ok(Update::Performances(items, next, more)) => self.merge_page(items, next, more, now),
            Ok(value) => value.apply(&mut self.store, now),
            Err(e) => Err(e),
        };
        if result == Err(Problem::Offline) {
            self.offline += 1;
        } else {
            self.offline = 0;
        }
        if let Err(err) = result {
            self.errors += 1;
            let stop = matches!(
                err,
                Problem::Limited(_) | Problem::Refused | Problem::NoKey | Problem::Storage
            ) || self.offline >= 3;
            if stop && (!matches!(work, Work::Feed(_)) || matches!(err, Problem::Storage)) {
                self.stopped = !self.queue.is_empty();
                self.queue.clear()
            }
            self.issue = Some(err)
        } else if (self.detail.is_some() || !self.content)
            && (work == Work::ChartIndex || work == Work::Directory)
            && !self.queue.contains(&Work::ChartIndex)
            && (self.detail.is_some()
                || (self.tab == Tab::Music && self.filter().metric == Metric::Originals))
        {
            for a in &self.store.artists {
                if self.detail.as_ref().is_some_and(|d| !d.includes(&a.id)) || a.chart.is_empty() {
                    continue;
                }
                if !fresh(self.store.profiles[&a.id].songs_at, now, DAY / 2)
                    && !self
                        .queue
                        .iter()
                        .any(|w| matches!(w, Work::Songs(old) if old.id == a.id))
                {
                    self.queue.push_back(Work::Songs(a.clone()));
                }
            }
        } else if !self.content
            && work == Work::Directory
            && self.detail.is_none()
            && self.tab == Tab::Now
            && !self.filter().metric.activity()
        {
            for a in &self.store.artists {
                if !fresh(self.store.profiles[&a.id].history_at, now, DAY / 2)
                    && !self.queue.contains(&Work::History(a.id.clone()))
                {
                    self.queue.push_back(Work::History(a.id.clone()));
                }
            }
        }
        self.dirty = true
    }
    fn pick(&mut self, video: &str, start: u32) {
        let chosen = if let Some(d) = &self.detail {
            self.tracks()
                .into_iter()
                .find(|t| t.key() == (video, start))
                .and_then(|t| {
                    self.store.artist(&d.id).map(|a| Selection {
                        artist: d.id.clone(),
                        label: a.name.clone(),
                        track: t.clone(),
                    })
                })
        } else {
            self.store
                .favorites
                .recent
                .iter()
                .find(|item| item.track.key() == (video, start))
                .cloned()
        };
        if let Some(s) = chosen {
            self.select(s);
        }
    }

    fn select(&mut self, s: Selection) {
        self.selection = Some(s.clone());
        let recent = &mut self.store.favorites.recent;
        recent.retain(|v| v.track.key() != s.track.key());
        recent.insert(0, s);
        recent.truncate(100);
        self.store.warning |= self.store.save_favorites().is_err();
    }

    /// Navigate to the total for exactly the observation selected in the plot.
    /// The detail includes D−30, so the target can lie outside a 30-day board.
    fn board_at(&mut self, now: i64) {
        let Some(d) = &self.detail else { return };
        if d.panel != Panel::Trend {
            return;
        }
        let graph = d.trend(&self.store, now);
        let Some(point) = graph.points.get(graph.index) else {
            return;
        };
        let id = d.id.clone();
        let metric = d.metric;
        let all = d.all
            || self
                .store
                .artists
                .iter()
                .filter_map(|a| {
                    self.store
                        .series(&a.id, metric)?
                        .keys()
                        .next_back()
                        .copied()
                })
                .any(|last| (last - point.date).num_days() >= 30);
        self.content = false;
        self.browse.opened = None;
        self.tab = if metric.music() { Tab::Music } else { Tab::Now };
        let mut filter = Filter::new(metric);
        filter.all = all;
        filter.cursor = Some(point.date);
        *self.filter_mut() = filter;
        self.spotlight = Some(id);
        self.query.clear();
        self.detail = None;
        self.dirty = true;
        self.begin(now, false);
    }

    fn action(&mut self, cmd: Action, now: i64) {
        use Action::*;
        if matches!(
            cmd,
            Tab { .. }
                | Discover { .. }
                | Metric { .. }
                | Step { .. }
                | Seek { .. }
                | SeekDay { .. }
                | Latest
                | Toggle
                | Sort { .. }
                | Period { .. }
                | Growth
                | Range
                | Following
                | Query { .. }
                | Org { .. }
        ) {
            self.spotlight = None;
            self.calendar = None;
        }
        match cmd {
            View => {}
            Open => self.begin(now, false),
            Cancel => {
                self.epoch += 1;
                self.inflight = false;
                self.queue.clear();
                self.stopped = true;
                self.stop();
            }
            Refresh => {
                if !self.busy() {
                    self.begin(now, true)
                }
            }
            Tab { value } | Discover { value } => {
                self.content = value == crate::session::Tab::Following
                    || (matches!(cmd, Discover { .. })
                        && matches!(value, crate::session::Tab::Now | crate::session::Tab::Music));
                self.browse.opened = None;
                self.tab = value;
                self.detail = None;
                self.query.clear();
                self.dirty = true;
                self.begin(now, false);
            }
            Browse { value } if self.content && self.detail.is_none() => {
                let area = self.area();
                if guide::Browse::options(area).contains(&value) {
                    let changed = area == Area::Personal && self.browse.personal.section != value;
                    self.browse.opened = None;
                    *self.browse.cursor(area) = guide::Cursor {
                        section: value,
                        page: 0,
                    };
                    if changed {
                        // Invalidate outstanding requests when switching to watch later,
                        // or resume only due sources when returning to followed shows.
                        self.begin(now, false);
                    }
                }
            }
            FeedPage { value } if self.content => {
                let area = self.area();
                let query = norm(&self.query);
                let view = self.browse.describe(&self.store, area, &query, now);
                let last = view["pages"].as_u64().unwrap_or(0).saturating_sub(1) as usize;
                let current = self.browse.cursor(area);
                current.page = current
                    .page
                    .min(last)
                    .saturating_add_signed(value as isize)
                    .min(last);
            }
            ProgramOpen { value }
                if self
                    .detail
                    .as_ref()
                    .is_some_and(|d| d.panel == crate::session::Panel::Shows) =>
            {
                if let Some(d) = &self.detail {
                    self.browse.opened = guide::Browse::shows(&self.store, &d.id)
                        .into_iter()
                        .find(|p| p.id() == value);
                }
            }
            ProgramOpen { value } if self.content && self.detail.is_none() => {
                self.browse.opened = guide::Browse::find(&self.store, self.area(), &value);
            }
            CloseProgram => self.browse.opened = None,
            SaveProgram => {
                if let Some(item) = &self.browse.opened {
                    self.store.warning |= self.store.bookmark(item.clone()).is_err();
                }
            }
            QueueProgram => {
                if let Some(item) = self
                    .browse
                    .opened
                    .as_ref()
                    .and_then(|p| p.selection(&self.store))
                {
                    self.select(item);
                    self.browse.opened = None;
                }
            }
            Metric { value } => {
                self.content = false;
                self.browse.opened = None;
                self.tab = if value.music() {
                    crate::session::Tab::Music
                } else {
                    crate::session::Tab::Now
                };
                self.detail = None;
                let filter = self.filter_mut();
                filter.reset();
                filter.metric = value;
                if value.activity() {
                    filter.growth = false
                }
                self.dirty = true;
                self.begin(now, false);
            }
            Sort { value } if !self.filter().metric.activity() => {
                let f = self.filter_mut();
                match value.as_str() {
                    "total" => f.growth = false,
                    "7" if f.metric.music() => return,
                    "7" | "30" => {
                        f.growth = true;
                        f.period = if value == "7" { 7 } else { 30 }
                    }
                    _ => return,
                }
                f.reset();
                self.dirty = true;
            }
            Growth if !self.filter().metric.activity() => {
                let f = self.filter_mut();
                f.growth = !f.growth;
                f.reset();
                self.dirty = true
            }
            Following
                if self.detail.is_none()
                    && matches!(
                        self.tab,
                        crate::session::Tab::Now | crate::session::Tab::Music
                    ) =>
            {
                self.stop();
                let f = self.filter_mut();
                f.following = !f.following;
            }
            BoardAt => self.board_at(now),
            Range => {
                let f = self.filter_mut();
                f.all = !f.all;
                f.reset();
                self.dirty = true
            }
            Period { value } if matches!(value, 7 | 30) && !self.filter().metric.music() => {
                let f = self.filter_mut();
                f.period = value;
                f.reset();
                self.dirty = true
            }
            Latest => self.filter_mut().reset(),
            Step { value } => {
                self.rebuild();
                let mut f = self.filter().clone();
                self.timeline.step(&mut f, value);
                *self.filter_mut() = f
            }
            Seek { value } => {
                self.rebuild();
                if let Some(&d) = self.timeline.days.get(value) {
                    self.stop();
                    self.filter_mut().sampled = false;
                    self.filter_mut().cursor = Some(d)
                }
            }
            Calendar { value }
                if self.detail.is_none()
                    && matches!(
                        self.tab,
                        crate::session::Tab::Now | crate::session::Tab::Music
                    )
                    && !self.filter().metric.activity() =>
            {
                self.rebuild();
                if value.is_none_or(|day| self.timeline.data.contains_key(&day)) {
                    self.stop();
                    self.calendar = value;
                }
            }
            SeekDay { value }
                if self.detail.is_none()
                    && matches!(
                        self.tab,
                        crate::session::Tab::Now | crate::session::Tab::Music
                    ) =>
            {
                // Jump to the date the user saw, even when a refresh has
                // inserted older observations since the frame was rendered.
                self.rebuild();
                if self.timeline.data.contains_key(&value) {
                    self.stop();
                    let f = self.filter_mut();
                    f.sampled = false;
                    f.cursor = Some(value);
                }
            }
            Toggle | Tick => {
                self.rebuild();
                let mut f = self.filter().clone();
                if matches!(cmd, Toggle) {
                    self.timeline.toggle(&mut f)
                } else if self.detail.is_none() {
                    self.timeline.advance(&mut f)
                }
                *self.filter_mut() = f
            }
            Pause => self.stop(),
            Artist { id } if self.store.artist(&id).is_some() => {
                // The user has resumed browsing. Back should return to the
                // row they just opened, even after a prior date jump.
                self.spotlight = None;
                self.calendar = None;
                let from_show = self
                    .browse
                    .opened
                    .as_ref()
                    .is_some_and(|p| !p.kind.music() && p.artists.contains(&id));
                self.browse.opened = None;
                if !self.content {
                    self.rebuild();
                }
                let f = self.filter();
                let metric = if f.metric.activity() {
                    crate::model::Metric::Views
                } else {
                    f.metric
                };
                let anchor = if !self.content
                    && matches!(
                        self.tab,
                        crate::session::Tab::Music | crate::session::Tab::Now
                    ) {
                    self.timeline.current(f)
                } else {
                    None
                };
                self.detail = Some(Detail {
                    id,
                    metric,
                    all: f.all,
                    anchor,
                    panel: if from_show {
                        crate::session::Panel::Shows
                    } else if self.content || self.tab == crate::session::Tab::Library {
                        crate::session::Panel::Songs
                    } else {
                        crate::session::Panel::Trend
                    },
                    kind: if self.content || self.tab == crate::session::Tab::Library {
                        crate::model::Kind::All
                    } else {
                        crate::model::Kind::Original
                    },
                    ..Detail::default()
                });
                self.begin(now, false);
            }
            Back => {
                self.browse.opened = None;
                self.detail = None;
                self.begin(now, false)
            }
            Panel { value } => {
                self.browse.opened = None;
                if let Some(d) = &mut self.detail {
                    d.panel = value;
                    d.picker = None;
                    self.begin(now, false)
                }
            }
            TrendMetric { value } if !value.activity() => {
                if let Some(d) = &mut self.detail {
                    if d.metric == value
                        || (value.audience()
                            && self
                                .store
                                .artist(&d.id)
                                .is_none_or(|a| a.spotify.is_empty()))
                    {
                        return;
                    }
                    d.metric = value;
                    d.cursor = None;
                    d.anchor = None;
                    d.picker = None;
                    if d.peer
                        .as_deref()
                        .and_then(|id| self.store.artist(id))
                        .is_some_and(|a| !d.eligible(a))
                    {
                        d.peer = None;
                    }
                    self.begin(now, false)
                }
            }
            CompareSearch { value } => {
                if let Some(d) = self
                    .detail
                    .as_mut()
                    .filter(|d| d.panel == crate::session::Panel::Trend)
                {
                    d.picker = value.map(|s| s.chars().take(120).collect());
                }
            }
            Compare { value } => {
                if let Some(d) = self
                    .detail
                    .as_mut()
                    .filter(|d| d.panel == crate::session::Panel::Trend)
                {
                    if let Some(id) = &value {
                        if !self.store.artist(id).is_some_and(|a| d.eligible(a)) {
                            return;
                        }
                    }
                    d.picker = None;
                    if d.peer != value {
                        d.peer = value;
                        self.begin(now, false);
                    }
                }
            }
            TrendRange => {
                if let Some(d) = &mut self.detail {
                    d.all = !d.all;
                    d.cursor = None
                }
            }
            Relative => {
                if let Some(d) = &mut self.detail {
                    d.relative = !d.relative
                }
            }
            Inspect { value } => {
                if let Some(d) = &mut self.detail {
                    d.cursor = d.trend(&self.store, now).nearest(value)
                }
            }
            Move { value } => {
                if let Some(d) = &mut self.detail {
                    let info = d.trend(&self.store, now);
                    let i = info.index.saturating_add_signed(value as isize);
                    if let Some(dot) = info.points.get(i) {
                        d.cursor = Some(dot.date)
                    }
                }
            }
            Kind { value } if value != crate::model::Kind::Unknown => {
                if let Some(d) = &mut self.detail {
                    d.kind = value;
                    d.page = 0;
                    self.begin(now, false)
                }
            }
            Page { value } => {
                let pages = self.tracks().len().div_ceil(3);
                if let Some(d) = &mut self.detail {
                    d.page = d
                        .page
                        .saturating_add_signed(value as isize)
                        .min(pages.saturating_sub(1))
                }
            }
            More => self.more(),
            Star { id } if self.store.artist(&id).is_some() => {
                let was_local = self.local_list();
                let set = &mut self.store.favorites.artists;
                if !set.remove(&id) {
                    set.insert(id);
                }
                self.store.warning |= self.store.save_favorites().is_err();
                if was_local != self.local_list() {
                    self.begin(now, false);
                }
            }
            Query { value } => {
                let area = self.area();
                self.browse.cursor(area).page = 0;
                self.query = value.chars().take(120).collect();
                self.stop()
            }
            ClearRecent => {
                self.store.favorites.recent.clear();
                self.selection = None;
                self.store.warning |= self.store.save_favorites().is_err();
            }
            Pick { video, start } => self.pick(&video, start),
            Dismiss => self.selection = None,
            Skip { value } => {
                if let Some(s) = &self.selection {
                    let tracks = self.tracks();
                    if !self.detail.as_ref().is_some_and(|d| {
                        d.id == s.artist && d.panel == crate::session::Panel::Songs
                    }) {
                        return;
                    }
                    let target = tracks
                        .iter()
                        .position(|t| t.key() == s.track.key())
                        .and_then(|i| i.checked_add_signed(value as isize));
                    if let Some((index, track)) = target.and_then(|i| Some((i, tracks.get(i)?))) {
                        let (v, start) = (track.video.clone(), track.start);
                        self.pick(&v, start);
                        if let Some(d) = &mut self.detail {
                            d.page = index / 3;
                        }
                    }
                }
            }
            Key { value } => {
                let value = value.trim();
                if !value.is_empty() && !valid_key(value) {
                    self.issue = Some(Problem::Refused);
                    return;
                }
                self.key = value.to_string();
                self.extra = Extra::default();
                self.begin(now, false)
            }
            Org { value } if value < GROUPS.len() && value != self.store.org => {
                self.browse = guide::Browse::default();
                self.store = Store::open(&self.path, value, now);
                self.store.warning |=
                    std::fs::write(self.path.join("organization"), value.to_string()).is_err();
                self.detail = None;
                self.selection = None;
                self.query.clear();
                self.extra = Extra::default();
                self.now_filter = Filter::new(crate::model::Metric::Subs);
                self.music_filter = Filter::new(if value == 0 {
                    crate::model::Metric::Listeners
                } else {
                    crate::model::Metric::Originals
                });
                self.dirty = true;
                self.begin(now, false)
            }
            _ => {}
        }
    }

    fn snapshot(&mut self, now: i64) -> Value {
        if !self.content && matches!(self.tab, Tab::Now | Tab::Music) && self.detail.is_none() {
            self.rebuild()
        }
        let f = self.filter();
        let metric = f.metric;
        let query = norm(&self.query);
        let mut out = json!({
            "tab":self.tab,"org":self.store.org,"groups":GROUPS,"connected":!self.key.is_empty(),"epoch":self.epoch,
            "query":self.query,"metric":metric,"growth":f.growth,"period":f.period,"all":f.all,
            "playing":f.playing,"busy":self.busy(),"done":self.done,"total":self.done+self.queue.len()+usize::from(self.inflight),
            "errors":self.errors,"message":self.issue.as_ref().map(Problem::message),
            "warning":self.store.warning,"at":self.aggregate_at(),"favorites":self.store.favorites.artists,
            "selection":self.selection,"roster":self.store.artists.len(),
            "partial":self.stopped||(self.store.roster.partial && !self.local_list())||
                (self.tab==Tab::Live && self.store.schedule.partial)||
                ((!self.content || self.detail.as_ref().is_some_and(|d| d.panel==Panel::Trend))&&metric.activity()&&!self.store.activity.complete&&self.store.activity.at>0)
        });
        if let Some(d) = &self.detail {
            let tracks = self.tracks();
            let n = tracks.len();
            let pages = n.div_ceil(3);
            let page = d.page.min(pages.saturating_sub(1));
            let data = &self.store.profiles[&d.id];
            let mut detail = json!({
                "artist":self.store.artist(&d.id),"metric":d.metric,"panel":d.panel,
                "all":d.all,"relative":d.relative,"kind":d.kind,"page":page,"pages":pages,"count":n,
                "more":self.extra.id==d.id&&self.extra.mode==dex_mode(d.kind)&&self.extra.more&&!self.key.is_empty(),
                "originals":data.original_count,
            });
            match d.panel {
                Panel::Songs => {
                    if let Some(current) = self.selection.as_ref().filter(|s| s.artist == d.id) {
                        if let Some(i) = tracks.iter().position(|t| t.key() == current.track.key())
                        {
                            out["canPrevious"] = json!(i > 0);
                            out["canNext"] = json!(i + 1 < tracks.len());
                        }
                    }
                    detail["songs"] = json!(tracks
                        .into_iter()
                        .skip(page * 3)
                        .take(3)
                        .collect::<Vec<_>>());
                }
                Panel::Shows => {
                    detail["shows"] = json!(guide::Browse::shows(&self.store, &d.id));
                    if self.browse.opened.is_some() {
                        out["guide"] = self.browse.artist_sheet(&self.store, now);
                    }
                }
                Panel::Releases => detail["releases"] = json!(data.releases),
                Panel::Trend => {
                    let graph = d.trend(&self.store, now);
                    if let Some(a) = d.peer.as_deref().and_then(|id| self.store.artist(id)) {
                        detail["peer"] = json!(a);
                    }
                    if let Some(query) = d.picker.as_deref() {
                        detail["picker"] = json!({"query":query, "candidates":d.candidates(&self.store, now, query)});
                    }
                    // Preserve the user's preference for the next multi-point plot,
                    // while displaying the actual total on single-observation plots.
                    detail["relative"] = json!(d.relative && graph.points.len() > 1);
                    detail["trend"] = json!(graph);
                }
            }
            out["detail"] = detail;
        } else if self.content {
            out["guide"] = self.browse.describe(&self.store, self.area(), &query, now);
        } else if self.tab == Tab::Library {
            let mut artists: Vec<_> = self
                .store
                .artists
                .iter()
                .filter(|a| a.matches(&query))
                .collect();
            artists.sort_by_key(|a| !self.store.favorites.artists.contains(&a.id));
            out["artists"] = json!(artists);
            out["recent"] = json!(self.store.favorites.recent);
        } else if self.tab == Tab::Live {
            out["events"] = json!(self.store.visible_events(now));
        } else {
            let rows = self.timeline.rows(f);
            let date = self.timeline.current(f);
            let lookup: BTreeMap<_, _> = self.store.artists.iter().map(|a| (&a.id, a)).collect();
            out["index"] = json!(date
                .and_then(|d| self.timeline.days.binary_search(&d).ok())
                .unwrap_or(0));
            out["day"] = json!(date);
            out["days"] = json!(self.timeline.days.len());
            out["playable"] = json!(self.timeline.frames.len() > 1);
            out["ranked"] = json!(rows.len());
            let followed = &self.store.favorites.artists;
            out["following"] = json!(f.following);
            out["followed"] = json!(self
                .store
                .artists
                .iter()
                .filter(|a| followed.contains(&a.id))
                .count());
            out["followedRanked"] = json!(rows.iter().filter(|r| followed.contains(&r.id)).count());
            out["spotlight"] = json!(self.spotlight);
            if self.spotlight.is_none() {
                out["coverage"] = json!(self.timeline.coverage(f));
            }
            if let Some(anchor) = self.calendar {
                out["calendar"] = json!(self.timeline.calendar(anchor));
            }
            if metric == Metric::Duration {
                out["missing"] = json!(rank::aggregate(&self.store.activity, f.period)
                    .values()
                    .map(|v| v.2)
                    .sum::<usize>())
            }
            out["rows"]=Value::Array(rows.iter().filter_map(|r|{
                let a=lookup.get(&r.id)?;
                if (f.following && !followed.contains(&r.id)) || !a.matches(&query){return None}
                Some(json!({"artist":a,"total":r.total,"score":r.score,"rank":r.rank,"change":r.change,"published":r.published,"pending":r.pending,"movement":r.movement,"ratio":r.ratio}))
            }).collect());
        }
        out
    }
}

// No JNI references cross a thread or escape a call. Only plan/apply/render hold
// the state lock. Slow network responses cannot block controls or roll back a
// change of organization, key, or artist.
pub struct Engine<T> {
    session: Mutex<Session>,
    client: T,
}
impl<T: Transport> Engine<T> {
    pub fn new(root: &Path, client: T, now: i64) -> Self {
        let _ = std::fs::create_dir_all(root);
        Self {
            session: Mutex::new(Session::new(root, now)),
            client,
        }
    }
    pub fn dispatch(&self, cmd: Action, now: i64) -> Value {
        let mut state = self.session.lock().unwrap();
        state.action(cmd, now);
        state.snapshot(now)
    }
    pub fn work(&self, epoch: u64, now: i64) -> bool {
        let (work, org, key) = {
            let mut s = self.session.lock().unwrap();
            if s.inflight || s.epoch != epoch {
                return false;
            }
            let Some(job) = s.queue.pop_front() else {
                return false;
            };
            s.inflight = true;
            (job, s.store.org, s.key.clone())
        };
        let valid = || self.session.lock().unwrap().epoch == epoch;
        let result = work.execute(&self.client, org, &key, now, &valid);
        let mut s = self.session.lock().unwrap();
        if s.epoch != epoch {
            return false;
        }
        s.finish(work, result, now);
        true
    }
}
