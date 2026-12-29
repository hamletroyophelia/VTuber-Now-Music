//! Content discovery. Statistics, chart eligibility and view counts never
//! decide which stream or song to show. All rows describe public metadata.
use crate::{cache::Store, model::*};
use chrono::NaiveDate;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::{
    cmp::Reverse,
    collections::{BTreeMap, BTreeSet, HashSet},
    sync::LazyLock,
};

pub const CAST_TTL: i64 = 300;
pub const MUSIC_TTL: i64 = 3600;
pub const CLIP_TTL: i64 = 1800;
pub const RELEASE_TTL: i64 = 43_200;
const PAGE: usize = 12;
const SEED: &str = include_str!("../data/home-programs.psv");

#[derive(Clone, Copy, Debug, Default, Serialize, Deserialize, PartialEq, Eq, PartialOrd, Ord)]
#[serde(rename_all = "lowercase")]
pub enum Section {
    #[default]
    Home,
    Live,
    Planned,
    Clip,
    Archive,
    Mv,
    Original,
    Cover,
    Karaoke,
    Release,
    Saved,
}
impl Section {
    pub const NOW: [Self; 5] = [
        Self::Home,
        Self::Live,
        Self::Planned,
        Self::Clip,
        Self::Archive,
    ];
    pub const MUSIC: [Self; 6] = [
        Self::Home,
        Self::Mv,
        Self::Original,
        Self::Cover,
        Self::Karaoke,
        Self::Release,
    ];
    pub const PERSONAL: [Self; 2] = [Self::Home, Self::Saved];
    pub fn music(self) -> bool {
        Self::MUSIC[1..].contains(&self)
    }
    pub fn mv(self) -> bool {
        matches!(self, Self::Mv | Self::Original | Self::Cover)
    }
    pub fn scheduled(self) -> bool {
        matches!(self, Self::Live | Self::Planned | Self::Archive)
    }
    pub fn label(self) -> &'static str {
        match self {
            Self::Live => "直播",
            Self::Planned => "预告",
            Self::Archive => "往期节目",
            Self::Clip => "中文烤肉",
            Self::Mv => "MV",
            Self::Original => "原创 MV",
            Self::Cover => "翻唱 MV",
            Self::Karaoke => "歌回 歌会 歌枠 karaoke",
            Self::Release => "音乐发行",
            Self::Home | Self::Saved => "",
        }
    }
}

static NAMES: LazyLock<BTreeMap<String, String>> = LazyLock::new(|| {
    let mut names = BTreeMap::new();
    for member in bundled() {
        for name in [member.name, member.alias] {
            if !name.is_empty() {
                names.insert(norm(&name), member.id.clone());
            }
        }
    }
    for (name, id) in include_str!("../data/home-aliases.psv")
        .lines()
        .filter_map(|v| v.split_once('|'))
    {
        if channel(id) && !name.is_empty() {
            names.insert(norm(name), id.to_string());
        }
    }
    names
});

pub fn resolve(names: &[String]) -> Vec<String> {
    let mut seen = HashSet::new();
    names
        .iter()
        .filter_map(|n| NAMES.get(&norm(n)))
        .filter(|id| seen.insert(*id))
        .cloned()
        .collect()
}

/// v0.2 and earlier sometimes used the chart page's generic 'watch video'
/// link as a cover title. Repair only this exact failure and only by video ID.
pub fn repair(track: &mut Track) -> bool {
    static TITLES: LazyLock<BTreeMap<&'static str, &'static str>> = LazyLock::new(|| {
        include_str!("../data/cover-titles.tsv")
            .lines()
            .filter_map(|v| v.split_once('\t'))
            .collect()
    });
    if track.title.trim_start().starts_with("動画を見る") {
        if let Some(name) = TITLES.get(track.video.as_str()) {
            track.title = (*name).to_string();
        } else {
            return false;
        }
    }
    true
}

