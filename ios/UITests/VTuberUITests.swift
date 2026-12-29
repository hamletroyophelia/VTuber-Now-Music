import XCTest

final class VTuberUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-useBundledGuide"]
        app.launch()
        XCTAssertTrue(app.buttons["打开Now排行"].waitForExistence(timeout: 15))
    }

    private func button(startingWith prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    func testContentFirst() {
        XCTAssertFalse(app.buttons["回放排行榜"].exists)
        button(startingWith: "查看采集时在播").tap()
        XCTAssertTrue(app.staticTexts["ときのそら"].waitForExistence(timeout: 5))
        app.buttons["关闭"].tap()
        app.buttons["烤肉"].tap()
        button(startingWith: "查看中文烤肉").tap()
        for label in ["在 YouTube 看烤肉", "查看原直播", "烤肉出处 · Holo Clips"] {
            let link = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
            XCTAssertTrue(link.waitForExistence(timeout: 5))
        }
        if app.buttons["取消收藏"].exists { app.buttons["取消收藏"].tap() }
        app.buttons["收藏到稍后看"].tap()
        app.buttons["关闭"].tap()
        app.buttons["关注"].tap()
        app.buttons["稍后看"].tap()
        XCTAssertTrue(button(startingWith: "查看中文烤肉").waitForExistence(timeout: 5))
        app.buttons["Music"].tap()
        for category in ["MV", "原创", "翻唱", "歌回", "发行"] {
            app.buttons[category].tap()
            XCTAssertTrue(app.buttons[category].isSelected)
        }
        XCTAssertTrue(button(startingWith: "查看音乐发行").waitForExistence(timeout: 5))
    }

    func testFollowGuestFromTranslatedClip() {
        app.buttons["烤肉"].tap()
        button(startingWith: "查看中文烤肉").tap()
        let follow = app.buttons["关注百灯キョーコ"]
        for _ in 0..<3 where !follow.isHittable { app.swipeUp() }
        XCTAssertTrue(follow.isHittable)
        follow.tap()
        XCTAssertTrue(app.buttons["取消关注百灯キョーコ"].waitForExistence(timeout: 5))
        app.buttons["关闭"].tap()
        app.buttons["关注"].tap()
        XCTAssertTrue(button(startingWith: "查看预告 #13").waitForExistence(timeout: 5))
        XCTAssertTrue(button(startingWith: "查看中文烤肉 索菲婭").waitForExistence(timeout: 5))
        XCTAssertTrue(button(startingWith: "查看中文烤肉 響子太愛").waitForExistence(timeout: 5))
    }

    func testLandscapeStartsWithAReadableProgram() {
        let device = XCUIDevice.shared
        let previous = device.orientation
        defer { device.orientation = previous }
        device.orientation = .landscapeLeft
        let lead = button(startingWith: "查看采集时在播")
        XCTAssertTrue(lead.waitForExistence(timeout: 8))
        XCTAssertTrue(lead.isHittable)
        XCTAssertTrue(lead.label.contains("夜にまったり"))
        XCTAssertLessThanOrEqual(lead.frame.maxY, app.buttons["Now"].frame.minY + 1)

        app.buttons["Music"].tap()
        app.buttons["歌回"].tap()
        button(startingWith: "查看歌回").tap()
        let pin = app.buttons["收至迷你栏"]
        XCTAssertTrue(pin.waitForExistence(timeout: 5))
        if !pin.isHittable { app.swipeUp() }
        pin.tap()
        app.buttons["Now"].tap()
        let mini = button(startingWith: "打开已选作品")
        XCTAssertTrue(mini.waitForExistence(timeout: 5))
        XCTAssertTrue(mini.isHittable)
        XCTAssertTrue(lead.isHittable)
        XCTAssertLessThanOrEqual(lead.frame.maxY, mini.frame.minY + 1)
        lead.tap()
        XCTAssertTrue(app.staticTexts["ときのそら"].waitForExistence(timeout: 5))
    }

    func testSelectedWorkAcrossTabs() {
        app.buttons["Music"].tap()
        app.buttons["歌回"].tap()
        button(startingWith: "查看歌回").tap()
        let pin = app.buttons["收至迷你栏"]
        XCTAssertTrue(pin.waitForExistence(timeout: 5))
        if !pin.isHittable { app.swipeUp() }
        pin.tap()
        let mini = button(startingWith: "打开已选作品")
        XCTAssertTrue(mini.waitForExistence(timeout: 5))
        XCTAssertTrue(mini.label.contains("寝かしつけ"))
        let work = mini.label
        app.buttons["打开Music排行"].tap()
        XCTAssertTrue(app.buttons["每月听众"].waitForExistence(timeout: 8))
        XCTAssertEqual(mini.label, work)
        app.buttons["返回内容"].tap()
        XCTAssertTrue(app.buttons["歌回"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["歌回"].isSelected)
        app.buttons["Now"].tap()
        mini.tap()
        XCTAssertTrue(app.buttons["收至迷你栏"].waitForExistence(timeout: 5))
        app.buttons["关闭"].tap()
        app.buttons["清除迷你栏"].tap()
        XCTAssertFalse(mini.exists)
    }

    func testShowAndArtistCatalogue() {
        button(startingWith: "查看采集时在播").tap()
        let performer = button(startingWith: "ときのそら，查看主页")
        XCTAssertTrue(performer.waitForExistence(timeout: 5))
        if !performer.isHittable { app.swipeUp() }
        performer.tap()
        XCTAssertTrue(app.buttons["节目"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["节目"].isSelected)
        XCTAssertTrue(button(startingWith: "查看采集时在播").exists)
        app.buttons["作品"].tap()
        XCTAssertTrue(app.buttons["全部"].waitForExistence(timeout: 5))
        app.buttons["个人趋势"].tap()
        XCTAssertTrue(app.buttons["个人趋势"].isSelected)
    }

    func testNowReplayAndProfile() {
        app.buttons["打开Now排行"].tap()
        XCTAssertTrue(app.buttons["回放排行榜"].waitForExistence(timeout: 8))
        app.buttons["回放排行榜"].tap()
        XCTAssertTrue(app.buttons["暂停回放"].waitForExistence(timeout: 4))
        app.buttons["暂停回放"].tap()
        let first = button(startingWith: "第 1 名")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.tap()
        button(startingWith: "成员主页").tap()
        XCTAssertTrue(app.buttons["个人趋势"].waitForExistence(timeout: 5))
        app.buttons["关闭"].tap()
    }

    func testMusicCategoriesAndMissingPairs() {
        app.buttons["Music"].tap()
        app.buttons["打开Music排行"].tap()
        XCTAssertTrue(app.buttons["每月听众"].waitForExistence(timeout: 4))
        app.buttons["原创曲播放数"].tap()
        app.buttons["增量"].tap()
        // This assumes a clean install of the dated preview with no network refresh.
        XCTAssertTrue(app.buttons["查看总量"].waitForExistence(timeout: 4))
        app.buttons["查看总量"].tap()
        let first = button(startingWith: "第 1 名")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.tap()
        button(startingWith: "艺人主页").tap()
        XCTAssertTrue(app.buttons["个人趋势"].waitForExistence(timeout: 5))
        for category in ["原创曲", "翻唱", "歌回"] {
            let button = app.buttons[category]
            if !button.isHittable { app.swipeUp() }
            XCTAssertTrue(button.waitForExistence(timeout: 4))
            button.tap()
        }
    }

    func testBrowsingDoesNotMoveTheOtherTab() throws {
        app.buttons["打开Now排行"].tap()
        let date = app.buttons["选择日期"]
        XCTAssertTrue(date.waitForExistence(timeout: 8))
        let initial = try XCTUnwrap(date.value as? String)
        app.buttons["上一期"].tap()
        let previous = try XCTUnwrap(date.value as? String)
        XCTAssertNotEqual(initial, previous)
        app.buttons["Music"].tap()
        app.buttons["打开Music排行"].tap()
        XCTAssertTrue(app.buttons["音乐榜"].waitForExistence(timeout: 5))
        app.buttons["Now"].tap()
        app.buttons["打开Now排行"].tap()
        XCTAssertTrue(app.buttons["增长"].waitForExistence(timeout: 5))
        XCTAssertEqual(date.value as? String, previous)
        date.tap()
        app.buttons["最新"].tap()
        XCTAssertEqual(date.value as? String, initial)
    }

    func testSearchForShowAndReturn() {
        app.buttons["搜索"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        field.typeText("sora\n")
        let show = button(startingWith: "查看采集时在播")
        XCTAssertTrue(show.waitForExistence(timeout: 5))
        XCTAssertTrue(show.label.contains("ときのそら"))
        show.tap()
        XCTAssertTrue(app.buttons["关闭"].waitForExistence(timeout: 5))
        app.buttons["关闭"].tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "sora")
        app.buttons["清除搜索"].tap()
        XCTAssertFalse(app.buttons["清除搜索"].exists)
        app.buttons["关注"].tap()
        XCTAssertTrue(app.buttons["稍后看"].waitForExistence(timeout: 5))
    }

    func testFindArtistAndSwitchMetrics() {
        app.buttons["搜索"].tap()
        app.buttons["艺人和作品"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        field.typeText("Suisei")
        let match = button(startingWith: "星街すいせい，查看主页")
        XCTAssertTrue(match.waitForExistence(timeout: 4))
        match.tap()
        XCTAssertTrue(app.buttons["个人趋势"].waitForExistence(timeout: 4))
        app.buttons["个人趋势"].tap()
        XCTAssertTrue(button(startingWith: "每月听众").waitForExistence(timeout: 8))
        app.buttons["Now"].tap()
        XCTAssertTrue(button(startingWith: "订阅数").waitForExistence(timeout: 4))
        app.buttons["Music"].tap()
        XCTAssertTrue(button(startingWith: "每月听众").waitForExistence(timeout: 4))
        app.buttons["关闭"].tap()
    }

    func testDeviceOnlyHistoryControls() {
        app.buttons["打开Now排行"].tap()
        XCTAssertTrue(app.buttons["历史记录与数据来源"].waitForExistence(timeout: 8))
        app.buttons["历史记录与数据来源"].tap()
        for label in ["更新当前榜单", "导入 JSON", "导出历史"] {
            XCTAssertTrue(app.buttons[label].waitForExistence(timeout: 5))
        }
        // Don't trigger network access or write a file during a smoke test.
        app.buttons["关闭"].tap()
    }

    func testListenerHistoryWithoutOriginalSongTotals() {
        app.buttons["搜索"].tap()
        app.buttons["艺人和作品"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Gawr Gura")
        let match = app.buttons["がうる・ぐら，查看主页"]
        XCTAssertTrue(match.waitForExistence(timeout: 5))
        match.tap()
        app.buttons["个人趋势"].tap()
        let originals = button(startingWith: "原创曲播放数")
        XCTAssertTrue(originals.waitForExistence(timeout: 5))
        originals.tap()
        let missing = app.staticTexts["暂无原创曲播放数"]
        XCTAssertTrue(missing.waitForExistence(timeout: 5))
        button(startingWith: "每月听众").tap()
        let chart = app.descendants(matching: .any).matching(NSPredicate(
            format: "label == %@ AND value == %@", "がうる・ぐら 每月听众 趋势", "2026-12-27 167,202"
        )).firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 5))
        XCTAssertFalse(missing.exists)
        app.buttons["关闭"].tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "Gawr Gura")
    }
}
