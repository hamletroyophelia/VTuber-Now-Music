#!/usr/bin/env python3
"""Exercise a running Codex Cloud SwiftUI viewer on loopback using visible controls.

These dated checks use the app's public 2026-12-29 snapshot. They never inject
data, modify the viewer, open destination links or access an external account.
Run each suite against a new viewer page. Screenshots contain the app frame.
"""
import argparse
from pathlib import Path
import re
import time
from playwright.sync_api import sync_playwright, Error as BrowserError


class Preview:
    def __init__(self, browser, args, mobile=False):
        self.out = args.output
        self.use_touch = args.flow in ("touch", "phone") or mobile
        size = (390, 844) if self.use_touch else (770, 1000)
        self.page = browser.new_page(viewport=dict(zip(("width", "height"), size)),
                                     has_touch=self.use_touch, is_mobile=self.use_touch,
                                     color_scheme=args.scheme)
        self.page.set_default_timeout(12000)
        self.page.goto(f"http://127.0.0.1:{args.port}/")
        if args.settle:
            print("Waiting before first inspection", args.settle, "seconds", flush=True)
            self.wait(args.settle * 1000)
        if args.flow != "startup":
            self.ready()

    def ready(self):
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
                stages = [("大空スバル", "full page"), ("兎田ぺこら", "leaders"), ("入榜", "controls"),
                          ("正在整理", "navigation"), ("正在读取", "archive")]
                current = next((name for word, name in stages if word in body), None)
                if current and current != stage:
                    print(f"Visible {current} at {time.monotonic() - start:.1f}s", flush=True)
                    stage = current
                if "视频播放数" in body and "入榜" in body and current == "full page":
                    self.app = frame
                    self.viewer = self.page.frames[1]
                    self.button("回放排行榜").wait_for()
                    self.button("第 1 名", False).wait_for()
                    self.button("第 5 名", False).wait_for()
                    self.wait(680)
                    self.expect("2026.12.29", "56 / 76")
                    return
            except BrowserError:
                pass  # The viewer replaces its app frame during restart.
            self.wait(180)
        raise AssertionError("No channel ranking after 45 seconds")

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
            # A headline is available before the path and the catalogue are
            # mounted. Exercise and photograph the finished chart.
            pending = any(label in content for label in ("正在绘制趋势", "正在整理作品"))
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

    def core(self):
        self.capture("now")
        self.tap("第 1 名", False)
        self.expect("成员主页", "视频播放数 · 增减", "较 2026-11-29")
        self.capture("now-trend")
        self.tap("Music")
        self.expect("每月听众", "73 / 76", "2026.12.27")
        self.capture("music")
        self.tap("第 1 名", False)
        self.expect("艺人主页", "1,018,525")
        self.capture("music-trend")
        self.reload()
        if "成员主页" in self.text():
            raise AssertionError("Reload should start with all rows closed")
        self.tap("第 1 名", False)
        self.expect("成员主页", "视频播放数 · 增减")

    def replay(self):
        self.tap("选择日期", False)
        self.expect("最新", "12-26")
        self.capture("dates")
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
        self.tap("原创曲播放数")
        self.expect("62 / 76", "2026.12.29")
        self.capture("originals")
        self.tap("增量")
        self.expect("暂无 30 天增量", "查看总量")
        self.capture("missing")
        self.tap("查看总量")
        self.tap("关注者")
        self.expect("Spotify 关注者", "73 / 76")
        self.capture("followers")
        self.tap("音乐榜")
        self.tap("每月听众")
        self.tap("增量")
        self.expect("30 天变化 / 总量")
        self.tap("总量")
        self.tap("第 1 名", False)
        self.tap("艺人主页", False)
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
        self.expect("我的关注", "星街すいせい")
        self.tap("取消关注", False)
        self.expect("还没有关注的成员")

    def search(self):
        self.tap("搜索")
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
        self.expect("官方链接", "youtube.com/watch?v=")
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
        self.expect("共同记录", "兎田ぺこら", "2026-12-24")

    def gaps(self):
        # Real members with different coverage in the dated snapshot.
        self.tap("搜索")
        query = self.app.get_by_role("textbox").first
        query.fill("Gawr Gura")
        self.tap("がうる・ぐら，查看主页")
        self.expect("个人趋势", "167,202", "原创曲播放数", "无记录")
        self.tap("原创曲播放数", False)
        self.expect("暂无原创曲播放数", "其他指标可单独查看", "暂无作品选录")
        self.capture("single-series")
        self.tap("每月听众", False)
        self.expect("167,202")
        self.tap("关闭")
        query.fill("Achichi Mela")
        self.tap("熱千めら，查看主页")
        self.expect("订阅数", "视频播放数", "DigitalCreators")
        self.tap("Music")
        self.expect("暂无每月听众", "其他指标可单独查看")
        self.tap("Now")
        self.expect("订阅数", "视频播放数", "DigitalCreators")

    def sizes(self):
        self.tap("Music")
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
        self.tap("第 1 名", False)
        self.expect("成员主页", "视频播放数 · 增减")
        if record:
            self.capture("phone-now", viewer=True)
        self.tap("Music")
        self.expect("2026.12.27", "73 / 76")
        self.tap("第 1 名", False)
        self.expect("艺人主页", "1,018,525")
        if record:
            self.capture("phone-music", viewer=True)
        self.tap("艺人主页", False)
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
        self.expect("2026.12.27")
        self.tap("上一期")
        self.expect("2026.12.24")
        self.tap("Now")
        self.expect("2026.12.28")
        drag(-1)
        self.expect("2026.12.29")
        self.tap("回放排行榜", pause=1450)
        self.button("暂停回放").wait_for()
        self.tap("Music")
        self.expect("2026.12.24")
        self.tap("Now")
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
        preview.tap("第 1 名", False)
        preview.expect("成员主页", "视频播放数 · 增减")
        preview.wait(900)
        preview.expect("成员主页")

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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", required=True, type=int)
    parser.add_argument("--flow", required=True, choices=[
        "core", "replay", "music", "search", "sizes", "touch", "phone", "cursor", "startup", "gaps", "navigation"
    ])
    parser.add_argument("--starts", type=int, default=10)
    parser.add_argument("--settle", type=int, default=0,
                        help="Seconds to leave the viewer untouched after loading its URL")
    engines = parser.add_mutually_exclusive_group()
    engines.add_argument("--chromium", help="Path to a Chromium installation")
    engines.add_argument("--webkit", nargs="?", const="default", metavar="PATH",
                         help="Use Playwright WebKit, optionally at a specified executable path")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--scheme", choices=["light", "dark"], default="light")
    args = parser.parse_args()
    with sync_playwright() as api:
        if args.webkit:
            browser = api.webkit.launch(headless=True, executable_path=None if args.webkit == "default" else args.webkit)
        else:
            browser = api.chromium.launch(headless=True, executable_path=args.chromium)
        print(browser.browser_type.name, browser.version, args.scheme, flush=True)
        try:
            if args.flow == "startup":
                check_starts(browser, args)
            else:
                preview = Preview(browser, args)
                getattr(preview, args.flow)()
            print("PASS", args.flow)
        except (BrowserError, AssertionError):
            if args.output and args.flow != "startup" and browser.contexts:
                args.output.mkdir(parents=True, exist_ok=True)
                browser.contexts[-1].pages[-1].screenshot(path=args.output / (args.flow + "-failed.png"))
            raise
        finally:
            browser.close()


if __name__ == "__main__":
    main()