pub static CATALOGUE: LazyLock<BTreeMap<String, Vec<Track>>> = LazyLock::new(|| {
    let mut out: BTreeMap<String, Vec<Track>> = BTreeMap::new();
    for line in include_str!("../data/home-works.psv").lines() {
        let mut f = line.split('|');
        let (Some(person), Some(id), Some(kind), Some(day), Some(views), Some(title)) =
            (f.next(), f.next(), f.next(), f.next(), f.next(), f.next())
        else {
            continue;
        };
        let track = Track {
            video: id.into(),
            title: title.into(),
            kind: match kind {
                "original" => Kind::Original,
                "cover" => Kind::Cover,
                "karaoke" => Kind::Karaoke,
                "unknown" => Kind::Unknown,
                _ => continue,
            },
            date: NaiveDate::parse_from_str(day, "%Y-%m-%d").ok(),
            views: views.parse().ok(),
            ..Track::default()
        };
        if channel(person) && track.valid() && !title.starts_with("動画を見る") {
            out.entry(person.to_owned()).or_default().push(track);
        }
    }
    out
});

#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct Program {
    pub kind: Section,
    pub key: String,
    pub stamp: Option<i64>,
    pub artists: Vec<String>,
    pub byline: String,
    pub title: String,
    pub credit: String,
    pub article: String,
    pub origin: String,
    pub cover: String,
}

pub fn code(id: &str) -> bool {
    (1..=14).contains(&id.len()) && id.bytes().all(|b| b.is_ascii_digit())
}
pub fn cover_path(path: &str) -> bool {
    path.starts_with("uploads/")
        && path.len() <= 220
        && !path.contains("..")
        && path
            .bytes()
            .all(|v| v.is_ascii_alphanumeric() || b"_./-".contains(&v))
}

impl Program {
    /// Older feeds can predate a verified channel mapping. Re-read the
    /// credited names in source order, never the title or translator's name.
    /// Keep the original IDs if a correction would discard any known credit.
    pub(crate) fn restore_credits(&mut self) {
        if !(self.kind.scheduled() || self.kind == Section::Clip) {
            return;
        }
        let names: Vec<_> = self.byline.split('、').map(str::to_owned).collect();
        if names.len() <= self.artists.len() {
            return;
        }
        let ids = resolve(&names);
        if ids.len() <= 80
            && ids.len() > self.artists.len()
            && self.artists.iter().all(|v| ids.contains(v))
        {
            self.artists = ids;
        }
    }

    // Borrow keys while filtering. Only a release can share its numeric
    // publisher ID with a video ID without denoting the same content.
    fn identity(&self) -> (bool, &str) {
        (self.kind == Section::Release, &self.key)
    }

    pub fn id(&self) -> String {
        if self.kind == Section::Release {
            format!("release:{}", self.key)
        } else {
            self.key.clone()
        }
    }
    pub fn valid(&self) -> bool {
        let release = self.kind == Section::Release;
        let clip = self.kind == Section::Clip;
        !matches!(self.kind, Section::Home | Section::Saved)
            && if release {
                code(&self.key)
            } else {
                video(&self.key)
            }
            && self.stamp.map_or(self.kind.music() && !release, |v| {
                (946_684_800..=4_102_444_799).contains(&v)
            })
            && (self.kind.scheduled() || !self.title.trim().is_empty())
            && self.title.len() <= 1800
            && !self.title.starts_with("動画を見る")
            && self.artists.len() <= 80
            && self.artists.iter().all(|v| channel(v))
            && !self.byline.trim().is_empty()
            && self.byline.len() <= 1800
            && self.credit.len() <= 600
            && (!clip || (!self.credit.is_empty() && code(&self.article)))
            && (clip || self.article.is_empty())
            && (self.origin.is_empty() || clip && self.key != self.origin && video(&self.origin))
            && (self.cover.is_empty() || release && cover_path(&self.cover))
    }
    fn matches(&self, term: &str, artists: &BTreeSet<&str>) -> bool {
        term.is_empty()
            || self.artists.iter().any(|id| artists.contains(id.as_str()))
            || [&self.title, &self.byline, &self.credit, &self.key]
                .iter()
                .any(|v| norm(v).contains(term))
            || norm(self.kind.label()).contains(term)
    }
    pub fn selection(&self, store: &Store) -> Option<Selection> {
        if !self.kind.music() || self.kind == Section::Release {
            return None;
        }
        for id in &self.artists {
            let Some(a) = store.artist(id) else { continue };
            if let Some(track) = available(store, id).find(|v| v.video == self.key && v.start == 0)
            {
                return Some(Selection {
                    artist: id.clone(),
                    label: a.name.clone(),
                    track: track.clone(),
                });
            }
        }
        None
    }
}

