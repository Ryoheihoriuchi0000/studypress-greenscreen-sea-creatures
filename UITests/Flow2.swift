import StoreKitTest
import XCTest

final class Shots: XCTestCase {
    var app: XCUIApplication!
    var store: SKTestSession!

    override func setUpWithError() throws {
        continueAfterFailure = true
        store = try SKTestSession(configurationFileNamed: "Utakata")
        store.resetToDefaultState()
        store.disableDialogs = true
        store.clearTransactions()
    }

    func open(_ uid: String) {
        app = XCUIApplication()
        app.launchArguments = ["-uid", uid, "-tutorialSeenVersion", "99", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launch()
        XCTAssert(app.buttons["はなしかける"].waitForExistence(timeout: 30))
    }

    func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
    }

    func wait(_ e: XCUIElement, _ s: TimeInterval = 15, _ line: UInt = #line) {
        XCTAssert(e.waitForExistence(timeout: s), "\(e)", line: line)
    }

    func has(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    var coin: XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'ポイント '")).firstMatch }

    var filterButton: XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH '相手を絞る'")).firstMatch }

    func banner() -> Bool { app.descendants(matching: .any)["ad-banner"].waitForExistence(timeout: 12) }

    func has1(_ a: String, _ b: String) -> XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", a, b)).firstMatch }

    func testA_Points() {
        open("new_1"); wait(app.buttons["受け取る"]); app.buttons["受け取る"].tap()
        XCTAssert(app.buttons["受け取る"].waitForNonExistence(timeout: 10)); sleep(1); filterButton.tap(); wait(app.buttons["ポイントを買う"]); sleep(1); shot("足りない時")
        app.buttons["ポイントを買う"].tap(); wait(has("160")); sleep(1); shot("ポイント")
        has("今週の人気順位").tap(); wait(has1("まだ誰も", "まだありません")); sleep(1); shot("順位")
    }

    func testB_Plus() {
        open("plus_1"); coin.tap(); wait(app.buttons["Plus"]); app.buttons["Plus"].tap(); wait(has("月額")); sleep(2); shot("Plus")
    }

    func testC_Filter() {
        open("rank_1"); wait(coin); filterButton.tap(); wait(app.buttons["女性"]); app.buttons["女性"].tap(); sleep(1); shot("絞る")
    }

    func testD_Refused() {
        open("refuse_1"); wait(coin); filterButton.tap(); app.buttons["男性"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'この条件で話しかける'")).firstMatch.tap(); wait(app.alerts.firstMatch); sleep(1); shot("並べない時")
    }

    func testE_Settings() {
        open("plain_1"); wait(coin); app.navigationBars.buttons.firstMatch.tap(); wait(has("みずき")); sleep(1); shot("設定")
        app.swipeUp(); app.swipeUp(); let d = app.buttons["アカウントを削除"]; wait(d); d.tap(); sleep(1); shot("削除確認")
    }

    func testF_Age() {
        app = XCUIApplication(); app.launchArguments = ["-screen", "age", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]; app.launch(); wait(app.staticTexts["年齢の確認"], 30); sleep(1); shot("年齢の確認")
    }
}
