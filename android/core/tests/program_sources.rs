//! Optional public-metadata checks. No API key and no audio or video requests.
use std::{
    collections::{BTreeMap, BTreeSet},
    env, fs,
    path::Path,
    sync::Mutex,
};
use vtuber::{
    guide::{Bulletin, Program, Section},
    sources::{
        programs::{self, *},
        transport::{Http, Transport},
        Problem, Result,
    },
};

// Some title lookups are optional. A populated calendar alone doesn't prove
// that all three public title pages were available.
struct Checked<T> {
    inner: T,
    received: Mutex<BTreeSet<String>>,
}

impl<T> Checked<T> {
    fn new(inner: T) -> Self {
        Self {
            inner,
            received: Mutex::default(),
        }
    }

    fn report(&self) -> usize {
        let seen = self.received.lock().unwrap();
        println!("Metadata responses: {} / {}", seen.len(), ENDPOINTS.len());
        for url in ENDPOINTS {
            if !seen.contains(url) {
                println!("No response used: {url}");
            }
        }
        seen.len()
    }
}

impl<T: Transport> Transport for Checked<T> {
    fn request(&self, url: &str, key: Option<&str>, body: Option<&str>) -> Result<String> {
        assert!(ENDPOINTS.contains(&url) && key.is_none() && body.is_none());
        let text = self.inner.get(url)?;
        assert!(self.received.lock().unwrap().insert(url.to_owned()));
        Ok(text)
    }
}

fn check_items(section: Section, items: &[Program]) {
    assert!(!items.is_empty());
    assert!(items.iter().all(Program::valid));
    let unique: BTreeSet<_> = items.iter().map(Program::id).collect();
    assert_eq!(unique.len(), items.len(), "Duplicate {section:?} cards");
    if section == Section::Live {
        for kind in [Section::Live, Section::Planned, Section::Archive] {
            let rows = items.iter().filter(|v| v.kind == kind);
            let total = rows.clone().count();
            let named = rows.filter(|v| !v.title.trim().is_empty()).count();
            println!("Titles {kind:?}: {named} / {total}");
        }
    }
}

struct Files<'a>(&'a Path);
impl Transport for Files<'_> {
    fn request(&self, url: &str, key: Option<&str>, body: Option<&str>) -> Result<String> {
        assert!(key.is_none() && body.is_none());
        let name = match url {
            CALENDAR => "site1.html",
            CURRENT => "vstats-realtime.html",
            NEXT => "vstats-upcoming.html",
            PREVIOUS => "vstats.html",
            CLIPS => "stream2",
            MORE => "stream8",
            RELEASES => "stream4",
            VIDEOS => "chart-new.html",
            SINGING => "chart-singing.html",
            _ => panic!("Unexpected endpoint"),
        };
        fs::read_to_string(self.0.join(name)).map_err(|_| Problem::Offline)
    }
}

#[test]
fn partial_titles_keep_the_show_and_only_reuse_exact_video_matches() {
    // Three shows by the same artist. The optional title service stops
    // responding after the first page. Never borrow a neighbouring title.
    struct PartialTitles;
    impl Transport for PartialTitles {
        fn request(&self, url: &str, _: Option<&str>, _: Option<&str>) -> Result<String> {
            match url {
                CALENDAR => Ok(r#"<div class="schedule-card">
                    <a href="https://www.youtube.com/watch?v=abcdefghijk">
                      <span data-start-time="2026-12-29T14:01:13Z">LIVE</span>
                      <div class="name">ときのそら</div></a>
                    <a href="https://www.youtube.com/watch?v=01234567890">
                      <span data-start-time="2026-12-29T16:00:00Z"></span>
                      <div class="name">ときのそら</div></a>
                    <a href="https://www.youtube.com/watch?v=ZXCVBNMasdf">
                      <span data-start-time="2026-12-29T10:00:00Z"></span>
                      <div class="name">ときのそら</div></a></div>"#
                    .into()),
                CURRENT => Ok(r#"<a href="/video/abcdefghijk" title="Current stream"></a>
                    <a href="/video/differentID" title="Different show"></a>"#
                    .into()),
                NEXT => Err(Problem::Offline),
                _ => panic!("Unexpected request after the outage: {url}"),
            }
        }
    }
    let client = Checked::new(PartialTitles);
    let at = 1_798_553_403;
    let rows = programs::fetch(&client, Section::Live, at, &|| true).unwrap();
    check_items(Section::Live, &rows);
    assert_eq!(rows.len(), 3);
    assert_eq!(rows[0].title, "Current stream");
    assert!(rows[1..].iter().all(|p| p.title.is_empty()));

    let mut feed = Bulletin::default();
    feed.replace(Section::Live, rows.clone(), at);
    assert_eq!(feed.schedule.len(), 2);
    assert_eq!(feed.schedule[1].kind, Section::Planned);
    assert!(feed.schedule[1].title.is_empty());
    feed.schedule[1].title = "Cached announcement".into();
    let mut previous = rows[0].clone();
    previous.kind = Section::Archive;
    previous.key = "olderClipID".into();
    previous.title = "Older archive".into();
    feed.schedule.push(previous.clone());

    feed.replace(Section::Live, rows, at + 60);
    assert_eq!(feed.schedule.len(), 3);
    assert_eq!(feed.schedule[1].key, "01234567890");
    assert_eq!(feed.schedule[1].title, "Cached announcement");
    assert_eq!(feed.schedule[2], previous);
}