/// Discovery adds recent items without changing the artist's counted tracks,
/// their shared credits or the date of the last successful full profile.
pub fn available<'a>(store: &'a Store, id: &str) -> impl Iterator<Item = &'a Track> {
    // The full catalogue on an upgraded device can predate the new app.
    // Keep its metadata and add newly shipped videos until a full refresh
    // succeeds. A newer authoritative catalogue may have removed a video.
    // This view never modifies the stored profile, totals or freshness.
    let profile = store.profiles.get(id);
    let with_picks = store.org == 0
        && profile.is_none_or(|p| {
            (p.songs.is_empty() && p.songs_at == 0) || p.songs_at < store.bundled_at
        });
    let picks = if with_picks { CATALOGUE.get(id) } else { None };
    let mut seen = HashSet::new();
    profile
        .into_iter()
        .flat_map(|p| &p.songs)
        .chain(store.supplements.get(id).into_iter().flatten())
        .chain(picks.into_iter().flatten())
        .filter(move |t| seen.insert(t.key()))
}

#[derive(Clone, Default, Debug, Serialize, Deserialize)]
#[serde(default)]
pub struct Bulletin {
    pub schedule: Vec<Program>,
    pub clips: Vec<Program>,
    pub releases: Vec<Program>,
    pub videos: Vec<Program>,
    pub singing: Vec<Program>,
    pub videos_at: i64,
    pub singing_at: i64,
    pub schedule_at: i64,
    pub clips_at: i64,
    pub releases_at: i64,
}

impl Bulletin {
    pub fn bundled() -> Self {
        let mut lines = SEED.lines();
        let at = lines.next().and_then(|v| v.parse().ok()).unwrap_or(0);
        let mut feed = Self {
            schedule_at: at,
            clips_at: at,
            releases_at: at,
            videos_at: at,
            singing_at: at,
            ..Default::default()
        };
        for line in lines {
            let f: Vec<_> = line.split('|').collect();
            let [kind, key, stamp, ids, byline, title, credit, article, origin, cover] =
                f.as_slice()
            else {
                continue;
            };
            let item = Program {
                kind: match *kind {
                    "live" => Section::Live,
                    "planned" => Section::Planned,
                    "archive" => Section::Archive,
                    "clip" => Section::Clip,
                    "release" => Section::Release,
                    _ => continue,
                },
                key: key.to_string(),
                stamp: stamp.parse().ok(),
                artists: ids
                    .split(',')
                    .filter(|s| !s.is_empty())
                    .map(str::to_string)
                    .collect(),
                byline: byline.to_string(),
                title: title.to_string(),
                credit: credit.to_string(),
                article: article.to_string(),
                origin: origin.to_string(),
                cover: cover.to_string(),
            };
            if item.valid() {
                match item.kind {
                    Section::Clip => feed.clips.push(item),
                    Section::Release => feed.releases.push(item),
                    _ => feed.schedule.push(item),
                }
            }
        }
        feed
    }

    pub fn supplements(&self) -> BTreeMap<String, Vec<Track>> {
        let mut result: BTreeMap<String, Vec<Track>> = BTreeMap::new();
        for row in self.videos.iter().chain(&self.singing) {
            let kind = match row.kind {
                Section::Cover => Kind::Cover,
                Section::Original => Kind::Original,
                Section::Karaoke => Kind::Karaoke,
                _ => continue,
            };
            for id in &row.artists {
                let songs = result.entry(id.clone()).or_default();
                if !songs.iter().any(|t| t.video == row.key) {
                    songs.push(Track {
                        video: row.key.clone(),
                        title: row.title.clone(),
                        kind,
                        date: row.stamp.map(today),
                        ..Default::default()
                    });
                }
            }
        }
        result
    }
    pub fn restore(&mut self, cached: Self, now: i64) {
        if cached.videos_at > self.videos_at
            && cached.videos_at <= now
            && (1..=240).contains(&cached.videos.len())
            && cached.videos.iter().all(|p| {
                matches!(p.kind, Section::Cover | Section::Original)
                    && p.valid()
                    && !p.artists.is_empty()
            })
        {
            self.videos = cached.videos;
            self.videos_at = cached.videos_at;
        }
        if cached.singing_at > self.singing_at
            && cached.singing_at <= now
            && (1..=120).contains(&cached.singing.len())
            && cached
                .singing
                .iter()
                .all(|p| p.kind == Section::Karaoke && p.valid() && !p.artists.is_empty())
        {
            self.singing = cached.singing;
            self.singing_at = cached.singing_at;
        }
        if cached.schedule_at > self.schedule_at
            && cached.schedule_at <= now
            && cached.schedule.len() <= 600
            && cached
                .schedule
                .iter()
                .all(|p| p.kind.scheduled() && p.valid())
        {
            self.schedule = cached.schedule;
            self.schedule_at = cached.schedule_at;
        }
        if cached.clips_at > self.clips_at
            && cached.clips_at <= now
            && cached.clips.len() <= 200
            && cached
                .clips
                .iter()
                .all(|p| p.kind == Section::Clip && p.valid())
        {
            self.clips = cached.clips;
            self.clips_at = cached.clips_at;
        }
        if cached.releases_at > self.releases_at
            && cached.releases_at <= now
            && cached.releases.len() <= 100
            && cached
                .releases
                .iter()
                .all(|p| p.kind == Section::Release && p.valid())
        {
            self.releases = cached.releases;
            self.releases_at = cached.releases_at;
        }
    }

