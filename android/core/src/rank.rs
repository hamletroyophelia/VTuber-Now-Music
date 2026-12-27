//! Ranking, animation planning and trend geometry. Android only renders this result.
use crate::model::*;
use chrono::{Datelike, Days};
use serde::Serialize;
use std::collections::{BTreeMap, HashMap, HashSet};

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Filter {
    pub metric: Metric,
    pub growth: bool,
    pub period: u32,
    pub all: bool,
    pub cursor: Option<Day>,
    pub playing: bool,
    /// A view filter only. Never exclude channels while computing the timeline.
    pub following: bool,
    /// Pausing a replay preserves movement relative to the previous sampled frame.
    pub sampled: bool,
}
impl Filter {
    pub fn new(metric: Metric) -> Self {
        Self {
            metric,
            growth: false,
            period: if metric.music() { 30 } else { 7 },
            all: false,
            cursor: None,
            playing: false,
            following: false,
            sampled: false,
        }
    }
    pub fn reset(&mut self) {
        self.cursor = None;
        self.playing = false;
        self.sampled = false
    }
}

#[derive(Clone, Debug, Serialize, PartialEq)]
pub struct Ranked {
    pub id: String,
    pub total: i64,
    pub change: Option<i64>,
    pub score: i64,
    pub published: bool,
    pub pending: bool,
    pub movement: i32,
    pub rank: usize,
    pub ratio: f32,
}
#[derive(Default, Debug)]
pub struct Timeline {
    pub days: Vec<Day>,
    pub frames: Vec<Day>,
    pub data: BTreeMap<Day, Vec<Ranked>>,
    highest: i64,
}

/// A shortcut only. Neither the most recent frame nor the replay plan is
/// changed when public channels finish updating at different times.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
pub struct Coverage {
    pub day: Day,
    pub count: usize,
    pub latest: usize,
}

#[derive(Debug, Serialize)]
pub struct CalendarDay {
    pub date: Day,
    pub observed: usize,
    pub pending: usize,
}

#[derive(Debug, Serialize)]
pub struct Calendar {
    pub month: String,
    pub previous: Option<Day>,
    pub next: Option<Day>,
    pub days: Vec<CalendarDay>,
}
fn sample(days: &[Day]) -> Vec<Day> {
    const STEPS: usize = 30;
    if days.len() <= STEPS + 1 {
        return days.to_vec();
    }
    (0..=STEPS)
        .map(|i| days[(i * (days.len() - 1) + STEPS / 2) / STEPS])
        .collect()
}

