#!/usr/bin/env python3
"""Exercise a running Codex Cloud SwiftUI viewer on loopback using visible controls.

These dated checks use the app's public 2026-12-29 snapshot. They never inject
data, modify the viewer, open destination links or access an external account.
Repeat --flow to share a browser process. Each flow opens a fresh context.
Screenshots contain the app frame unless the viewer itself is under test.
"""
import argparse
from pathlib import Path
import re
import time
import traceback
from playwright.sync_api import sync_playwright, Error as BrowserError


class Preview:
    def __init__(self, browser, args, mobile=False):
        self.out = args.output
        self.use_touch = mobile or args.flow in (
            "touch", "phone", "clips", "shelves", "discover", "mini", "carry", "early", "typing", "journey"
        )
        size = tuple(map(int, args.phone_size.split("x"))) if self.use_touch else (770, 1000)
        self.page = browser.new_page(viewport=dict(zip(("width", "height"), size)),
                                     has_touch=self.use_touch, is_mobile=self.use_touch,
                                     color_scheme=args.scheme)
        self.page.set_default_timeout(12000)
        self.page.goto(f"http://127.0.0.1:{args.port}/")
        if args.settle:
            print("Waiting before first inspection", args.settle, "seconds", flush=True)
            self.wait(args.settle * 1000)
        if args.flow != "startup":
            self.ready(first_only=args.flow == "early")

    def ready(self, first_only=False):
        self.page.wait_for_selector("iframe")
        start = time.monotonic()
        limit = start + 45
        stage = None
        while time.monotonic() < limit:
            frame = self.page.frames[-1]
            try:
                body = frame.locator("body").inner_text(timeout=2000)
                if "stopped responding" in body or "Could not open" in body:
                    raise AssertionError(body[:180])
                stages = [("往期节目", "full page"), ("中文烤肉", "clips"), ("ときのそら", "lead"),
                          ("首页", "navigation"), ("正在读取", "programs")]
                current = next((name for word, name in stages if word in body), None)
                if current and current != stage:
                    print(f"Visible {current} at {time.monotonic() - start:.1f}s", flush=True)
                    stage = current
                if (first_only or current == "full page") and "ときのそら" in body:
                    self.app = frame
                    self.viewer = self.page.frames[1]
                    self.button("查看采集时在播", False).wait_for()
                    if first_only:
                        return
                    self.button("打开Now排行").wait_for()
                    self.expect("2026-12-29 22:10", "索菲婭", "直播预告", "往期节目", "THEY SAID")
                    self.wait(780)
                    if "入榜" in self.text():
                        raise AssertionError("Rankings should require an explicit action")
                    return
            except BrowserError:
                pass  # The viewer replaces its app frame during restart.
            self.wait(180)
        raise AssertionError("No program home after 45 seconds")

    def reload(self):
        self.page.frames[1].get_by_role("button", name="Reload app", exact=True).click()
        self.wait(1600)
        self.ready()

    def wait(self, ms=670):
        self.page.wait_for_timeout(ms)

    def text(self):
        return " ".join(self.app.locator("body").inner_text().split())

    def expect(self, *words):
        until = time.monotonic() + 9
        while True:
            content = self.text()
            # Read the finished page, including deferred cards and chart rows.
            pending = any(label in content for label in
                          ("正在绘制趋势", "正在整理作品", "正在整理榜单", "正在载入节目", "正在载入官方入口"))
            if not pending and all(word in content for word in words):
                print("✓", *words, flush=True)
                return content
            if time.monotonic() > until:
                raise AssertionError(f"Missing {words} in {content[:260]}")
            self.wait(180)

    def button(self, label, exact=True):
        return self.app.get_by_role("button", name=label, exact=exact).first

    def tap(self, label, exact=True, pause=720):
        button = self.button(label, exact)
        if self.use_touch:
            button.tap()
        else:
            button.click()
        self.wait(pause)

    def capture(self, name, viewer=False):
        if self.out is None:
            return
        self.out.mkdir(parents=True, exist_ok=True)
        box = None if viewer else self.app.frame_element().bounding_box()
        if not viewer and not box:
            raise AssertionError("No visible SwiftUI app frame")
        self.page.screenshot(path=self.out / (name + ".png"), clip=box)

    def rank(self, tab):
        self.tap("打开" + tab + "排行", pause=1000)
        self.button("第 1 名", False).wait_for()
        self.expect("· UTC")

    def early(self):
        """Open the lead as soon as it appears, without waiting for the later sections."""
        self.tap("查看采集时在播", False, pause=0)
        self.button("收藏到稍后看").wait_for()
        self.tap("收藏到稍后看", pause=0)
        self.expect("已收藏", "CK6R7mxtX7w")
        self.button("关注ときのそら").wait_for()
        self.tap("关闭")
        self.tap("关注")
        self.tap("稍后看")
        self.expect("夜にまったり")
        self.tap("Now")
        self.expect("索菲婭", "THEY SAID", "直播预告", "往期节目")

    def home(self):
        self.capture("home")
        self.tap("查看采集时在播", False)
        self.expect("ときのそら", "CK6R7mxtX7w", "收藏到稍后看")
        self.capture("program")
        self.tap("收藏到稍后看")
        self.expect("已收藏")
        self.tap("关注ときのそら")
        self.button("取消关注ときのそら").wait_for()
        self.tap("关闭")
        self.tap("关注")
        self.expect("ときのそら", "关注动态")
        self.tap("稍后看")
        self.expect("夜にまったり")
        self.capture("watch-later")
        self.reload()
        self.tap("查看采集时在播", False)
        self.expect("CK6R7mxtX7w", "收藏到稍后看")
        self.button("关注ときのそら").wait_for()

    def typing(self):
        """Type one key at a time on a later page, then act on the results by touch."""
        self.tap("搜索")
        self.expect("节目和音乐", "艺人和作品", "下一页")
        self.tap("下一页")
        self.expect("2 /")
        field = self.app.get_by_role("textbox").first
        field.tap()
        # A fill operation would hide focus loss when resetting to page 1.
        self.page.keyboard.type("sora", delay=300)
        self.expect("1 /", "ときのそら", "夜にまったり")
        if field.input_value() != "sora":
            raise AssertionError("The query was interrupted by pagination")
        print("✓ typed sora from page 2")
        self.capture("typed-search")
        self.tap("查看采集时在播", False)
        self.expect("CK6R7mxtX7w")
        self.tap("关闭")
        self.expect("ときのそら")
        if field.input_value() != "sora":
            raise AssertionError("The search was lost on return")
        field.fill("not-a-program-751")
        self.expect("没有匹配的内容")
        field.press("Enter")
        self.wait(650)
        self.tap("清除搜索")
        self.expect("节目和音乐", "下一页", "夜にまったり")
        if field.input_value():
            raise AssertionError("Search did not clear")
        self.tap("关注")
        self.expect("我的关注")

    def shelves(self):
        """A short shelf must still lead to the complete, paginated section."""
        for home, sections in [
            ("首页", [("中文烤肉", "中文烤肉"), ("直播预告", "预告"), ("往期节目", "往期节目")]),
            ("精选", [("歌回现场", "歌回"), ("原创曲", "原创 MV"), ("翻唱精选", "翻唱 MV"), ("音乐发行", "音乐发行")]),
        ]:
            if home == "精选":
                self.tap("Music")
            for title, label in sections:
                self.expect(title)
                self.tap("查看全部" + title)
                self.expect(label)
                cards = self.app.get_by_role("button", name=re.compile("^查看" + re.escape(label) + " "))
                cards.nth(1).wait_for()
                if self.button("查看全部" + title).count():
                    raise AssertionError(f"{title} stayed on the shelf")
                if label in ("中文烤肉", "歌回"):
                    self.tap("下一页")
                    self.expect("2 /")
                    cards.nth(1).wait_for()
                    self.tap("上一页")
                    self.expect("1 /")
                self.tap(home)
                self.expect(title)
                self.button("查看全部" + title).wait_for()
                print("✓", title, "→", label, "→", home, flush=True)

    def clips(self):
        self.tap("烤肉")
        self.expect("索菲婭", "宵夜烤肉鋪", "角落烤肉")
        self.capture("clips")
        self.tap("查看中文烤肉", False)
        self.expect("翻译剪辑", "yCXDwSNGUjU", "WzIIgU45u-M", "archives/727135")
        self.capture("clip-detail")
        self.tap("收藏到稍后看")
        self.tap("关闭")
        self.tap("下一页")
        self.expect("2 / 4")
        self.tap("上一页")
        self.tap("预告")
        self.expect("预告", "北京时间")
        self.capture("upcoming")
        self.tap("往期")
        self.expect("往期节目")
        self.tap("直播")
        self.expect("夜にまったり")
        self.tap("搜索")
        query = self.app.get_by_role("textbox").first
        query.fill("宵夜烤肉鋪")
        self.expect("索菲婭")
        self.capture("program-search")
        query.fill("not-a-program-751")
        self.expect("没有匹配的内容")
        query.press("Enter")
        self.wait(650)
        self.tap("关注")
        self.expect("我的关注")
        self.tap("稍后看")
        self.expect("宵夜烤肉鋪")
        self.tap("查看中文烤肉", False)
        self.tap("取消收藏")
        self.tap("关闭")
        self.expect("还没有收藏")

    def credits(self):
        """Follow a clip guest with no history, then find their two clips and show."""
        self.tap("烤肉")
        self.tap("查看中文烤肉", False)
        self.expect("翻译剪辑", "yCXDwSNGUjU", "WzIIgU45u-M")
        for guest in ("宙科そぴあ", "熱千めら", "百灯キョーコ", "鈴鳴つづり"):
            self.button(guest + "，查看主页").wait_for()
            self.button("关注" + guest).wait_for()
        self.tap("关注百灯キョーコ")
        self.button("取消关注百灯キョーコ").wait_for()
        self.button("鈴鳴つづり，查看主页").scroll_into_view_if_needed()
        self.capture("clip-guests")
        self.tap("百灯キョーコ，查看主页")
        self.expect("成员主页", "百灯キョーコ", "索菲婭", "響子太愛", "レベル上げ禁止")
        self.capture("guest-shows")
        self.tap("关闭")
        self.tap("关注")
        self.expect("关注动态", "索菲婭", "響子太愛", "レベル上げ禁止")
        self.capture("guest-followed")
        self.tap("搜索")
        field = self.app.get_by_role("textbox").first
        field.fill("百灯响子")
        self.expect("索菲婭", "響子太愛", "レベル上げ禁止")
        field.press("Enter")
        self.wait(650)
        self.capture("guest-search")

    def guests(self):
        """Visit each creator from the same clip and verify the public channel link."""
        self.tap("烤肉")
        for name, channel in [
            ("宙科そぴあ", "UCROQtXcp2loQEmvpe5rhJzQ"),
            ("熱千めら", "UC8eitCE9Z6EwUCs-VUi1blg"),
            ("百灯キョーコ", "UCSjQDxud2HkAO2DVD3lwxmw"),
            ("鈴鳴つづり", "UCy9mgxB8pn2C4aNK_MPthDQ"),
        ]:
            self.expect("宵夜烤肉鋪", "角落烤肉")
            self.tap("查看中文烤肉", False)
            self.expect("翻译剪辑", "yCXDwSNGUjU")
            self.tap(name + "，查看主页")
            self.expect("成员主页", name, "节目", "youtube.com/channel/" + channel)
            self.tap("关闭")
        self.expect("宵夜烤肉鋪", "角落烤肉")

    def discover(self):
        self.tap("Music", pause=2800)
        self.expect("新发现", "翻唱 MV", "歌回现场", "音乐发行")
        self.capture("discover")
        self.tap("MV")
        self.expect("めにしゅき")
        self.tap("原创")
        self.expect("原创 MV")
        self.capture("original-mv")
        self.tap("翻唱")
        self.expect("めにしゅき")
        self.capture("covers")
        self.tap("查看翻唱 MV", False)
        self.expect("Y1OdONXfcjo", "2026-12-28")
        for name in ("不知火フレア", "尾丸ポルカ", "儒烏風亭らでん", "虎金妃笑虎"):
            self.button(name + "，查看主页").wait_for()
        self.capture("collaboration")
        self.tap("关闭")
        self.tap("歌回")
        self.expect("寝かしつけ")
        self.capture("singing")
        self.tap("查看歌回", False)
        self.expect("noDa7fV9yew", "桃鈴ねね")
        self.tap("桃鈴ねね，查看主页")
        self.expect("节目", "作品", "个人趋势", "历史选录")
        self.capture("creator")
        self.tap("关闭")
        self.tap("发行")
        self.expect("IRyS", "Burning hope")
        self.capture("releases")
        self.tap("查看音乐发行", False)
        self.expect("hololive.hololivepro.com/en/music/891/")
        self.tap("关闭")
        self.tap("Now")
        self.tap("烤肉")
        self.tap("Music")
        self.expect("Burning hope")
        self.tap("Now")
        self.expect("宵夜烤肉鋪")

    def mini(self):
        self.tap("Music")
        self.tap("歌回")
        self.expect("寝かしつけ")
        self.tap("查看歌回", False)
        self.expect("noDa7fV9yew", "桃鈴ねね")
        self.capture("singing-detail")
        self.tap("收藏到稍后看")
        self.tap("收至迷你栏")
        self.button("打开已选作品", False).wait_for()
        self.expect("寝かしつけ")
        self.capture("mini")
        self.tap("Now")
        self.expect("夜にまったり", "寝かしつけ", "THEY SAID")
        self.capture("mini-on-now")
        self.tap("打开已选作品", False)
        self.expect("noDa7fV9yew", "已收藏")
        self.tap("关闭")
        self.tap("Music")
        self.tap("翻唱")
        self.expect("めにしゅき")
        self.tap("查看翻唱 MV", False)
        self.expect("Y1OdONXfcjo")
        self.tap("收至迷你栏")
        self.button("打开已选作品 めにしゅき", False).wait_for()
        self.tap("打开已选作品", False)
        self.expect("Y1OdONXfcjo")
        self.tap("关闭")
        self.tap("清除迷你栏")
        self.button("打开已选作品", False).wait_for(state="detached")
        self.tap("关注")
        self.tap("稍后看")
        self.expect("寝かしつけ")

    def journey(self):
        """Keep the same phone session from the first show through three independent saves."""
        self.viewer.locator("select").first.select_option(label="Full window")
        self.wait(950)

        def check_stack(*labels):
            viewport = self.app.frame_element().bounding_box()
            if not viewport:
                raise AssertionError("Missing preview viewport")
            lower_bound = viewport["y"]
            for name in labels:
                bounds = self.button(name, name == "Now").bounding_box()
                if not bounds:
                    raise AssertionError(f"Missing control: {name}")
                top = bounds["y"]
                bottom = top + bounds["height"]
                if (top < lower_bound - 1 or bottom > viewport["y"] + viewport["height"] + 1 or
                        bounds["x"] < viewport["x"] - 1 or
                        bounds["x"] + bounds["width"] > viewport["x"] + viewport["width"] + 1):
                    raise AssertionError(f"Clipped or overlapping control: {name} {bounds}")
                print("✓", name, "vertical bounds", round(top), round(bottom), flush=True)
                lower_bound = bottom

        check_stack("查看采集时在播", "Now")
        self.capture("journey-home")
        self.tap("查看采集时在播", False)
        self.expect("CK6R7mxtX7w", "ときのそら")
        self.tap("收藏到稍后看")
        self.expect("已收藏")
        self.tap("关闭")
        self.tap("查看全部中文烤肉")
        self.tap("查看中文烤肉", False)
        self.expect("yCXDwSNGUjU", "WzIIgU45u-M", "archives/727135")
        self.tap("收藏到稍后看")
        self.tap("关注百灯キョーコ")
        self.button("取消关注百灯キョーコ").wait_for()
        self.tap("关闭")
        self.tap("关注")
        self.expect("关注动态", "索菲婭", "響子太愛", "レベル上げ禁止")
        self.tap("Music")
        self.expect("歌回现场", "翻唱精选")
        self.tap("MV")
        self.expect("めにしゅき")
        self.tap("原创")
        self.expect("原创 MV")
        self.tap("翻唱")
        self.tap("查看翻唱 MV", False)
        self.expect("Y1OdONXfcjo", "不知火フレア", "儒烏風亭らでん")
        self.tap("关闭")
        self.tap("歌回")
        self.tap("查看歌回", False)
        self.expect("noDa7fV9yew", "桃鈴ねね")
        self.tap("收藏到稍后看")
        self.tap("收至迷你栏")
        self.tap("Now")
        self.expect("宵夜烤肉鋪", "角落烤肉", "寝かしつけ")
        check_stack("查看中文烤肉", "打开已选作品", "Now")
        self.capture("journey-clips")
        self.tap("关注")
        self.tap("稍后看")
        self.expect("寝かしつけ", "索菲婭", "夜にまったり")

        # A pinned work also appears in the bar. Count only cards, never the bar.
        def saved_kinds(*expected):
            cards = self.app.get_by_role("button", name=re.compile("^查看(采集时在播|中文烤肉|歌回) "))
            count = cards.count()
            if count != len(expected):
                raise AssertionError(f"Expected {len(expected)} saved cards, found {count}")
            for kind in expected:
                self.button("查看" + kind + " ", False).wait_for()
            print("✓ saved cards", *expected, flush=True)

        saved_kinds("采集时在播", "中文烤肉", "歌回")
        check_stack("查看歌回", "查看中文烤肉", "查看采集时在播", "打开已选作品", "Now")
        self.capture("journey-saved")
        self.tap("查看中文烤肉", False)
        self.expect("已收藏", "yCXDwSNGUjU")
        self.tap("取消收藏")
        self.tap("关闭")
        self.expect("寝かしつけ", "夜にまったり")
        saved_kinds("采集时在播", "歌回")
        self.tap("打开已选作品", False)
        self.expect("noDa7fV9yew", "已收藏")
        self.tap("关闭")
        self.tap("清除迷你栏")
        self.button("打开已选作品", False).wait_for(state="detached")
        self.expect("寝かしつけ", "夜にまったり")
        saved_kinds("采集时在播", "歌回")
        self.capture("journey-cleared")
        self.tap("关注动态")
        self.expect("索菲婭", "響子太愛", "レベル上げ禁止")
        self.tap("查看中文烤肉 索菲婭", False)
        self.expect("yCXDwSNGUjU", "收藏到稍后看")
        self.button("取消关注百灯キョーコ").wait_for()
        self.tap("关闭")
        self.tap("Music")
        self.expect("寝かしつけ", "桃鈴ねね")
        self.button("查看歌回", False).wait_for()
        if "入榜" in self.text():
            raise AssertionError("Unexpected chart during a content-only session")
        print("✓ guest still followed, karaoke category retained", flush=True)

    def carry(self):
        """Loading optional observations must not discard the user's program or place."""
        self.tap("Music")
        self.tap("歌回")
        self.expect("寝かしつけ")
        self.tap("查看歌回", False)
        self.expect("noDa7fV9yew", "桃鈴ねね")
        self.tap("收藏到稍后看")
        self.tap("收至迷你栏")
        self.button("打开已选作品", False).wait_for()
        self.rank("Music")
        self.expect("每月听众", "2026.12.27", "寝かしつけ")
        self.capture("mini-in-chart")
        self.tap("返回内容")
        self.button("查看歌回", False).wait_for()
        self.tap("打开已选作品", False)
        self.expect("已收藏", "noDa7fV9yew", "桃鈴ねね")

    def wide(self):
        """Read the whole lead before any scroll, including beside a selected work."""
        self.viewer.locator("select").first.select_option(label="Full window")
        self.wait(950)

        def check(lead, label, bar="Now"):
            self.button(lead, False).wait_for()
            self.wait(1100)
            viewport = self.app.frame_element().bounding_box()
            card = self.button(lead, False).bounding_box()
            dock = self.button(bar, bar == "Now").bounding_box()
            print(label, "frame", viewport, "lead", card, "control", dock, flush=True)
            if not viewport or not card or not dock:
                raise AssertionError("Missing frame or content")
            if (card["y"] < viewport["y"] or card["height"] < 70 or
                    card["y"] + card["height"] > dock["y"] + 1):
                raise AssertionError(f"{label} has a clipped lead")
            self.capture(label)

        def resize(width, height):
            self.page.set_viewport_size({"width": width, "height": height})
            self.wait(1150)

        for width, height in [(812, 375), (800, 600), (1024, 768), (672, 480), (390, 844)]:
            resize(width, height)
            self.expect("ときのそら", "夜にまったり")
            check("查看采集时在播", "lead-" + str(width))

        resize(812, 375)
        self.tap("Music", pause=1500)
        self.expect("翻唱 MV", "めにしゅき")
        check("查看翻唱 MV", "wide-music")
        self.tap("查看翻唱 MV", False)
        self.expect("Y1OdONXfcjo", "不知火フレア", "虎金妃笑虎")
        self.capture("wide-collaboration")
        self.tap("关闭")
        self.tap("歌回")
        self.expect("寝かしつけ")
        self.tap("查看歌回", False)
        self.expect("noDa7fV9yew", "桃鈴ねね")
        self.capture("wide-karaoke")
        self.tap("收至迷你栏")
        self.tap("Now", pause=1350)
        self.expect("夜にまったり", "寝かしつけ")
        check("查看采集时在播", "wide-mini", "打开已选作品")
        self.tap("查看采集时在播", False)
        self.expect("CK6R7mxtX7w")
        self.capture("wide-program")
        self.tap("关闭")
        self.tap("打开已选作品", False)
        self.expect("noDa7fV9yew")
        self.tap("关闭")
        resize(390, 844)
        self.expect("寝かしつけ")
        self.tap("清除迷你栏")
        self.button("打开已选作品", False).wait_for(state="hidden")
        self.expect("夜にまったり")

    def resize(self):
        self.tap("烤肉")
        menu = self.viewer.locator("select").first

        def check(name):
            self.wait(1300)
            self.expect("索菲婭", "宵夜烤肉鋪")
            print(name, self.app.frame_element().bounding_box(), flush=True)
            self.capture(name, viewer=True)

        menu.select_option(label="Foldable")
        check("content-foldable")
        self.viewer.get_by_role("button", name="View", exact=True).click()
        self.wait(450)
        self.viewer.get_by_role("button", name="Rotate", exact=True).click()
        check("content-rotated")
        self.tap("查看中文烤肉", False)
        self.expect("727135")
        self.tap("关闭")
        menu.select_option(label="Tablet")
        check("content-tablet")
        menu.select_option(label="Phone")
        check("content-phone")
        self.page.set_viewport_size({"width": 340, "height": 795})
        menu.select_option(label="Full window")
        check("content-narrow")
        self.tap("首页", pause=2700)
        self.capture("narrow-home")
        self.tap("Music", pause=2950)
        self.capture("narrow-music")

    def core(self):
        self.rank("Now")
        self.capture("now")
        self.tap("第 1 名", False)
        self.expect("成员主页", "视频播放数 · 增减", "较 2026-11-29")
        self.capture("now-trend")
        self.tap("Music")
        self.rank("Music")
        self.expect("每月听众", "73 / 77", "2026.12.27")
        self.capture("music")
        self.tap("第 1 名", False)
        self.expect("艺人主页", "1,018,525")
        self.capture("music-trend")
        self.reload()
        self.rank("Now")
        if "成员主页" in self.text():
            raise AssertionError("Reload should start with all rows closed")
        self.tap("第 1 名", False)
        self.expect("成员主页", "视频播放数 · 增减")

    def replay(self):
        self.rank("Now")
        self.tap("选择日期", False)
        self.expect("最新", "12-26")
        self.capture("dates")
        self.tap("更早日期", False)
        self.expect("12-24")
        self.capture("older-dates")
        self.tap("2026-12-24")
        self.expect("2026.12.24")
        self.tap("选择日期", False)
        self.expect("12-24")
        self.tap("较近日期", False)
        self.expect("12-26")
        self.tap("2026-12-26")
        self.expect("2026.12.26")
        self.tap("上一期")
        self.expect("2026.12.25")
        self.tap("下一期")
        self.expect("2026.12.26")
        self.tap("选择日期", False)
        self.tap("最新")
        self.expect("2026.12.29")
        self.tap("回放排行榜", pause=1300)
        self.tap("暂停回放")
        self.button("继续回放").wait_for()

        def date():
            return re.search(r"2026\.\d\d\.\d\d", self.text())[0]

        held = date()
        self.wait(1600)
        if date() != held:
            raise AssertionError("Replay continued while paused")
        self.tap("继续回放", pause=1620)
        if date() <= held:
            raise AssertionError("Replay did not continue from its cursor")
        print("✓ replay", held, "→", date(), flush=True)
        self.tap("暂停回放")
        self.tap("30 天")
        self.expect("30 天变化 / 总量")
        self.tap("订阅数")
        self.tap("总量")
        self.tap("全部")
        self.expect("总量 / 30 天变化", "订阅数")
        self.capture("subscribers")

    def music(self):
        self.tap("Music")
        self.rank("Music")
        self.tap("原创曲播放数")
        self.expect("62 / 77", "2026.12.29")
        self.capture("originals")
        self.tap("增量")
        self.expect("暂无 30 天增量", "查看总量")
        self.capture("missing")
        self.tap("查看总量")
        self.tap("关注者")
        self.expect("Spotify 关注者", "73 / 77")
        self.capture("followers")
        self.tap("音乐榜")
        self.tap("每月听众")
        self.tap("增量")
        self.expect("30 天变化 / 总量")
        self.tap("总量")
        self.tap("第 1 名", False)
        self.tap("艺人主页", False)
        self.tap("个人趋势")
        self.expect("个人趋势", "1,018,525", "星街すいせい")
        self.capture("artist")
        self.tap("Now")
        self.expect("订阅数", "2,940,000")
        self.tap("视频播放数", False)
        self.expect("1,879,650,441")
        self.tap("Music")
        self.tap("原创曲播放数", False)
        self.expect("604,556,198")
        self.capture("artist-originals")
        self.tap("关注")
        self.button("取消关注").wait_for()
        self.tap("关闭")
        self.tap("关注")
        self.tap("已关注")
        self.expect("我的关注", "星街すいせい")
        self.tap("取消关注", False)
        self.expect("还没有关注的成员")

    def search(self):
        self.tap("搜索")
        self.tap("艺人和作品")
        query = self.app.get_by_role("textbox").first
        query.fill("Suisei")
        self.expect("星街すいせい")
        self.tap("作品", pause=1250)
        self.tap("翻唱", pause=1250)
        self.expect("星街すいせい · 翻唱")
        self.tap("原创曲", pause=1250)
        self.expect("星街すいせい · 原创曲")
        self.tap("歌回", pause=1250)
        self.expect("星街すいせい · 歌回")
        self.capture("karaoke")
        self.tap("星街すいせい · 歌回", False)
        self.expect("预览中仅显示地址", "youtube.com/watch?v=")
        self.capture("official-link")
        self.tap("星街すいせい · 艺人主页", False)
        self.expect("个人趋势", "星街すいせい")
        self.tap("关闭")
        self.expect("星街すいせい · 歌回")
        if self.button("歌回").count() != 1 or "星街すいせい · 翻唱" in self.text():
            raise AssertionError("Returning from profile lost the song filter")
        self.tap("全部", pause=1250)
        query.fill("not-a-public-title-87465")
        self.expect("没有找到作品")
        self.tap("Now")
        self.rank("Now")
        self.tap("趋势对比")
        self.expect("共同记录", "星街すいせい", "宝鐘マリン", "图中保留原值")
        self.capture("compare")
        self.tap("关注者")
        self.expect("700,038")
        self.tap("月听众")
        self.expect("2026-12-27")
        self.tap("上一个共同日期")
        self.expect("2026-12-24")
        self.tap("更换第 2 位成员", False)
        self.app.get_by_role("textbox").first.fill("Pekora")
        self.tap("Usada Pekora", False)
        self.expect("共同记录", "兎田ぺこら")
        self.tap("上一个共同日期")
        self.expect("2026-12-24")
        self.app.get_by_role("button", name=re.compile("^兎田ぺこら")).last.click()
        self.expect("个人趋势")
        self.tap("关闭")
        self.expect("共同记录", "兎田ぺこら", "2026-12-24")
        self.tap("Music")
        self.tap("Now")
        # The remembered subpage is comparison, which has no rank-one row.
        self.tap("打开Now排行")
        self.expect("共同记录", "兎田ぺこら", "2026-12-24")

    def gaps(self):
        # Real members with different coverage in the dated snapshot.
        self.tap("搜索")
        self.tap("艺人和作品")
        query = self.app.get_by_role("textbox").first
        query.fill("Gawr Gura")
        self.tap("がうる・ぐら，查看主页")
        self.expect("暂无作品选录")
        self.tap("个人趋势")
        self.expect("个人趋势", "167,202", "原创曲播放数", "无记录")
        self.tap("原创曲播放数", False)
        self.expect("暂无原创曲播放数", "其他指标可单独查看")
        self.capture("single-series")
        self.tap("每月听众", False)
        self.expect("167,202")
        self.tap("关闭")
        query.fill("Achichi Mela")
        self.tap("熱千めら，查看主页")
        self.tap("个人趋势")
        self.expect("订阅数", "视频播放数", "DigitalCreators")
        self.tap("Music")
        self.expect("暂无每月听众", "其他指标可单独查看")
        self.tap("Now")
        self.expect("订阅数", "视频播放数", "DigitalCreators")

    def sizes(self):
        self.tap("Music")
        self.rank("Music")
        menu = self.viewer.locator("select").first

        def check(name):
            self.wait(1400)
            self.expect("音乐榜", "每月听众", "2026.12.27")
            print(name, self.app.frame_element().bounding_box(), flush=True)
            self.capture(name, viewer=True)

        menu.select_option(label="Foldable")
        check("foldable")
        self.viewer.get_by_role("button", name="View", exact=True).click()
        self.wait(420)
        self.viewer.get_by_role("button", name="Rotate", exact=True).click()
        check("rotated")
        self.tap("第 1 名", False)
        self.expect("艺人主页", "1,018,525")
        link = self.button("艺人主页", False).bounding_box()
        self.page.mouse.move(link["x"] + 4, link["y"] + 10)
        self.page.mouse.wheel(0, 245)
        self.wait(1150)
        plot = self.button("每月听众 · 总量", False).bounding_box()
        frame = self.app.frame_element().bounding_box()
        if not (plot and frame["y"] < plot["y"] < frame["y"] + frame["height"] - 200):
            raise AssertionError("The landscape chart did not scroll into view")
        self.capture("rotated-expanded", viewer=True)
        self.tap("第 1 名", False)
        self.tap("上一期")
        self.expect("2026.12.24")
        self.tap("下一期")
        self.expect("2026.12.27")
        menu.select_option(label="Tablet")
        check("tablet")
        menu.select_option(label="Phone")
        check("phone")
        self.page.set_viewport_size({"width": 340, "height": 795})
        self.wait(950)
        menu.select_option(label="Full window")
        check("narrow")
        self.tap("关注者")
        self.expect("Spotify 关注者")
        self.capture("narrow-followers")

    def touch(self):
        self.viewer.locator("select").first.select_option(label="Full window")
        self.wait(1200)
        self.capture("mobile")
        self.browse_artist(record=False)

    def phone(self):
        """Use the initial Phone preset, retaining the viewer in captures."""
        self.capture("phone-start", viewer=True)
        self.browse_artist(record=True)

    def browse_artist(self, record):
        self.rank("Now")
        self.tap("第 1 名", False)
        self.expect("成员主页", "视频播放数 · 增减")
        if record:
            self.capture("phone-now", viewer=True)
        self.tap("Music")
        self.rank("Music")
        self.expect("2026.12.27", "73 / 77")
        self.tap("第 1 名", False)
        self.expect("艺人主页", "1,018,525")
        if record:
            self.capture("phone-music", viewer=True)
        self.tap("艺人主页", False)
        self.tap("个人趋势")
        self.expect("个人趋势", "星街すいせい", "1,018,525")
        if record:
            self.capture("phone-profile", viewer=True)
        self.tap("关闭")
        self.expect("音乐榜", "星街すいせい", "1,018,525", "2026.12.27")
        self.wait(900)
        self.expect("音乐榜")
        if record:
            self.capture("phone-return", viewer=True)

    def cursor(self):
        self.rank("Now")
        self.tap("第 1 名", False)
        self.expect("2026-12-29", "视频播放数 · 增减")
        # Drag across the plot just below its accessible headline at Phone size.
        title = self.button("视频播放数 · 增减", False)
        box = title.bounding_box()
        x, y = box["x"], box["y"] + box["height"] + 68
        self.page.mouse.move(x + box["width"] * 0.85, y)
        self.page.mouse.down()
        self.page.mouse.move(x + box["width"] * 0.5, y, steps=3)
        self.page.mouse.up()
        self.wait(1100)
        self.expect("2026-12-14")
        self.capture("cursor")
        title.click()
        self.expect("视频播放数 · 总量")
        self.tap("第 1 名", False)
        self.tap("下一页")
        self.button("第 6 名", False).wait_for()
        self.tap("上一页")
        self.button("第 1 名", False).wait_for()
        self.tap("历史记录与数据来源")
        self.expect("云端交互预览", "DigitalCreators", "Spotify", "Chart Log")
        self.capture("sources")
        self.tap("关闭")
        self.expect("视频播放数")

    def navigation(self):
        self.rank("Now")
        def drag(direction):
            box = self.button("选择日期", False).bounding_box()
            x, y = box["x"] + box["width"] / 2, box["y"] + box["height"] / 2
            self.page.mouse.move(x, y)
            self.page.mouse.down()
            self.page.mouse.move(x + direction * 42, y, steps=5)
            self.page.mouse.up()
            self.wait(900)

        drag(1)
        self.expect("2026.12.28")
        self.tap("Music")
        self.rank("Music")
        self.expect("2026.12.27")
        self.tap("上一期")
        self.expect("2026.12.24")
        self.tap("Now")
        self.rank("Now")
        self.expect("2026.12.28")
        drag(-1)
        self.expect("2026.12.29")
        self.tap("回放排行榜", pause=1450)
        self.button("暂停回放").wait_for()
        self.tap("Music")
        self.rank("Music")
        self.expect("2026.12.24")
        self.tap("Now")
        self.rank("Now")
        self.button("继续回放").wait_for()
        date = re.search(r"2026\.\d\d\.\d\d", self.text())[0]
        self.wait(1800)
        self.expect(date)
        self.tap("继续回放", pause=1580)
        self.tap("历史记录与数据来源")
        self.expect("云端交互预览")
        self.tap("关闭")
        self.button("继续回放").wait_for()
        if re.search(r"2026\.\d\d\.\d\d", self.text())[0] <= date:
            raise AssertionError("Replay did not advance between pauses")


