#!/usr/bin/env python3
"""Package only the shared Xcode project, its app sources and UI test source.

Supply --inputs with a sha256sum manifest captured in VTuber/ immediately
before a preview build to verify exact source correspondence with that build.
This packages source only. It does not build or sign the application.
"""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import xml.etree.ElementTree as ET
import zipfile

root = Path(__file__).resolve().parents[1]
app = root / "VTuber"
project = root / "VTuber.xcodeproj"
pbx = project / "project.pbxproj"
scheme = project / "xcshareddata/xcschemes/VTuber.xcscheme"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("output", type=Path)
parser.add_argument("--inputs", type=Path)
args = parser.parse_args()


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def check(test, cause):
    if not test:
        raise ValueError(cause)


swift = sorted(app.rglob("*.swift"))
tests = [root / "UITests/VTuberUITests.swift"]
assets = app / "Assets.xcassets"
icon = assets / "AppIcon.appiconset/AppIcon.png"
privacy = app / "PrivacyInfo.xcprivacy"
catalogues = sorted(assets.rglob("Contents.json"))
files = sorted(swift + tests + [pbx, scheme, icon, privacy] + catalogues)
for path in files:
    check(path.is_file() and path.resolve() == path, path)
    check(not any(p.startswith(".") for p in path.relative_to(root).parts), path)
for path in catalogues:
    json.loads(path.read_bytes())
plistlib.loads(privacy.read_bytes())
targets = {tag.get("BlueprintName") for tag in ET.parse(scheme).iter("BuildableReference")}
check(targets == {"VTuber", "VTuberUITests"}, targets)
project_text = pbx.read_text()
for path in swift + tests + [assets, privacy]:
    check("path = " + path.name + ";" in project_text, "No Xcode reference for " + path.name)
check(sum(line.strip() == "@main" for path in swift for line in path.read_text().splitlines()) == 1,
      "Expected exactly one @main")

if args.inputs:
    captured = {}
    for line in args.inputs.read_text().splitlines():
        sha, path = line.split(maxsplit=1)
        captured[Path(path)] = sha
    actual = {path.relative_to(app): digest(path) for path in swift}
    check(captured == actual, "Source files differ from the recorded preview inputs")
    print(f"{len(actual)} Swift source hashes match the preview build")

names = {f"VTuber-Now-Music/{p.relative_to(root).as_posix()}": p for p in files}
with zipfile.ZipFile(args.output, "x") as archive:
    for name, path in names.items():
        info = zipfile.ZipInfo(name)
        info.create_system = 3
        info.external_attr = 0o100644 << 16
        archive.writestr(info, path.read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
with zipfile.ZipFile(args.output) as archive:
    check(archive.testzip() is None and sorted(names) == sorted(archive.namelist()), "ZIP integrity error")
    for name, path in names.items():
        check(archive.read(name) == path.read_bytes(), name)
print(f"Verified {len(names)} files in the Xcode source ZIP")
print(digest(args.output), args.output.name)