impl Timeline {
    pub fn from_series<'a>(
        rows: impl IntoIterator<Item = (&'a str, &'a Series)>,
        filter: &Filter,
    ) -> Self {
        let rows: Vec<_> = rows.into_iter().collect();
        let mut t = Self::default();
        let Some(end) = rows
            .iter()
            .filter_map(|(_, s)| s.last_key_value().map(|(d, _)| *d))
            .max()
        else {
            return t;
        };
        let start = if filter.all {
            Day::MIN
        } else {
            end.checked_sub_days(Days::new(29)).unwrap_or(Day::MIN)
        };
        let mut pending = Vec::new();
        for (id, series) in rows {
            // Only Music's latest original-video totals admit yesterday's actual
            // observation while today's catalogue refresh is still staggered.
            if filter.metric == Metric::Originals && !filter.growth && !series.contains_key(&end) {
                if let Some(s) = end.pred_opt().and_then(|d| series.get(&d)) {
                    pending.push(Ranked {
                        id: id.to_owned(),
                        total: s.0,
                        score: s.0,
                        change: None,
                        published: false,
                        pending: true,
                        rank: 0,
                        movement: 0,
                        ratio: 0.,
                    });
                }
            }
            for (&date, &sample) in series.range(start..=end) {
                let delta = if filter.metric.activity() {
                    None
                } else {
                    sample.change(series, date, filter.period)
                };
                let total = match (filter.period, sample.1) {
                    (30, Some((n, _))) => n,
                    _ => sample.0,
                };
                let score = match (filter.growth, delta) {
                    (true, None) => continue,
                    (true, Some(d)) => d,
                    _ => total,
                };
                t.data.entry(date).or_default().push(Ranked {
                    id: id.to_owned(),
                    total,
                    change: delta,
                    score,
                    rank: 0,
                    ratio: 0.,
                    movement: 0,
                    published: filter.period == 30 && sample.1.is_some(),
                    pending: false,
                });
            }
        }
        t.days = t.data.keys().copied().collect();
        let sampled = sample(&t.days);
        let peak = sampled.iter().map(|d| t.data[d].len()).max().unwrap_or(0);
        let music = filter.metric.music();
        let coverage = if music { peak.min(8) } else { peak };
        t.frames = sampled
            .iter()
            .copied()
            .filter(|d| {
                t.data[d].len() * 5 >= coverage * 3
                    || ((music || !filter.growth) && Some(d) == sampled.last())
            })
            .collect();
        if (music || !filter.growth) && t.frames.len() < 2 {
            t.frames = sampled
        }
        t.highest = t
            .frames
            .iter()
            .flat_map(|d| &t.data[d])
            .map(|r| r.score.abs())
            .max()
            .unwrap_or(1)
            .max(1);
        // Pending rows must not affect sample coverage or the global bar scale.
        if let Some(latest) = t.data.get_mut(&end) {
            latest.extend(pending)
        }
        for rows in t.data.values_mut() {
            rows.sort_unstable_by(|a, b| {
                b.score.cmp(&a.score).then_with(|| compare_id(&a.id, &b.id))
            });
            for (i, row) in rows.iter_mut().enumerate() {
                row.rank = i + 1
            }
        }
        t
    }
    pub fn current(&self, filter: &Filter) -> Option<Day> {
        filter
            .cursor
            .filter(|d| self.data.contains_key(d))
            .or_else(|| self.days.last().copied())
    }
    pub fn coverage(&self, filter: &Filter) -> Option<Coverage> {
        if filter.playing || filter.metric.activity() {
            return None;
        }
        let end = *self.days.last()?;
        let start = end.checked_sub_days(Days::new(29)).unwrap_or(Day::MIN);
        // Pending MV rows represent yesterday. They must not turn a single
        // new observation into an apparently complete daily snapshot.
        let observed = |rows: &[Ranked]| rows.iter().filter(|r| !r.pending).count();
        let latest = observed(&self.data[&end]);
        let (count, day) = self
            .data
            .range(start..=end)
            .map(|(&day, rows)| (observed(rows), day))
            .max()?;
        // Match the Now replay's 60% threshold. For a tie use the newer day.
        let selected = self.current(filter)?;
        (latest * 5 < count * 3 && (selected == end || selected == day)).then_some(Coverage {
            day,
            count,
            latest,
        })
    }
    /// Only expose the requested month. The entries and navigation targets
    /// are actual dates from the filtered timeline, with no timezone shift.
    pub fn calendar(&self, anchor: Day) -> Option<Calendar> {
        let month = |day: Day| (day.year(), day.month());
        let first = self.days.partition_point(|&day| month(day) < month(anchor));
        let after = self
            .days
            .partition_point(|&day| month(day) <= month(anchor));
        if first == after {
            return None;
        }
        let days = self.days[first..after]
            .iter()
            .rev()
            .map(|&date| {
                let rows = &self.data[&date];
                let pending = rows.iter().filter(|r| r.pending).count();
                CalendarDay {
                    date,
                    observed: rows.len() - pending,
                    pending,
                }
            })
            .collect();
        Some(Calendar {
            month: anchor.format("%Y-%m").to_string(),
            previous: first.checked_sub(1).map(|i| self.days[i]),
            next: self.days.get(after).copied(),
            days,
        })
    }
    pub fn step(&self, filter: &mut Filter, offset: i32) {
        let Some(d) = self.current(filter) else {
            return;
        };
        let Ok(i) = self.days.binary_search(&d) else {
            return;
        };
        filter.playing = false;
        filter.sampled = false;
        filter.cursor = Some(
            self.days[i
                .saturating_add_signed(offset as isize)
                .min(self.days.len() - 1)],
        )
    }
    pub fn toggle(&self, filter: &mut Filter) {
        if filter.playing || self.frames.len() < 2 {
            filter.playing = false;
            return;
        }
        filter.playing = true;
        filter.sampled = true;
        if filter.cursor.is_none() || self.current(filter) >= self.frames.last().copied() {
            filter.cursor = self.frames.first().copied()
        }
    }
    pub fn advance(&self, filter: &mut Filter) {
        if !filter.playing {
            return;
        }
        let next = self
            .frames
            .iter()
            .copied()
            .find(|d| Some(*d) > filter.cursor);
        if let Some(d) = next {
            filter.cursor = Some(d)
        }
        filter.playing = next.is_some() && next != self.frames.last().copied()
    }
    pub fn rows(&self, filter: &Filter) -> Vec<Ranked> {
        let Some(d) = self.current(filter) else {
            return vec![];
        };
        let mut rows = self.data[&d].clone();
        let order = if filter.sampled {
            &self.frames
        } else {
            &self.days
        };
        let prior = order.iter().rev().find(|day| **day < d);
        let max = rows
            .iter()
            .map(|r| r.score.abs())
            .max()
            .unwrap_or(1)
            .max(self.highest);
        for r in &mut rows {
            r.ratio = r.score.abs() as f32 / max as f32
        }
        if let Some(prev) = prior {
            movement(&mut rows, &self.data[prev])
        }
        rows
    }
}
// A new entrant, or a missing report, cannot move everyone else's position.
fn movement(rows: &mut [Ranked], prev: &[Ranked]) {
    let members: HashSet<_> = rows.iter().map(|r| r.id.as_str()).collect();
    let old: HashMap<_, _> = prev
        .iter()
        .filter(|r| members.contains(r.id.as_str()))
        .enumerate()
        .map(|(i, r)| (r.id.as_str(), i as i32))
        .collect();
    let mut shared_slot = 0;
    for r in rows {
        if let Some(pos) = old.get(r.id.as_str()) {
            r.movement = pos - shared_slot;
            shared_slot += 1;
        }
    }
}

