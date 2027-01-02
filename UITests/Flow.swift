import StoreKitTest
import XCTest

final class Flow: XCTestCase {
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

    func banner() -> Bool { app.descendants(matching: .any)["ad-banner"].waitForExistence(timeout: 12) }

    func testA_Before() {
        open("old_1"); XCTAssert(banner()); sleep(3); shot("0-ホーム")
        XCTAssertFalse(app.buttons["受け取る"].exists); XCTAssertFalse(coin.exists)
        app.buttons["はなしかける"].tap(); wait(app.buttons["話す"]); sleep(1); shot("0-相手")
        app.buttons["話す"].tap(); wait(app.staticTexts["こんばんは"]); XCTAssertFalse(app.buttons["チップを贈る"].exists); sleep(1); shot("0-通話")
    }

    func testB_Points() {
        open("new_1"); wait(app.buttons["受け取る"]); XCTAssert(banner()); sleep(3); shot("1-ホーム")
        app.buttons["受け取る"].tap()
        XCTAssert(app.buttons["受け取る"].waitForNonExistence(timeout: 10)); sleep(1); shot("2-受け取った後")
        XCTAssertEqual(coin.label, "ポイント 1")
        coin.tap(); wait(has("160")); sleep(1); shot("3-ポイント")
        app.swipeUp(); sleep(1); shot("3-ポイントの下")
        app.buttons["利用規約・特定商取引法に基づく表示"].tap(); wait(app.staticTexts["第1条（適用）"])
        for _ in 0..<12 where !app.staticTexts["特定商取引法に基づく表示"].isHittable { app.swipeUp() }
        app.swipeUp(); sleep(1); shot("18-特定商取引法"); app.navigationBars.buttons.firstMatch.tap(); wait(has("160"))
        let pack = app.buttons.matching(NSPredicate(format: "label CONTAINS '35' AND label CONTAINS '480'")).firstMatch
        wait(pack); pack.tap(); wait(app.staticTexts["36"], 30)
        app.swipeDown(); sleep(1)
        app.buttons["「惑星」のアバター"].tap(); wait(app.buttons["手に入れる"]); sleep(1); shot("4-確かめ")
        app.buttons["手に入れる"].tap(); wait(app.staticTexts["6"]); sleep(1)
        app.buttons["「夕焼け」の吹き出し"].tap(); wait(app.buttons["手に入れる"]); app.buttons["手に入れる"].tap()
        wait(app.staticTexts["ポイントが足りません。"]); shot("5-足りない"); app.buttons["OK"].tap()
        app.navigationBars.buttons.firstMatch.tap(); wait(app.buttons["はなしかける"]); sleep(1); shot("6-着けた後のホーム")
        app.buttons["はなしかける"].tap(); wait(app.buttons["話す"]); sleep(1); shot("7-相手")
        app.buttons["話す"].tap(); wait(app.staticTexts["最近見た映画の話、しませんか"])
        app.buttons["チップを贈る"].tap(); sleep(1); shot("8-チップを選ぶ")
        has("ありがとう").tap(); wait(has("チップを贈りました"))
        let f = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        f.tap(); f.typeText("いいですね"); app.buttons.matching(NSPredicate(format: "label CONTAINS[c] '上' OR label CONTAINS[c] 'up'")).firstMatch.tap()
        wait(has("チップが届きました")); sleep(1); shot("9-通話")
    }

    func testC_Plus() throws {
        store.timeRate = .monthlyRenewalEveryThirtySeconds
        open("plus_1"); XCTAssert(banner()); coin.tap(); wait(app.buttons["Plus"]); app.buttons["Plus"].tap()
        let join = app.buttons["うたかたPlusに入る"]; wait(join); wait(has("月額")); sleep(1); shot("10-Plus")
        for _ in 0..<20 where !join.isEnabled { sleep(1) }
        join.tap(); wait(app.buttons["サブスクリプションの管理"], 30)
        let t = try XCTUnwrap(store.allTransactions().first); try store.disableAutoRenewForTransaction(identifier: t.identifier)
        app.buttons["「王冠」のアバター"].tap(); sleep(2); shot("11-Plusに入った後")
        app.buttons["閉じる"].tap(); sleep(1); app.navigationBars.buttons.firstMatch.tap(); sleep(2)
        XCTAssertFalse(app.descendants(matching: .any)["ad-banner"].exists, "Plus の間に広告"); shot("12-Plusのホーム")
        let n = coin.label; XCTAssertEqual(n, "ポイント 50")
        sleep(40)
        open("plus_2"); XCTAssert(banner(), "期限が切れたのに広告が戻らない"); wait(coin); sleep(2); shot("13-切れた後のホーム")
        XCTAssertEqual(coin.label, "ポイント 50")
        coin.tap(); app.buttons["Plus"].tap(); wait(app.buttons["うたかたPlusに入る"]); sleep(1); shot("14-切れた後")
        XCTAssertFalse(app.staticTexts["使用中"].exists)
    }

    func testD_Profile() {
        open("plain_1"); wait(coin)
        app.navigationBars.buttons.firstMatch.tap(); wait(has("みずき")); sleep(1); shot("15-設定")
        has("みずき").tap(); wait(has("アバターを選ぶ")); app.swipeUp(); sleep(1)
        let tag = has("眠れない"); wait(tag); tag.tap(); has("猫派").tap(); sleep(1); shot("16-ひとこと")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS '映画好き'")).firstMatch.isEnabled)
        app.swipeUp(); app.buttons["保存する"].tap(); wait(has("みずき")); sleep(1)
        app.navigationBars.buttons.firstMatch.tap(); wait(app.buttons["はなしかける"]); app.buttons["はなしかける"].tap()
        wait(app.buttons["話す"]); sleep(1); shot("17-札だけの相手")
    }
}
