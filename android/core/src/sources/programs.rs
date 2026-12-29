//! Public schedule, translated clips and publisher announcements. No request
//! is ever made to an element, script, iframe or URL discovered in markup.
use super::{css, holo, transport::Transport, Problem, Result};
use crate::{
    guide::{code, cover_path, resolve, Program, Section},
    model::{video, DAY},
};
use chrono::DateTime;
use regex::Regex;
use scraper::Html;
use std::collections::{BTreeMap, BTreeSet, HashSet};
use std::sync::LazyLock;

pub const CALENDAR: &str = "https://schedule.hololive.tv/lives/hololive";
pub const CURRENT: &str = "https://www.vstats.jp/realtime";
pub const NEXT: &str = "https://www.vstats.jp/upcoming";
pub const PREVIOUS: &str = "https://www.vstats.jp/leaderboard/today";
pub const CLIPS: &str = "https://holo-clips.com/feed/";
pub const MORE: &str = "https://holo-clips.com/feed/?paged=2";
pub const RELEASES: &str = "https://hololive.hololivepro.com/en/music/feed/";
pub const VIDEOS: &str = "https://vtuber.lunaety.com/new/";
pub const SINGING: &str = "https://vtuber.lunaety.com/singing/";
pub const ENDPOINTS: [&str; 9] = [
    CALENDAR, CURRENT, NEXT, PREVIOUS, CLIPS, MORE, RELEASES, VIDEOS, SINGING,
];

pub fn calendar(body: &str, now: i64) -> Result<Vec<Program>> {
    if !body.contains("schedule-card") {
        return Err(Problem::Format);
    }
    let list: Vec<_> = holo::broadcast(body, now, true)?
        .into_iter()
        .filter(|v| now.abs_diff(v.start) < (8 * DAY) as u64)
        .take(600)
        .map(|v| Program {
            key: v.video,
            artists: resolve(std::slice::from_ref(&v.artist)),
            byline: v.artist,
            stamp: Some(v.start),
            kind: if v.live {
                Section::Live
            } else if v.start > now {
                Section::Planned
            } else {
                Section::Archive
            },
            ..Default::default()
        })
        .filter(Program::valid)
        .collect();
    if list.is_empty() {
        return Err(Problem::Format);
    }
    Ok(list)
}

pub fn fill_titles(rows: &mut [Program], html: &str) {
    // Request only public video titles and join by the exact 11-byte ID.
    let page = Html::parse_document(html);
    let titles: BTreeMap<_, _> = page
        .select(&css("a[title][href]"))
        .filter_map(|a| {
            let key = a.attr("href")?.strip_prefix("/video/")?;
            if !video(key) {
                return None;
            }
            let title = a.attr("title")?.trim();
            (!title.is_empty() && title.chars().count() <= 400).then_some((key, title))
        })
        .collect();
    for row in rows {
        if let Some(v) = titles.get(row.key.as_str()) {
            row.title = v.split_whitespace().collect::<Vec<_>>().join(" ");
        }
    }
}

fn plain(text: &str) -> String {
    let s = text.trim();
    let s = s
        .strip_prefix("<![CDATA[")
        .and_then(|v| v.strip_suffix("]]>"))
        .unwrap_or(s);
    Html::parse_fragment(s)
        .root_element()
        .text()
        .collect::<String>()
        .split_whitespace()
        .collect::<Vec<_>>()
        .join(" ")
}

fn between<'a>(text: &'a str, before: &str, after: &str) -> Option<&'a str> {
    text.split_once(before)?.1.split_once(after).map(|v| v.0)
}

fn source_video(content: &str, key: &str) -> String {
    static YOUTUBE: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(
            r"https://(?:(?:www\.)?youtube\.com/(?:embed/|watch\?v=)|youtu\.be/)([a-zA-Z0-9_-]+)",
        )
        .expect("fixed YouTube pattern")
    });
    if ![
        "元動画",
        "元配信",
        "原直播",
        "原影片",
        "來源",
        "原始直播",
        "元動畫",
        "本篇網址",
    ]
    .iter()
    .any(|v| content.contains(v))
    {
        return String::new();
    }
    let found: BTreeSet<_> = YOUTUBE
        .captures_iter(content)
        .filter_map(|m| m.get(1))
        .map(|m| m.as_str())
        .filter(|s| video(s) && *s != key)
        .collect();
    if found.len() == 1 {
        found.first().unwrap().to_string()
    } else {
        String::new()
    }
}