/// A comparison always uses the same metric, dates, scale and baseline day.
/// Keep the second measurement inside its matching point so the UI cannot
/// accidentally line up two different days by array position.
#[derive(Serialize, Debug, PartialEq)]
pub struct PeerDot {
    pub value: i64,
    pub delta: i64,
    pub y: f32,
    /// Primary minus peer, in the chart's current display mode.
    pub difference: i64,
}

#[derive(Serialize, Debug, PartialEq)]
pub struct Dot {
    pub date: Day,
    pub value: i64,
    pub delta: i64,
    pub x: f32,
    pub y: f32,
    pub gap: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub peer: Option<PeerDot>,
}
#[derive(Serialize, Debug, Default, PartialEq)]
pub struct Trend {
    pub points: Vec<Dot>,
    pub min: i64,
    pub max: i64,
    pub zero: Option<f32>,
    pub index: usize,
}

fn window(end: Day, all: bool) -> std::ops::RangeInclusive<Day> {
    let start = if all {
        Day::MIN
    } else {
        // The detail plot includes its D-30 baseline, unlike the board.
        end.checked_sub_days(Days::new(30)).unwrap_or(Day::MIN)
    };
    start..=end
}

pub fn common_days(a: &Series, b: &Series, end: Day, all: bool) -> usize {
    let (short, long) = if a.len() <= b.len() { (a, b) } else { (b, a) };
    short
        .range(window(end, all))
        .filter(|(day, _)| long.contains_key(day))
        .count()
}

pub fn trend(
    series: &Series,
    end: Day,
    all: bool,
    relative: bool,
    selection: Option<Day>,
) -> Trend {
    aligned_trend(series, None, end, all, relative, selection)
}

