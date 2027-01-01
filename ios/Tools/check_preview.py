#!/usr/bin/env python3
"""Read Swift palette values and unmodified preview_checks.py screenshots.

Run without arguments for the palette only. Pass a screenshot directory after
running appearance (from light mode) and scroll on the same engine. No capture
is modified. This supplements the widget bounds and interactions in Playwright.
"""
import argparse
from pathlib import Path
import re
from statistics import median


def check(condition, reason):
    if not condition:
        raise ValueError(reason)


def rgb(color):
    return tuple(int(color[index:index + 2], 16) for index in (0, 2, 4))


def luminance(color):
    values = (component / 255 for component in color)
    red, green, blue = (
        v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values
    )
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue


def contrast(foreground, background):
    low, high = sorted([luminance(foreground), luminance(background)])
    return (high + 0.05) / (low + 0.05)


def palette():
    path = Path(__file__).resolve().parents[1] / "VTuber/Design/Style.swift"
    source = path.read_text(encoding="utf-8")
    tokens = {name: (rgb(dark), rgb(light)) for name, dark, light in re.findall(
        r'var (\w+): Color \{ Color\(hex: dark \? "([0-9A-F]{6})" : "([0-9A-F]{6})"\)', source
    )}
    ink = re.search(r'musicInk: Color \{ dark \? music : Color\(hex: "([0-9A-F]{6})"', source)
    check(ink and tokens.keys() >= {"now", "music", "secondary", "paper", "canvas"}, "Check palette names")
    for i, scheme in enumerate(("dark", "light")):
        samples = {}
        for surface in ("paper", "canvas"):
            background = tokens[surface][i]
            for foreground in ("now", "music", "secondary"):
                samples[(foreground, surface)] = contrast(tokens[foreground][i], background)
            for alpha in (0.10, 0.12):
                for channel in ("now", "music"):
                    tint = tokens[channel][i]
                    tinted = tuple(round(a * (1 - alpha) + b * alpha)
                                   for a, b in zip(background, tint))
                    text = rgb(ink[1]) if channel == "music" and scheme == "light" else tint
                    samples[(channel + "Ink", surface, alpha)] = contrast(text, tinted)
        worst = min(samples, key=samples.get)
        print(scheme, len(samples), "pairs, minimum", round(samples[worst], 2), worst)
        check(samples[worst] >= 4.5, f"Insufficient text contrast for {scheme} {worst}")


    # MusicSpotlight uses two stops from each artwork palette. The bright
    # third stop belongs solely to the decorative square, outside the text.
    cards = (path.parent / "ProgramCard.swift").read_text(encoding="utf-8")
    region = cards.split("if item.kind.isMusic {", 1)[1].split("} else", 1)[0]
    stops = re.findall(r'\["([0-9A-F]{6})","([0-9A-F]{6})","[0-9A-F]{6}"\]', region)
    alpha = re.search(r'foregroundStyle\(Color.white.opacity\(([0-9.]+)\)\)',
                      cards.split("struct MusicSpotlight:", 1)[1])
    check(stops and alpha and "colors: [colors[1], colors[0]]" in cards, "Check MusicSpotlight colors")
    samples = {}
    for pair in stops:
        for color in pair:
            surface = rgb(color)
            for opacity in (1.0, float(alpha[1])):
                text = tuple(round(255 * opacity + value * (1 - opacity)) for value in surface)
                samples[color, opacity] = contrast(text, surface)
    badge = re.search(r'item.kind == .live \? Color\(hex: "([0-9A-F]{6})"\)', cards)
    check(badge and "Color.black.opacity(0.78)" in cards, "Check broadcast badge")
    samples[badge[1], 1.0] = contrast((255, 255, 255), rgb(badge[1]))
    # Worst case for a dark translucent badge is a completely white image.
    samples["black badge", 0.78] = contrast((255, 255, 255), (round(255 * 0.22),) * 3)
    worst = min(samples, key=samples.get)
    print("spotlight endpoints and badges", len(samples), "pairs, minimum", round(samples[worst], 2), worst)
    check(samples[worst] >= 4.5, f"Insufficient recommendation or badge contrast for {worst}")


def frames(directory):
    from PIL import Image, ImageChops

    def load(name):
        with Image.open(directory / (name + ".png")) as image:
            check(image.format == "PNG", f"Expected a PNG capture of {name}")
            return image.convert("RGB")

    # The rounded corners of the outer phone frame do not belong to the app.
    # Take a median along each line so individual icons do not drive the test.
    size = None
    for name in ("phone-top", "phone-night", "music-night", "selection-night", "selection-day", "phone-day"):
        image = load(name)
        width, height = image.size
        size = size or image.size
        check(image.size == size and min(size) >= 300, f"Unexpected frame for {name}")
        edges = [median(luminance(image.getpixel((x, y))) for y in range(9, height - 9))
                 for x in (2, width - 3)]
        edges += [median(luminance(image.getpixel((x, y))) for x in range(9, width - 9))
                  for y in (2, height - 3)]
        print(name, size, "edge luminance", *(round(v, 3) for v in edges))
        expected = max(edges) < 0.10 if name.endswith("-night") else min(edges) > 0.70
        check(expected, f"Inspect theme or exposed edge in {name}")

    first = load("scroll-home")
    last = load("scroll-return")
    check(first.size == last.size, "Viewport size changed during a detail visit")
    delta = ImageChops.difference(first, last)
    print("Scroll return, changed pixel bounds", delta.getbbox())
    check(delta.getbbox() is None, "Inspect the position and state after closing a detail")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("captures", nargs="*", type=Path, help="Flat capture directories. Requires Pillow.")
    options = parser.parse_args()
    palette()
    for folder in options.captures:
        frames(folder)
