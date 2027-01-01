#!/usr/bin/env python3
"""Prepare the separate SwiftUI replay of archived public metadata.

Accept only six UTF-8 extracts saved for the 2026-12-29 regression check.
No downloads, cookies, JavaScript execution or writes to the application.
Keep generated files private and outside the checkout.
"""
import argparse
from base64 import b64encode
from pathlib import Path
from shutil import copyfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("fields", type=Path, help="Directory of static public metadata extracts")
    parser.add_argument("target", type=Path, help="New directory for one isolated SwiftUI target")
    args = parser.parse_args()
    ios = Path(__file__).resolve().parents[1]
    app = ios / "VTuber"
    target = args.target.resolve()
    if target == ios.parent or ios.parent in target.parents:
        parser.error("Use a fresh destination outside the repository")

    fields = ["channel.txt", "videos.txt", "audience.json", "profile.txt", "songs1.txt", "songs2.txt"]
    source = ["import Foundation", "enum Excerpts {"]
    for name in fields:
        path = args.fields / name
        if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size <= 2 * 1024 * 1024:
            parser.error(f"Expected a nonempty static extract no larger than 2 MiB: {name}")
        data = path.read_bytes()
        data.decode("utf-8")
        # Base64 makes HTML and arbitrary text data, never Swift source.
        encoded = b64encode(data).decode("ascii")
        source.append(f'    static let {path.stem} = String(decoding: '
                      f'Data(base64Encoded: "{encoded}") ?? Data(), as: UTF8.self)')
    source.append("}")

    files = sorted((app / "Core").glob("*.swift")) + sorted((app / "Network").glob("*.swift"))
    files.append(ios / "Tools" / "PublicCheckApp.swift")
    if len({f.name for f in files}) != len(files) or any(f.name == "Excerpts.swift" for f in files):
        parser.error("Swift filenames must be unique in the isolated target")
    target.mkdir(mode=0o700, exist_ok=False)
    for path in files:
        copyfile(path, target / path.name)
    (target / "Excerpts.swift").write_text("\n".join(source) + "\n", encoding="utf-8")
    print(f"Prepared {len(files)} Swift sources and six public inputs in a private test target")


if __name__ == "__main__":
    main()
