import XCTest

final class VTuberUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["历史记录与数据来源"].waitForExistence(timeout: 15))
    }

    private func button(startingWith prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    func testNowReplayAndProfile() {
        app.buttons["回放排行榜"].tap()
        XCTAssertTrue(app.buttons["暂停回放"].waitForExistence(timeout: 4))
        app.buttons["暂停回放"].tap()
        let first = button(startingWith: "第 1 名")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.tap()
        button(startingWith: "成员主页").tap()
        XCTAssertTrue(app.staticTexts["个人趋势"].waitForExistence(timeout: 5))
        app.buttons["关闭"].tap()
    }

    func testMusicCategoriesAndMissingPairs() {
        app.buttons["Music"].tap()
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
        XCTAssertTrue(app.staticTexts["个人趋势"].waitForExistence(timeout: 5))
        for category in ["原创曲", "翻唱", "歌回"] {
            let button = app.buttons[category]
            if !button.isHittable { app.swipeUp() }
            XCTAssertTrue(button.waitForExistence(timeout: 4))
            button.tap()
        }
    }

    func testBrowsingDoesNotMoveTheOtherTab() throws {
        let date = app.buttons["选择日期"]
        let initial = try XCTUnwrap(date.value as? String)
        app.buttons["上一期"].tap()
        let previous = try XCTUnwrap(date.value as? String)
        XCTAssertNotEqual(initial, previous)
        app.buttons["Music"].tap()
        XCTAssertTrue(app.buttons["音乐榜"].waitForExistence(timeout: 5))
        app.buttons["Now"].tap()
        XCTAssertTrue(app.buttons["增长"].waitForExistence(timeout: 5))
        XCTAssertEqual(date.value as? String, previous)
        date.tap()
        app.buttons["最新"].tap()
        XCTAssertEqual(date.value as? String, initial)
    }

    func testFindArtistAndSwitchMetrics() {
        app.buttons["搜索"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        field.typeText("Suisei")
        let match = button(startingWith: "星街すいせい，查看主页")
        XCTAssertTrue(match.waitForExistence(timeout: 4))
        match.tap()
        XCTAssertTrue(app.staticTexts["个人趋势"].waitForExistence(timeout: 4))
        app.buttons["Now"].tap()
        XCTAssertTrue(button(startingWith: "订阅数").waitForExistence(timeout: 4))
        app.buttons["Music"].tap()
        XCTAssertTrue(button(startingWith: "每月听众").waitForExistence(timeout: 4))
        app.buttons["关闭"].tap()
    }

    func testDeviceOnlyHistoryControls() {
        app.buttons["历史记录与数据来源"].tap()
        for label in ["更新当前榜单", "导入 JSON", "导出历史"] {
            XCTAssertTrue(app.buttons[label].waitForExistence(timeout: 5))
        }
        // Don't trigger network access or write a file during a smoke test.
        app.buttons["关闭"].tap()
    }

    func testListenerHistoryWithoutOriginalSongTotals() {
        app.buttons["搜索"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Gawr Gura")
        let match = app.buttons["がうる・ぐら，查看主页"]
        XCTAssertTrue(match.waitForExistence(timeout: 5))
        match.tap()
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