    pub fn replace(&mut self, section: Section, mut rows: Vec<Program>, now: i64) {
        match section {
            Section::Mv => {
                rows.append(&mut self.videos);
                self.videos = latest(rows, 240);
                self.videos_at = now;
            }
            Section::Karaoke => {
                rows.append(&mut self.singing);
                self.singing = latest(rows, 120);
                self.singing_at = now;
            }
            Section::Clip => {
                rows.append(&mut self.clips);
                self.clips = latest(rows, 200);
                self.clips_at = now;
            }
            Section::Release => {
                rows.append(&mut self.releases);
                self.releases = latest(rows, 100);
                self.releases_at = now;
            }
            _ => {
                for row in &mut rows {
                    if row.title.is_empty() {
                        if let Some(old) = self.schedule.iter().find(|v| v.key == row.key) {
                            row.title.clone_from(&old.title);
                        }
                    }
                }
                let mut seen: HashSet<_> = rows.iter().map(Program::id).collect();
                rows.retain(|v| v.kind != Section::Archive || !v.title.is_empty());
                rows.extend(
                    self.schedule
                        .drain(..)
                        .filter(|v| v.kind == Section::Archive && seen.insert(v.id())),
                );
                rows.truncate(600);
                self.schedule = rows;
                self.schedule_at = now;
            }
        }
    }
}

fn latest(mut items: Vec<Program>, max: usize) -> Vec<Program> {
    let mut seen = HashSet::new();
    items.retain(|p| seen.insert(p.id()));
    items.sort_by_key(|p| (Reverse(p.stamp), p.id()));
    items.truncate(max);
    items
}

/// Keep complete collaborations on a single MV card. Timed performances
/// remain selectable in the artist catalogue and are not whole-video cards.
pub fn works(store: &Store) -> Vec<Program> {
    let mut rows: BTreeMap<&str, Program> = BTreeMap::new();
    for artist in &store.artists {
        for song in available(store, &artist.id).filter(|v| v.start == 0) {
            let item = rows.entry(&song.video).or_insert_with(|| Program {
                kind: match song.kind {
                    Kind::Original => Section::Original,
                    Kind::Cover => Section::Cover,
                    Kind::Karaoke => Section::Karaoke,
                    _ => Section::Mv,
                },
                key: song.video.clone(),
                title: song.title.clone(),
                stamp: song
                    .date
                    .and_then(|v| v.and_hms_opt(0, 0, 0))
                    .map(|v| v.and_utc().timestamp()),
                ..Default::default()
            });
            if !item.artists.contains(&artist.id) {
                if !item.byline.is_empty() {
                    item.byline.push('、');
                }
                item.byline.push_str(&artist.name);
                item.artists.push(artist.id.clone());
            }
        }
    }
    let mut values: Vec<_> = rows.into_values().filter(Program::valid).collect();
    values.sort_by_key(|p| Reverse(p.stamp));
    values
}

#[derive(Clone, Copy, Default)]
pub struct Cursor {
    pub section: Section,
    pub page: usize,
}
#[derive(Default)]
pub struct Browse {
    pub now: Cursor,
    pub music: Cursor,
    pub personal: Cursor,
    pub opened: Option<Program>,
}