#[test]
#[ignore = "requires the dated public responses in GUIDE_SOURCES, not included in the APK"]
fn replay_nine_sources() {
    let official = Bulletin::bundled();
    let sources = env::var("GUIDE_SOURCES").unwrap();
    let offline = Checked::new(Files(Path::new(&sources)));
    let mut captured = Bulletin::default();
    let at = official.schedule_at;
    for section in [Section::Live, Section::Clip, Section::Release] {
        let rows = programs::fetch(&offline, section, at, &|| true).unwrap();
        check_items(section, &rows);
        captured.replace(section, rows, at);
    }
    for (section, count) in [(Section::Mv, 14), (Section::Karaoke, 24)] {
        let rows = programs::fetch(&offline, section, at, &|| true).unwrap();
        println!("{section:?} matched {} cards", rows.len());
        assert_eq!(rows.len(), count);
        check_items(section, &rows);
    }
    assert_eq!(offline.report(), ENDPOINTS.len());
    let records = |b: Bulletin| -> BTreeMap<String, Program> {
        b.schedule
            .into_iter()
            .chain(b.clips)
            .chain(b.releases)
            .map(|mut v| {
                // PSV escapes ASCII pipe for readability.
                v.title = v.title.replace('|', "｜");
                v.credit = v.credit.replace('|', "｜");
                v.byline = v.byline.replace('|', "｜");
                (v.id(), v)
            })
            .collect()
    };
    let captured = records(captured);
    let bundled = records(official);
    let difference: Vec<_> = bundled
        .iter()
        .filter(|(id, v)| captured.get(*id) != Some(*v))
        .map(|(id, _)| id)
        .collect();
    for key in &difference {
        println!(
            "Mismatch for {key} {:?} {:?}",
            captured.get(*key),
            bundled.get(*key)
        );
    }
    println!(
        "Parsed {} programs, {} in the distributed snapshot, {} mismatches",
        captured.len(),
        bundled.len(),
        difference.len()
    );
    assert_eq!(captured.len(), bundled.len());
    assert!(difference.is_empty());
}

#[test]
#[ignore = "requires live public schedule and feeds"]
fn fetch_nine_sources() {
    let client = Checked::new(Http::default());
    let at = chrono::Utc::now().timestamp();
    for section in [
        Section::Live,
        Section::Clip,
        Section::Release,
        Section::Mv,
        Section::Karaoke,
    ] {
        let items = programs::fetch(&client, section, at, &|| true).unwrap();
        let titled = items.iter().filter(|v| !v.title.is_empty()).count();
        let clips = items.iter().filter(|v| !v.origin.is_empty()).count();
        println!(
            "{section:?}: {} items, {titled} titles, {clips} verified source links",
            items.len()
        );
        check_items(section, &items);
        assert!(titled > 0);
        if section == Section::Clip {
            assert!(items.iter().all(|v| v.origin != v.key));
        }
    }
    // The live schedule may have no shows in a given section. Its title
    // page is then skipped, unlike the known replay above.
    client.report();
}
