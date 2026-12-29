#!/usr/bin/env python3
"""Compare the two public, offline guides without running or installing either app."""

import argparse
from collections import Counter
from hashlib import sha256
from pathlib import Path
import re


def payload(source, name):
    """Read one exact raw Swift string. Preserve the final newline of the PSV file."""
    marker = f'static let {name} = #"""\n'
    if source.count(marker) != 1:
        raise ValueError(f"Expected one Swift declaration for {name}")
    body, end, _ = source.partition(marker)[2].partition('\n"""#')
    if not end:
        raise ValueError(f"Unterminated raw string for {name}")
    return body + "\n"


def rows(text, width, label):
    for index, line in enumerate(text.splitlines(), 1):
        fields = line.split("|")
        if len(fields) != width:
            raise ValueError(f"{label} row {index} has {len(fields)} fields, expected {width}")
        yield fields


def compare(data):
    core = Path(__file__).resolve().parents[1] / "VTuber" / "Core"
    seed = (core / "FeedSeed.swift").read_bytes().decode("utf-8")
    snapshot = (core / "Snapshot.swift").read_bytes().decode("utf-8")
    collected = re.search(r"static let collected: Int64 = (\d+)\n", seed)
    if not collected:
        raise ValueError("Missing guide collection time")
    aliases = payload(seed, "aliases")
    programs = payload(seed, "rows")
    works = payload(snapshot, "songs")
    for label, text in (("aliases", aliases), ("programs", collected[1] + "\n" + programs), ("works", works)):
        path = data / f"home-{label}.psv"
        expected = text.encode("utf-8")
        actual = path.read_bytes()
        if actual != expected:
            offset = next((i for i, (a, b) in enumerate(zip(expected, actual)) if a != b),
                          min(len(expected), len(actual)))
            line = expected[:offset].count(b"\n") + 1
            raise ValueError(f"{path.name} differs at byte {offset}, line {line}")
        print(sha256(actual).hexdigest(), path.name)

    people = list(rows(payload(snapshot, "people"), 8, "Artist"))
    channels = {person[0] for person in people}
    index = [line.split("\t") for line in (data / "hololive.tsv").read_text().splitlines()[1:]]
    # iOS can use a Scripting accent override. Every identity field must agree.
    if (len(people) != len(channels) or len(people) != len(index)
            or any(len(b) != 8 or a[:6] + a[7:] != b[:6] + b[7:] for a, b in zip(people, index))):
        raise ValueError("Inconsistent channel identity across the two guides")
    names = {name.lower(): row[0] for row in people for name in row[1:3] if name}
    for alias, channel in rows(aliases, 2, "Alias"):
        if not alias or channel not in channels or names.get(alias.lower(), channel) != channel:
            raise ValueError(f"Unresolved alias {alias!r}")
        names[alias.lower()] = channel
    print("Matching artist identities:", len(channels))

    seen = set()
    kinds = Counter()
    sources = 0
    for kind, key, _, artists, byline, title, translator, article, original, _ in rows(programs, 10, "Program"):
        if not title or not key or key in seen or (artists and not set(artists.split(",")) <= channels):
            raise ValueError(f"Invalid program title, artist or duplicate ID for {key}")
        resolved = dict.fromkeys(names[n.lower()] for n in byline.split("、") if n.lower() in names)
        if artists != ",".join(resolved):
            raise ValueError(f"Missing or misordered creator links for {key}")
        seen.add(key)
        kinds[kind] += 1
        if kind == "clip":
            if not (translator and article.isdecimal()) or original == key:
                raise ValueError(f"Check clip attribution for {key}")
            sources += bool(original)

    videos = {}
    credits = Counter()
    artist_videos = set()
    for channel, key, kind, day, _, title in rows(works, 6, "Work"):
        if channel not in channels or (channel, key) in artist_videos:
            raise ValueError(f"Invalid or repeated artist credit for {key}")
        if videos.setdefault(key, (kind, day, title)) != (kind, day, title):
            raise ValueError(f"Conflicting category, date or title across credits for {key}")
        artist_videos.add((channel, key))
        credits[key] += 1
    print("Programs:", dict(kinds), "Clips with a source:", sources)
    print("Videos:", dict(Counter(work[0] for work in videos.values())))
    print("Artist credits:", len(artist_videos), "Distinct works:", len(videos),
          "Collaborations:", sum(n > 1 for n in credits.values()))
    print("IDs shared by the schedule, clips or releases and the works:", len(seen.intersection(videos)))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("android_data", type=Path, help="Path to the matching Android branch's android/core/data")
    try:
        compare(parser.parse_args().android_data)
    except (OSError, ValueError) as error:
        parser.error(str(error))