def check_starts(browser, args):
    """Keep failed starts in the tally even if Reload app succeeds."""
    if args.starts < 1:
        raise ValueError("--starts must be positive")
    failures = []
    recovered = []

    def open_first(preview):
        preview.tap("查看采集时在播", False)
        preview.expect("夜にまったり", "CK6R7mxtX7w")
        preview.wait(900)
        preview.expect("收藏到稍后看")

    for i in range(args.starts):
        mobile = bool(i % 2)
        mode = "touch" if mobile else "pointer"
        print("Attempt", i + 1, mode, flush=True)
        start = time.monotonic()
        preview = None
        try:
            preview = Preview(browser, args, mobile=mobile)
            preview.ready()
            open_first(preview)
            print(f"PASS {mode} {time.monotonic() - start:.1f}s", flush=True)
        except (BrowserError, AssertionError) as error:
            failures.append(i + 1)
            print("FAIL", mode, " ".join(str(error).split())[:220], flush=True)
            if preview:
                try:
                    if args.output:
                        preview.capture(f"failed-start-{i+1}", viewer=True)
                    preview.reload()
                    open_first(preview)
                    recovered.append(i + 1)
                    print("Recovered with Reload app", i + 1, flush=True)
                except (BrowserError, AssertionError) as retry_error:
                    print("Reload failed", " ".join(str(retry_error).split())[:220], flush=True)
        finally:
            for context in browser.contexts:
                context.close()
    print("Cold starts", args.starts - len(failures), "/", args.starts)
    if failures:
        print("Recovered after reload", len(recovered), "/", len(failures))
        raise AssertionError(f"Failed starts {failures}")