/// Use actual observations only. In particular the delayed total displayed on
/// the Originals board is not a second measurement on the following day.
pub fn aligned_trend(
    series: &Series,
    peer: Option<&Series>,
    end: Day,
    all: bool,
    relative: bool,
    selection: Option<Day>,
) -> Trend {
    let rows: Vec<_> = series
        .range(window(end, all))
        .filter_map(|(&date, sample)| {
            let other = match peer {
                Some(s) => Some(s.get(&date)?.0),
                None => None,
            };
            Some((date, sample.0, other))
        })
        .collect();
    let Some(&(first, base, other_base)) = rows.first() else {
        return Trend::default();
    };
    let last = rows.last().unwrap().0;
    let span = (last - first).num_days();
    let relative = relative && span > 0;
    let shown = |v, start| if relative { v - start } else { v };
    let mut min = shown(base, base);
    let mut max = min;
    for &(_, value, other) in &rows {
        let mut include = |n| {
            min = min.min(n);
            max = max.max(n);
        };
        include(shown(value, base));
        if let Some((v, start)) = other.zip(other_base) {
            include(shown(v, start));
        }
    }
    let y = |v: i64| {
        if max == min {
            0.5
        } else {
            (max - v) as f32 / (max - min) as f32
        }
    };
    let mut prev = first;
    let points: Vec<_> = rows
        .into_iter()
        .map(|(date, value, other)| {
            let gap = (date - prev).num_days() > 1;
            prev = date;
            let displayed = shown(value, base);
            let peer = other.zip(other_base).map(|(n, start)| PeerDot {
                value: n,
                delta: n - start,
                y: y(shown(n, start)),
                difference: displayed - shown(n, start),
            });
            Dot {
                date,
                value,
                delta: value - base,
                x: if span == 0 {
                    0.5
                } else {
                    (date - first).num_days() as f32 / span as f32
                },
                y: y(displayed),
                gap,
                peer,
            }
        })
        .collect();
    let index = selection
        .map(|d| points.partition_point(|p| p.date <= d).saturating_sub(1))
        .unwrap_or(points.len() - 1);
    Trend {
        points,
        min,
        max,
        zero: (min <= 0 && max >= 0).then(|| y(0)),
        index,
    }
}
impl Trend {
    pub fn nearest(&self, fraction: f32) -> Option<Day> {
        if !fraction.is_finite() {
            return None;
        }
        self.points
            .iter()
            .min_by(|a, b| (a.x - fraction).abs().total_cmp(&(b.x - fraction).abs()))
            .map(|p| p.date)
    }
}

/// For live aggregates, collect only streams in the actual trailing time interval.
/// A partial duration is a lower bound. No observed duration means no duration row.
pub fn aggregate(history: &Activity, days: u32) -> BTreeMap<String, (i64, Option<i64>, usize)> {
    let mut result = BTreeMap::new();
    let mut ids = HashSet::new();
    let start = history.at - i64::from(days) * DAY;
    for s in history
        .events
        .iter()
        .filter(|s| s.start >= start && s.start <= history.at)
    {
        if !ids.insert(&s.video) {
            continue;
        }
        let (count, time, unknown) = result.entry(s.id.clone()).or_insert((0, None, 0));
        *count += 1;
        if let Some(seconds) = s.duration.filter(|d| *d > 0) {
            *time = Some(time.unwrap_or(0) + i64::from(seconds))
        } else {
            *unknown += 1
        }
    }
    result
}

// en-US localeCompare over the valid ASCII alphabet of YouTube IDs.
fn compare_id(a: &str, b: &str) -> std::cmp::Ordering {
    let key = |v: u8| match v {
        b'_' => 0,
        b'-' => 1,
        byte => byte.to_ascii_lowercase(),
    };
    a.bytes()
        .map(key)
        .cmp(b.bytes().map(key))
        .then_with(|| b.cmp(a))
}
