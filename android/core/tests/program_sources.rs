//! Optional public-metadata checks. No API key and no audio or video requests.
use std::{collections::BTreeMap, env, fs, path::Path};
use vtuber::{
    guide::{Bulletin, Program, Section},
    sources::{
        programs::{self, *},
        transport::{Http, Transport},
        Problem, Result,
    },
};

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
#[ignore = "requires the dated public responses in GUIDE_SOURCES, not included in the APK"]
fn replay_nine_sources() {
    let official = Bulletin::bundled();
    let sources = env::var("GUIDE_SOURCES").unwrap();
    let offline = Files(Path::new(&sources));
    let mut captured = Bulletin::default();
    let at = official.schedule_at;
    for section in [Section::Live, Section::Clip, Section::Release] {
        let rows = programs::fetch(&offline, section, at, &|| true).unwrap();
        captured.replace(section, rows, at);
    }
    for (section, count) in [(Section::Mv, 14), (Section::Karaoke, 24)] {
        let rows = programs::fetch(&offline, section, at, &|| true).unwrap();
        println!("{section:?} matched {} cards", rows.len());
        assert_eq!(rows.len(), count);
        assert!(rows.iter().all(Program::valid));
    }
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
    let client = Http::default();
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
        assert!(!items.is_empty());
        assert!(items.iter().all(Program::valid));
        assert!(titled > 0);
        if section == Section::Clip {
            assert!(items.iter().all(|v| v.origin != v.key));
        }
    }
}