fn rss_row(body: &str, release: bool, now: i64) -> Option<Program> {
    let title = plain(between(body, "<title>", "</title>")?);
    let url = between(body, "<link>", "</link>")?.trim_end_matches('/');
    let date = DateTime::parse_from_rfc2822(between(body, "<pubDate>", "</pubDate>")?)
        .ok()?
        .timestamp();
    if date > now + 300 {
        return None;
    }
    let mut credits: Vec<_> = body
        .split("<category>")
        .skip(1)
        .filter_map(|s| s.split_once("</category>"))
        .map(|v| plain(v.0))
        .filter(|s| !s.is_empty())
        .collect();
    if credits.is_empty() {
        return None;
    }
    let mut row = Program {
        title,
        stamp: Some(date),
        ..Default::default()
    };
    if release {
        row.kind = Section::Release;
        row.key = url
            .strip_prefix("https://hololive.hololivepro.com/en/music/")?
            .to_string();
        if !code(&row.key) {
            return None;
        }
        row.cover = between(
            body,
            "src=\"https://hololive.hololivepro.com/wp-content/",
            "\"",
        )
        .filter(|v| cover_path(v))
        .unwrap_or_default()
        .to_string();
    } else {
        // The feed's primary media thumbnail identifies the translation.
        // Never select the embedded source stream as the translated video.
        row.kind = Section::Clip;
        row.article = url
            .strip_prefix("https://holo-clips.com/archives/")?
            .to_string();
        row.credit = credits.remove(0);
        let thumb = between(
            body,
            "<media:content url=\"https://img.youtube.com/vi/",
            "\"",
        )?;
        let (key, file) = thumb.split_once('/')?;
        if !video(key) || !file.ends_with(".jpg") || file.contains('/') {
            return None;
        }
        row.key = key.to_string();
        let content = between(body, "<content:encoded>", "</content:encoded>").unwrap_or_default();
        row.origin = source_video(content, key);
    }
    row.artists = resolve(&credits);
    row.byline = if credits.is_empty() {
        "Hololive".to_string()
    } else {
        credits.join("、")
    };
    row.valid().then_some(row)
}

pub fn rss(text: &str, source: &str, now: i64) -> Result<Vec<Program>> {
    if ![CLIPS, MORE, RELEASES].contains(&source)
        || !text.contains(&format!("<atom:link href=\"{source}\""))
        || !text.contains("</channel>")
        || !text.contains("</rss>")
    {
        return Err(Problem::Format);
    }
    let mut seen = HashSet::new();
    let mut rows: Vec<_> = text
        .split("<item>")
        .skip(1)
        .take(100)
        .filter_map(|v| v.split_once("</item>"))
        .filter_map(|(v, _)| rss_row(v, source == RELEASES, now))
        .filter(|p| seen.insert(p.id()))
        .collect();
    if rows.is_empty() {
        return Err(Problem::Format);
    }
    rows.sort_by_key(|v| (std::cmp::Reverse(v.stamp), v.key.clone()));
    Ok(rows)
}

pub fn fetch(
    client: &dyn Transport,
    section: Section,
    now: i64,
    active: &dyn Fn() -> bool,
) -> Result<Vec<Program>> {
    match section {
        Section::Live => {
            let mut rows = calendar(&client.get(CALENDAR)?, now)?;
            for (kind, url) in [
                (Section::Live, CURRENT),
                (Section::Planned, NEXT),
                (Section::Archive, PREVIOUS),
            ] {
                if !active() {
                    return Err(Problem::Partial);
                }
                if !rows.iter().any(|v| v.kind == kind) {
                    continue;
                }
                match client.get(url) {
                    Ok(page) => fill_titles(&mut rows, &page),
                    Err(Problem::Refused | Problem::Limited(_) | Problem::Offline) => break,
                    _ => {}
                }
            }
            Ok(rows)
        }
        Section::Clip => {
            let mut rows = rss(&client.get(CLIPS)?, CLIPS, now)?;
            if active() {
                if let Ok(extra) = client.get(MORE).and_then(|page| rss(&page, MORE, now)) {
                    let mut seen: BTreeSet<_> = rows.iter().map(Program::id).collect();
                    rows.extend(extra.into_iter().filter(|p| seen.insert(p.id())));
                }
            }
            Ok(rows)
        }
        Section::Release => rss(&client.get(RELEASES)?, RELEASES, now),
        Section::Mv | Section::Karaoke => {
            let url = if section == Section::Mv {
                VIDEOS
            } else {
                SINGING
            };
            super::chart::discoveries(&client.get(url)?, section, crate::model::today(now))
        }
        _ => Err(Problem::Refused),
    }
}
