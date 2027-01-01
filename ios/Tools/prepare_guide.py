#!/usr/bin/env python3
"""Prepare an isolated SwiftUI test of the dated public metadata responses.

Select the original calendar anchors and exact matching title tags, plus the
three unmodified RSS feeds and both music discovery sections. The copied target includes no media or scripts.
All generated material stays outside the repository.
"""
import argparse
from base64 import b64encode
from pathlib import Path
import re
from shutil import copyfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path)
    parser.add_argument("target", type=Path)
    parser.add_argument("--latest", action="store_true",
                        help="Replay the Jan 1 observation instead of the Dec 29 baseline")
    args = parser.parse_args()
    ios = Path(__file__).resolve().parents[1]
    app = ios / "VTuber"
    target = args.target.resolve()
    if target == ios.parent or ios.parent in target.parents:
        parser.error("Prepare the target outside the project")

    def read(name):
        path = args.sources / name
        if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size < 8 * 1024 * 1024:
            parser.error("Expected a static public metadata response for " + name)
        return path.read_text(encoding="utf-8")

    schedule = read("site1.html")
    anchors = re.findall(r'<a href="https://www\.youtube\.com/watch\?v=[\w-]{11}"[^>]*>.*?</a>', schedule, re.S)
    ids = set(re.findall(r"watch\?v=([\w-]{11})", "\n".join(anchors)))
    if not anchors or "schedule-card" not in schedule:
        parser.error("No calendar anchors")
    # Preserve the original table container marker and publisher tags.
    extracts = {}
    marker = re.search(r'<div[^>]*schedule-card[^>]*>', schedule)[0]
    extracts["schedule"] = marker + "\n".join(anchors) + "</div>"
    for key, filename in [("current", "vstats-realtime.html"), ("next", "vstats-upcoming.html"),
                          ("recent", "vstats.html")]:
        tags = re.finditer(r'<a href="/video/([\w-]{11})"[^>]*title="[^"]*"[^>]*>', read(filename))
        extracts[key] = "\n".join(m[0] for m in tags if m[1] in ids)
    for key, filename in [("clips", "stream2"), ("moreClips", "stream8"), ("releases", "stream4")]:
        extracts[key] = read(filename)
    for key, filename in [("videos", "chart-new.html"), ("singing", "chart-singing.html")]:
        page = read(filename)
        extracts[key] = re.search(r'<link[^>]+rel="canonical"[^>]+>', page)[0] + re.search(r'<main.*?</main>', page, re.S)[0]
    source = ["import Foundation", "enum PublicInputs {", f"    static let latest = {str(args.latest).lower()}"]
    for name, text in extracts.items():
        if not text:
            parser.error("Empty response for " + name)
        encoded = b64encode(text.encode("utf-8")).decode("ascii")
        source.append(f'    static let {name}: [String] = [')
        # Individually valid base64 blocks with room to yield to the UI.
        for i in range(0, len(encoded), 16_384):
            source.append(f'        "{encoded[i:i+16_384]}",')
        source.append("    ]")
        print(name, len(text.encode("utf-8")), "bytes")
    source.append("}")
    files = sorted((app / "Core").glob("*.swift")) + sorted((app / "Network").glob("*.swift"))
    files.append(ios / "Tools" / "GuideCheckApp.swift")
    target.mkdir(mode=0o700, exist_ok=False)
    for path in files:
        copyfile(path, target / path.name)
    (target / "PublicInputs.swift").write_text("\n".join(source) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
