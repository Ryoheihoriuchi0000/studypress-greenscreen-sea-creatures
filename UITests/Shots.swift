import XCTest

final class Shots: XCTestCase {
    var app: XCUIApplication!

    override func setUp() { continueAfterFailure = true }

    func open(_ screen: String, _ page: Int = 0) {
        app?.terminate(); app = XCUIApplication()
        app.launchArguments = ["-screen", screen, "-page", "\(page)", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launch(); XCTAssert(app.staticTexts.firstMatch.waitForExistence(timeout: 30), screen); sleep(2)
    }

    func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
        let t = XCTAttachment(string: app.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "\n")); t.name = name; t.lifetime = .keepAlways; add(t)
    }

    func testAll() {
        for i in 0..<5 { open("tutorial", i); shot("使い方\(i + 1)") }
        for (s, n) in [("home", "ホーム"), ("age", "年齢の確認"), ("search", "探している"), ("found", "相手"), ("call", "通話"), ("call-ask", "声を申請"), ("call-in", "声の申請が届いた"), ("call-on", "声で通話"),
                       ("ring", "呼び出し"), ("incoming", "着信"), ("friends", "フレンド"), ("nofriends", "フレンドなし"), ("history", "履歴"), ("nohistory", "履歴なし"), ("blocked", "ブロック"), ("report", "通報"), ("guide", "守ってほしいこと")] { open(s); shot(n) }
        open("settings"); shot("設定"); for i in 1...3 { app.swipeUp(); sleep(1); shot("設定\(i)") }
        open("profile"); shot("プロフィール"); app.swipeUp(); sleep(1); shot("プロフィール2"); app.swipeUp(); sleep(1); shot("プロフィール3")
        open("call"); app.buttons["切る"].tap(); sleep(1); shot("切る確認")
    }
}
