import XCTest

final class VTuberUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["历史记录与数据来源"].waitForExistence(timeout: 15))
    }

    func testNowReplayAndProfile() {
        app.buttons["回放排行榜"].tap()
        XCTAssertTrue(app.buttons["暂停回放"].waitForExistence(timeout: 4))
        app.buttons["暂停回放"].tap()
        let first = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "第 1 名")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.tap()
        app.buttons["成员主页"].tap()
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
        let first = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "第 1 名")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.tap()
        app.buttons["艺人主页"].tap()
        XCTAssertTrue(app.staticTexts["个人趋势"].waitForExistence(timeout: 5))
        for category in ["原创曲", "翻唱", "歌回"] {
            let button = app.buttons[category]
            if !button.isHittable { app.swipeUp() }
            XCTAssertTrue(button.waitForExistence(timeout: 4))
            button.tap()
        }
    }
}