def check_flow(browser, args):
    """Run one flow, keeping the original assertion even if the viewer closes."""
    try:
        if args.flow == "startup":
            check_starts(browser, args)
        else:
            preview = Preview(browser, args)
            getattr(preview, args.flow)()
        print("PASS", args.flow, flush=True)
    except (BrowserError, AssertionError):
        if args.output and args.flow != "startup" and browser.contexts:
            args.output.mkdir(parents=True, exist_ok=True)
            pages = browser.contexts[-1].pages
            if pages:
                try:
                    pages[-1].screenshot(path=args.output / (args.flow + "-failed.png"))
                except BrowserError:
                    pass
        raise
    finally:
        for context in browser.contexts:
            context.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", required=True, type=int)
    parser.add_argument("--flow", required=True, action="append", choices=[
        "home", "early", "typing", "clips", "shelves", "credits", "guests", "discover", "mini", "carry", "journey", "resize", "wide", "core", "replay", "music", "search", "sizes", "touch", "phone", "cursor", "startup", "gaps", "navigation"
    ])
    parser.add_argument("--starts", type=int, default=10)
    parser.add_argument("--settle", type=int, default=0,
                        help="Seconds to leave the viewer untouched after loading its URL")
    parser.add_argument("--headed", action="store_true",
                        help="Use a browser window, e.g. WebKitGTK on a test display")
    engines = parser.add_mutually_exclusive_group()
    engines.add_argument("--chromium", help="Path to a Chromium installation")
    engines.add_argument("--webkit", nargs="?", const="default", metavar="PATH",
                         help="Use Playwright WebKit, optionally at a specified executable path")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--scheme", choices=["light", "dark"], default="light")
    parser.add_argument("--phone-size", choices=["390x844", "375x667"], default="390x844",
                        help="Browser viewport for touch flows, including the viewer controls")
    args = parser.parse_args()
    if len(set(args.flow)) != len(args.flow):
        parser.error("Use distinct --flow names to avoid overwriting screenshots")
    with sync_playwright() as api:
        if args.webkit:
            browser = api.webkit.launch(headless=not args.headed,
                                        executable_path=None if args.webkit == "default" else args.webkit)
        else:
            browser = api.chromium.launch(headless=not args.headed, executable_path=args.chromium)
        print(browser.browser_type.name, browser.version, args.scheme,
              "headed" if args.headed else "headless", flush=True)
        failures = []
        try:
            for flow in args.flow:
                case = argparse.Namespace(**vars(args))
                case.flow = flow
                if len(args.flow) > 1:
                    print("Checking", flow, flush=True)
                    if args.output:
                        case.output = args.output / flow
                try:
                    check_flow(browser, case)
                except (BrowserError, AssertionError):
                    if len(args.flow) == 1:
                        raise
                    traceback.print_exc()
                    failures.append(flow)
            if failures:
                raise AssertionError("Incomplete flows: " + ", ".join(failures))
        finally:
            browser.close()


if __name__ == "__main__":
    main()