#[derive(Clone, Copy, PartialEq, Eq)]
pub enum Area {
    Now,
    Music,
    Personal,
}

impl Browse {
    pub fn cursor(&mut self, area: Area) -> &mut Cursor {
        match area {
            Area::Now => &mut self.now,
            Area::Music => &mut self.music,
            Area::Personal => &mut self.personal,
        }
    }

    pub fn options(area: Area) -> &'static [Section] {
        match area {
            Area::Now => &Section::NOW,
            Area::Music => &Section::MUSIC,
            Area::Personal => &Section::PERSONAL,
        }
    }

    fn programs(store: &Store) -> &[Program] {
        store.programs.get_or_init(|| {
            let feed = &store.bulletin;
            let mut events: Vec<_> = if store.org == 0 {
                feed.schedule.clone()
            } else {
                store
                    .schedule
                    .items
                    .iter()
                    .map(|v| Program {
                        kind: if v.live {
                            Section::Live
                        } else {
                            Section::Planned
                        },
                        key: v.video.clone(),
                        stamp: Some(v.start),
                        byline: store
                            .artist(&v.artist)
                            .map_or_else(|| v.artist.clone(), |a| a.name.clone()),
                        artists: if channel(&v.artist) {
                            vec![v.artist.clone()]
                        } else {
                            vec![]
                        },
                        title: v.title.clone(),
                        ..Default::default()
                    })
                    .filter(Program::valid)
                    .collect()
            };
            events.sort_by_key(|v| match v.kind {
                Section::Live => (0, -v.stamp.unwrap_or_default(), v.key.clone()),
                Section::Planned => (1, v.stamp.unwrap_or_default(), v.key.clone()),
                _ => (2, -v.stamp.unwrap_or_default(), v.key.clone()),
            });
            events.extend(feed.clips.iter().cloned());
            let mut seen = HashSet::new();
            events.retain(|item| seen.insert(item.id()));
            events
        })
    }

    fn music(store: &Store) -> &[Program] {
        store.music.get_or_init(|| {
            let mut rows = works(store);
            let mut seen = HashSet::new();
            rows.extend(
                store
                    .bulletin
                    .releases
                    .iter()
                    .filter(|p| seen.insert(&p.key))
                    .cloned(),
            );
            rows
        })
    }

    pub fn items(store: &Store, area: Area) -> Vec<&Program> {
        match area {
            Area::Now => Self::programs(store).iter().collect(),
            Area::Music => Self::music(store).iter().collect(),
            Area::Personal => {
                let mut rows = Self::programs(store)
                    .iter()
                    .chain(Self::music(store))
                    .collect::<Vec<_>>();
                rows.sort_by_key(|v| match v.kind {
                    Section::Live => (0, -v.stamp.unwrap_or_default()),
                    Section::Planned => (1, v.stamp.unwrap_or_default()),
                    _ => (2, -v.stamp.unwrap_or_default()),
                });
                let mut seen = HashSet::new();
                rows.retain(|item| seen.insert(item.identity()));
                rows
            }
        }
    }

    /// The same YouTube video can be a live event and a published song.
    /// Resolve a tap in the section it came from, including its play options.
    pub fn find(store: &Store, area: Area, key: &str) -> Option<Program> {
        let target = key
            .strip_prefix("release:")
            .map_or((false, key), |v| (true, v));
        let row = match area {
            Area::Now => Self::programs(store)
                .iter()
                .find(|p| p.identity() == target),
            Area::Music => Self::music(store).iter().find(|p| p.identity() == target),
            Area::Personal => Self::items(store, area)
                .into_iter()
                .chain(&store.watch_later)
                .find(|p| p.identity() == target),
        };
        row.cloned()
    }

    pub fn describe(&self, store: &Store, area: Area, query: &str, now: i64) -> Value {
        let cursor = match area {
            Area::Now => self.now,
            Area::Music => self.music,
            Area::Personal => self.personal,
        };
        let section = cursor.section;
        let empty = area == Area::Personal
            && if section == Section::Saved {
                store.watch_later.is_empty()
            } else {
                store.favorites.artists.is_empty()
            };
        let mut list = if empty {
            Vec::new()
        } else {
            Self::items(store, area)
        };
        let targets: BTreeSet<_> = if query.is_empty() {
            BTreeSet::new()
        } else {
            store
                .artists
                .iter()
                .filter(|a| a.matches(query))
                .map(|a| a.id.as_str())
                .chain(
                    NAMES
                        .iter()
                        .filter(|(k, _)| k.contains(query))
                        .map(|(_, v)| v.as_str()),
                )
                .collect()
        };
        if area == Area::Personal {
            if section == Section::Saved {
                let current: BTreeMap<_, _> = list.iter().map(|v| (v.identity(), *v)).collect();
                list = store
                    .watch_later
                    .iter()
                    .map(|p| current.get(&p.identity()).copied().unwrap_or(p))
                    .collect();
            } else {
                list.retain(|p| {
                    p.artists
                        .iter()
                        .any(|id| store.favorites.artists.contains(id))
                });
            }
        }
        list.retain(|p| {
            (section == Section::Home
                || section == Section::Saved
                || p.kind == section
                || (section == Section::Mv && p.kind.mv()))
                && p.matches(query, &targets)
        });
        let mut shelves = vec![];
        let mixed = section == Section::Home && query.is_empty() && area != Area::Personal;
        if mixed {
            let sections: &[Section] = if area == Area::Music {
                &[
                    Section::Mv,
                    Section::Karaoke,
                    Section::Original,
                    Section::Cover,
                    Section::Release,
                ]
            } else {
                &[
                    Section::Live,
                    Section::Clip,
                    Section::Planned,
                    Section::Archive,
                ]
            };
            let mut used = HashSet::new();
            for &kind in sections {
                let first = shelves.is_empty();
                let limit = if first { 1 } else { 2 };
                let slice: Vec<_> = list
                    .iter()
                    .filter(|p| p.kind == kind || kind == Section::Mv && p.kind.mv())
                    .filter(|p| used.insert(p.identity()))
                    .take(limit)
                    .collect();
                if !slice.is_empty() {
                    shelves.push(json!({"section":kind, "items":slice}));
                }
            }
        }
        let pages = list.len().div_ceil(PAGE);
        let page = cursor.page.min(pages.saturating_sub(1));
        let items = if mixed {
            vec![]
        } else {
            list.iter().skip(page * PAGE).take(PAGE).collect()
        };
        let feed = &store.bulletin;
        let at = match area {
            Area::Now if store.org != 0 => store.schedule.at,
            Area::Now if section == Section::Clip => feed.clips_at,
            Area::Now => feed.schedule_at,
            Area::Music if section == Section::Release => feed.releases_at,
            Area::Music if section == Section::Karaoke => feed.singing_at,
            Area::Music if section.mv() => feed.videos_at,
            _ => 0,
        };
        let ttl = match section {
            Section::Release => RELEASE_TTL,
            Section::Clip => CLIP_TTL,
            k if k.music() => MUSIC_TTL,
            _ => CAST_TTL,
        };
        let mut out = json!({"section":section,"items":items,"shelves":shelves,"page":page,"pages":pages,
                             "at":at, "recent": crate::cache::fresh(at, now, ttl), "options":Self::options(area)});
        self.include_selection(store, &mut out);
        out
    }

    pub fn shows(store: &Store, artist: &str) -> Vec<Program> {
        Self::items(store, Area::Now)
            .into_iter()
            .filter(|p| p.artists.iter().any(|a| a == artist))
            .cloned()
            .collect()
    }

    pub fn artist_sheet(&self, store: &Store, now: i64) -> Value {
        let at = if store.org == 0 {
            store.bulletin.schedule_at
        } else {
            store.schedule.at
        };
        let mut out = json!({"section":"home","options":[],"at":at,"recent":crate::cache::fresh(at,now,CAST_TTL)});
        self.include_selection(store, &mut out);
        out
    }

    fn include_selection(&self, store: &Store, out: &mut Value) {
        if let Some(program) = &self.opened {
            let artists: Vec<_> = program
                .artists
                .iter()
                .filter_map(|v| store.artist(v))
                .collect();
            out["opened"] = json!(program);
            out["artists"] = json!(artists);
            out["saved"] = json!(store.watch_later.iter().any(|p| p.id() == program.id()));
            out["canQueue"] = json!(program.selection(store).is_some());
        }
    }
}
