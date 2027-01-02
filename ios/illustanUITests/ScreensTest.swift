import CryptoKit
import StoreKitTest
import XCTest

/// Goes through the app from the real start screen, as a user would, and keeps a picture of every screen.
class Screens: XCTestCase {
    let app = XCUIApplication()
    /// Kept on the simulator: after a failure the rest of the tests go on in a new process, and iOS asks only once.
    static var asked: Bool { get { UserDefaults.standard.bool(forKey: "asked") } set { UserDefaults.standard.set(newValue, forKey: "asked") } }
    override func setUp() { continueAfterFailure = false }
    var little = false

    /// Opens the app. The first time, the question about tracking has to be the first thing on the screen.
    func open() {
        app.launchEnvironment["STAY"] = "1"  // the page does not turn by itself while the test looks at it
        app.launch()
        guard !Self.asked else { return }
        Self.asked = true
        let a = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        XCTAssertTrue(a.waitForExistence(timeout: 60), "no question about tracking"); shot("00-tracking")
        print("TRACKING", a.label, a.staticTexts.allElementsBoundByIndex.map(\.label), a.buttons.allElementsBoundByIndex.map(\.label))
        a.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(a.waitForNonExistence(timeout: 20))
        // The comparison of the two kinds of pictures: once, and never again.
        if little {  // both pages on the smallest size first; until the last button they come back every time
            app.terminate(); app.launchEnvironment["SMALL"] = "1"; app.launch(); tap("intro-next") { sleep(1); self.shot("00b-intro-se") }
            XCTAssertTrue(app.buttons["intro-go"].waitForExistence(timeout: 20)); sleep(1); shot("00b2-forget-se"); app.terminate(); app.launchEnvironment["SMALL"] = nil; app.launch()
        }
        tap("intro-next") { self.shot("00b-intro") }
        tap("intro-go") { sleep(1); self.shot("00b2-forget") }
        XCTAssertTrue(app.buttons["intro-go"].waitForNonExistence(timeout: 20))
        // The name: asked once, and nothing goes on without it.
        let f = app.textFields["name"]
        XCTAssertTrue(f.waitForExistence(timeout: 20)); XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 20), "no keyboard for the name"); shot("00c-name-empty")
        XCTAssertFalse(app.buttons["name-set"].isEnabled)
        app.typeText("ユイ"); let typed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "Hii, ユイ"), object: app.staticTexts["hello"].firstMatch); XCTAssertEqual(XCTWaiter().wait(for: [typed], timeout: 20), .completed); shot("00d-name")
        if let c = Self.icon { app.typeText("\n"); XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 20)); shot("00d-closed"); tap("icon-" + c); shot("00d-icon") }
        tap("name-set")
        if Self.icon != nil { let ok = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["OK"]; sleep(2); shot("00d-changed"); if app.buttons["OK"].exists { app.buttons["OK"].tap() } else if ok.exists { ok.tap() } }
        XCTAssertTrue(app.buttons["name-set"].waitForNonExistence(timeout: 20)); hello("ユイ"); shot("00e-after-name")
    }

    /// The name on the home screen. The iPhone SE is too low for it: there the circle has its room.
    func hello(_ name: String) {
        let e = app.staticTexts["hello"].firstMatch
        if app.windows.firstMatch.frame.height < 700 { XCTAssertFalse(e.exists, "the name is on a low screen") } else { XCTAssertTrue(e.label.hasPrefix("Hii, " + name), e.label) }
    }
    static var icon: String?  // the icon to choose beside the name
    func shot(_ n: String) {
        usleep(700_000)  // let the pressed look and the sheet finish moving
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = n; a.lifetime = .keepAlways
        add(a)
    }
    /// A button of Apple's tab bar. On the Duo it stands at the side and is no "tab bar" to the test.
    func tab(_ i: Int) -> XCUIElement { app.buttons[["ホーム", "単語一覧", "記録", "コア"][i]].firstMatch }
    func tap(_ id: String, line: UInt = #line, before: () -> Void = {}) {
        let e = id.hasPrefix("tab-") ? tab(Int(id.suffix(1))!) : app.descendants(matching: .any)[id].firstMatch
        if id.hasPrefix("book-"), !e.waitForExistence(timeout: 5) {  // the shelf only holds the books near the screen: from the top down
            for _ in 0..<5 { app.swipeDown() }
            for _ in 0..<8 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }
        }
        XCTAssertTrue(e.waitForExistence(timeout: 20), "no \(id)", line: line)
        before(); e.tap()
    }
}

final class ScreensTest: Screens {
    var today: String { app.staticTexts["today"].label }
    /// The purchases of this test come from illustan.storekit: no money, no account.
    var shop: SKTestSession!
    override func setUpWithError() throws {
        continueAfterFailure = false
        shop = try SKTestSession(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("illustan.storekit"))
        shop.clearTransactions(); shop.disableDialogs = true
    }
    /// The star of the word that is open, not the one of the row behind it.
    func star() {
        var s: XCUIElement?
        wait("no star to tap") { s = app.buttons.matching(identifier: "star").allElementsBoundByIndex.first(where: \.isHittable); return s != nil }
        s?.tap()
    }
    func wait(_ what: String, _ ok: () -> Bool) {
        for _ in 0..<40 { if ok() { return }; usleep(300_000) }
        XCTAssertTrue(ok(), what)
    }

    /// Turns the wheel to a number. It can start anywhere (a test before this one may have left it at 100), and only what is near it is on the screen.
    func wheel(to n: Int) {
        let e = app.descendants(matching: .any)["n-\(n)"].firstMatch
        for _ in 0..<20 {
            if e.exists && e.isHittable { break }
            let seen = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'n-'")).allElementsBoundByIndex.filter(\.isHittable).compactMap { Int($0.identifier.dropFirst(2)) }
            guard let lo = seen.min(), let hi = seen.max() else { break }
            tap("n-\(n < lo ? lo : hi)"); usleep(500_000)
        }
        tap("n-\(n)")
    }

    var count: String { app.staticTexts["count"].firstMatch.label }  // two of them while the page turns
    /// The id of the word that is asked.
    var word: String {
        let w = app.staticTexts["word"]
        XCTAssertTrue(w.waitForExistence(timeout: 20))
        return w.label.lowercased().replacingOccurrences(of: " ", with: "-")
    }
    /// The right answer: the page stays, with the translation, until "次へ" or a tap anywhere.
    @discardableResult func right(now: String? = nil, anywhere: Bool = false) -> String {
        let id = word, c = count
        tap("pic-" + id)
        if !app.buttons["next"].waitForExistence(timeout: 10) { print("LOST TAP", id); shot("lost-tap-\(id)"); tap("pic-" + id) }  // the build machines drop a touch now and then
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 10)); XCTAssertEqual(count, c)
        if let now { XCTAssertTrue(app.staticTexts["translation"].exists); XCTAssertTrue(app.buttons["pic-" + id].label.hasPrefix("正解、")); shot(now) }
        usleep(500_000); tap(anywhere ? "translation" : "next")
        wait("no next question after \(c)") { app.buttons["finish"].exists || (app.staticTexts["count"].exists && count != c) }
        return id
    }
    func wrong(_ name: String) -> String {
        let id = word
        let other = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'pic-' AND identifier != %@", "pic-" + id)).firstMatch, o = other.identifier
        other.tap()
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[o].label.hasPrefix("不正解、")); XCTAssertTrue(app.buttons["pic-" + id].label.hasPrefix("正解、"))
        shot(name); usleep(500_000); tap("next"); XCTAssertTrue(app.buttons["next"].waitForNonExistence(timeout: 10))
        return id
    }

    func testA_Walk() throws {
        open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        shot("01-home")
        XCTAssertEqual(today, "今日の10語　覚えた 0")
        tap("start")
        XCTAssertEqual(count, "1 / 10"); shot("02-question"); tap("hint"); shot("02b-hint")
        right(now: "03-right"); XCTAssertEqual(count, "2 / 10")
        right(anywhere: true); XCTAssertEqual(count, "3 / 10")
        let missed = wrong("03b-wrong"); XCTAssertEqual(count, "3 / 10"); XCTAssertNotEqual(word, missed)
        tap("skip"); wait("skip") { count == "4 / 10" }
        tap("close")
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 10))
        XCTAssertEqual(today, "今日の10語　覚えた 3"); shot("04-home-after")

        // Again: what was right before the app was left counts, and the missed word is still there.
        tap("start"); XCTAssertEqual(count, "1 / 7")
        var rest: [String] = []
        while !app.buttons["finish"].exists, rest.count < 10 { XCTAssertTrue(app.staticTexts["example"].exists); rest.append(right()) }
        XCTAssertEqual(rest.count, 7); XCTAssertEqual(Set(rest).count, 7); XCTAssertTrue(rest.contains(missed))
        XCTAssertTrue(app.staticTexts["間違えた単語 1"].exists && app.staticTexts["正解した単語 9"].exists); XCTAssertTrue(app.buttons["done-" + missed].label.contains("間違えた回数 1"), app.buttons["done-" + missed].label)
        shot("05-finished")
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'done-'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); star(); tap("close"); XCTAssertTrue(app.buttons["close"].waitForNonExistence(timeout: 10))
        tap("finish")
        XCTAssertEqual(today, "今日の10語　覚えた 10")
        shot("06-home-done")

        // The accent color can be tried without Plus; keeping it leads to Plus.
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("accent"); shot("06b-accent"); tap("tone-2137BF")
        XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); app.swipeUp(); shot("06d-plus-accent"); app.swipeUp(); sleep(1); shot("06g-plus-noads"); app.swipeDown(); app.swipeDown(); tap("plus-back"); tap("back")
        // White without Plus; every other look leads to Plus.
        tap("look"); app.buttons["ダーク"].firstMatch.tap(); XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); shot("06e-look-free"); tap("plus-back"); shot("06f-settings-free"); tap("close")

        tap("tab-1"); shot("07-list")
        tap("hide"); shot("08-list-hidden"); tap("hide-pic"); shot("08b-list-both-hidden"); tap("hide"); shot("08c-list-pic-hidden"); tap("hide-pic")
        tap("kind-3"); shot("09-list-star")
        tap("kind-0")
        tap("find"); app.typeText("office\n"); shot("10-list-find")
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'row-'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("11-word"); tap("close")

        tap("tab-2"); shot("12-record")
        tap("plan"); shot("13-plan")
        // Ten new words are free. More of them, in this book or another, lead to Plus.
        tap("n-20"); shot("14-plan-20"); tap("set")
        XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); tap("plus-back"); tap("back"); tap("tab-0")
        tap("book"); tap("book-toeic/730"); tap("set")
        XCTAssertEqual(today, "今日の0語　覚えた 0"); shot("14b-other-book")
        tap("start"); XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); tap("plus-back")
        tap("book"); tap("book-toeic/500"); tap("set"); tap("crown")
        XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); shot("p1-plus"); tap("plus-back"); tap("tab-2")
        tap("plan"); tap("n-20"); tap("set"); tap("plus-next")
        wait("no price") { app.buttons["plus-buy"].exists && app.buttons["plus-buy"].isEnabled }
        shot("p2-plus"); XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label ENDSWITH '300' AND label BEGINSWITH '1か月あたり'")).firstMatch.exists, "the price of a month")
        tap("plus-all"); shot("p3-plus")
        tap("com.artemis.illustan.plus.lifetime"); shot("p3b-plus"); tap("com.artemis.illustan.plus.yearly"); tap("plus-buy")
        XCTAssertTrue(tab(0).waitForExistence(timeout: 60)); wait("Plus is not on") { app.buttons["plan"].isHittable }
        shot("p4-record-plus"); tap("tab-0")
        XCTAssertEqual(today, "今日の20語　覚えた 10")
        shot("15-home-20")
        app.descendants(matching: .any)["設定"].firstMatch.tap()
        XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("16-settings")
        tap("accent"); tap("tone-6F075E"); shot("16b-accent-plus"); tap("back")
        tap("look"); app.buttons["ネイビー"].firstMatch.tap(); sleep(1); shot("16e-look-navy"); tap("look"); app.buttons["ライト"].firstMatch.tap(); sleep(1)
        // Bought already: the plan, the way to end it, and the terms.
        tap("plus-row"); XCTAssertTrue(app.descendants(matching: .any)["plus-active"].waitForExistence(timeout: 20)); shot("16c-plus-on"); for _ in 0..<5 where !app.buttons["plus-manage"].isHittable { app.swipeUp() }; XCTAssertTrue(app.buttons["plus-manage"].isHittable)
        XCTAssertTrue(["利用規約", "プライバシーポリシー"].allSatisfy { app.descendants(matching: .any)[$0].firstMatch.waitForExistence(timeout: 5) }); shot("16d-plus-on-end"); tap("plus-back"); tap("close")
        tap("book"); shot("17-books"); tap("book-toeic/730"); tap("set")
        XCTAssertEqual(today, "今日の20語　覚えた 0")
        shot("18-home-730")

        // The record is still there after the app is closed and opened again.
        app.terminate(); open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        tap("tab-2")
        if !app.buttons["plan"].waitForExistence(timeout: 5) {  // on a machine that is out of breath a tap can take seconds and be dropped
            shot("19-lost-tap"); tap("tab-2")
        }
        XCTAssertTrue(app.buttons["plan"].waitForExistence(timeout: 10)); shot("19-record-again")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '覚えた単語' AND label CONTAINS '10'")).firstMatch.exists)
    }

    /// "次の10語" on the same day: the page at the end holds only the words of this time. Days later the reviews are there too, each with its number.
    func testJ_Again() throws {
        func chip(_ id: String) -> String { app.buttons["done-" + id].label }
        app.launchEnvironment["FRESH"] = "1"; open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0")
        var rounds: [Set<String>] = []
        for n in 1...2 {
            tap("start"); XCTAssertEqual(count, "1 / 10")
            let missed = wrong("j\(n)-wrong")
            var words: Set<String> = []
            for _ in 0..<12 where !app.buttons["finish"].exists { words.insert(right()) }
            XCTAssertEqual(words.count, 10); XCTAssertTrue(words.contains(missed)); rounds.append(words)
            XCTAssertTrue(app.buttons["done-" + missed].waitForExistence(timeout: 10)); shot("j\(n)-finished")
            XCTAssertTrue(app.staticTexts["学習完了"].exists && app.staticTexts["新しい単語 10"].exists, "the number of this time"); XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '復習した単語'")).count, 0)
            XCTAssertTrue(app.staticTexts["間違えた単語 1"].exists && app.staticTexts["正解した単語 9"].exists, "the lists of round \(n)")
            XCTAssertTrue(chip(missed).contains("NEW"), chip(missed))
            tap("finish")
        }
        XCTAssertTrue(rounds[0].isDisjoint(with: rounds[1]))

        // What an older version has left, three days later: ten new words, six that come the second time and nine that come the third time.
        app.terminate(); app.launchEnvironment["FRESH"] = nil; app.launchEnvironment["OLD"] = "1"; open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("start"); tap("skip"); wait("skip") { count.hasPrefix("2 / ") }; tap("close")
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 10))
        app.terminate(); app.launchEnvironment["OLD"] = nil; app.launchEnvironment["DAYS"] = "3"; open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("start"); XCTAssertEqual(count, "1 / 25")
        func skip(to n: Int) { while let now = Int(count.prefix { $0 != " " }), now < n { tap("skip"); wait("skip \(now)") { count == "\(now + 1) / 25" } } }
        // The questions come in the order new, third, second time; the page at the end goes from new upwards in both lists.
        skip(to: 11); let third = wrong("j3-wrong"); skip(to: 24); let second = wrong("j3-wrong2")
        /// Which time the words on the screen are there, from the top down.
        func times() -> [Int] {
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'done-'")).allElementsBoundByIndex.filter { $0.identifier != "done-" + third && $0.identifier != "done-" + second }
                .sorted { $0.frame.minY < $1.frame.minY }.map { e in e.label.contains("NEW") ? 1 : (2...9).first { e.label.contains("\($0)回目") } ?? 0 }
        }
        XCTAssertEqual(word, third); right(); XCTAssertEqual(word, second); right()
        XCTAssertTrue(app.buttons["done-" + second].waitForExistence(timeout: 10)); shot("j3-finished")
        XCTAssertTrue(app.staticTexts["新しい単語 10"].exists && app.staticTexts["復習した単語 15"].exists, "the numbers of both kinds")
        XCTAssertTrue(chip(second).contains("2回目"), chip(second)); XCTAssertTrue(chip(third).contains("3回目"), chip(third))
        XCTAssertLessThan(app.buttons["done-" + second].frame.minY, app.buttons["done-" + third].frame.minY)
        var seen = times()
        XCTAssertEqual(seen, seen.sorted())
        for n in 1...3 { app.swipeUp(); shot("j3-down\(n)"); let t = times(); XCTAssertEqual(t, t.sorted()); seen += t }
        XCTAssertEqual(Set(seen), [1, 2, 3])
    }

    /// The build for this test carries a wrong picture for "time"; the app has to replace it with the one on the website.
    func testD_NewPicture() throws {
        if let r = ProcessInfo.processInfo.environment["REMOTE"] { app.launchEnvironment["REMOTE"] = r }  // a folder plays the website: a new picture and new words under it
        open()
        tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set"); tap("tab-1")
        tap("find"); app.typeText("time\n")
        XCTAssertTrue(app.descendants(matching: .any)["row-time"].firstMatch.waitForExistence(timeout: 20))
        tap("row-time"); shot("22-new-picture")
        if app.launchEnvironment["REMOTE"] != nil { XCTAssertTrue(app.staticTexts["note"].label.contains("REMOTE"), "old words: " + app.staticTexts["note"].label) }
        tap("close"); tap("tab-3")
        if app.launchEnvironment["REMOTE"] != nil { XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'REMOTE'")).firstMatch.waitForExistence(timeout: 20), "old drawings of コア"); shot("22-new-core") }

        // The icon on the Home Screen. Closing the app shows it on every phone; the Home press does nothing on the simulator of the Duo.
        XCTAssertTrue(app.buttons["close"].waitForNonExistence(timeout: 10))
        app.terminate(); XCTAssertTrue(app.wait(for: .notRunning, timeout: 20))
        shot("23-after-home")
        let board = XCUIApplication(bundleIdentifier: "com.apple.springboard"), icon = board.icons["ロゼ"].firstMatch
        XCTAssertTrue(icon.waitForExistence(timeout: 20))
        // Where the icon is, not whether it can be tapped: the simulator of the Duo says no to that even with the icon in full view.
        func there() -> Bool { for _ in 0..<8 { if !icon.frame.isEmpty, board.frame.contains(icon.frame) { return true }; usleep(500_000) }; return false }  // the page may still be moving
        for _ in 0..<4 where !there() { board.swipeLeft() }
        XCTAssertTrue(there(), "the icon is at \(icon.frame) of \(board.frame)"); shot("23-icon")
    }

    @MainActor func testB_Many() async throws {
        try await shop.buyProduct(identifier: "com.artemis.illustan.plus.yearly")
        open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        tap("tab-2"); tap("plan")
        for n in [20, 30, 40, 50, 60, 70, 80, 90, 100] { tap("n-\(n)"); usleep(500_000) }
        tap("set"); tap("tab-0"); shot("20-home-100")
        app.descendants(matching: .any)["設定"].firstMatch.tap()
        let erase = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '学習の記録を削除'")).firstMatch
        XCTAssertTrue(erase.waitForExistence(timeout: 10)); erase.tap()
        XCTAssertTrue(app.buttons["erase-all"].waitForExistence(timeout: 10)); XCTAssertFalse(app.buttons["erase-go"].isEnabled); tap("erase-all"); wait("nothing to erase") { app.buttons["erase-go"].isEnabled }; tap("erase-go")
        XCTAssertTrue(app.buttons["削除"].firstMatch.waitForExistence(timeout: 10)); shot("20b-erase")
    }

    /// Plus ends: the next day has ten new words again, everything learned stays, and buying again brings the user's number back.
    /// 永久Plus: nothing while it is off, nothing for somebody who had the app before, Plus for good for somebody who gets it while it is on, and it stays when it is off again.
    @MainActor func testE_Gift() async throws {
        let web = URL.temporaryDirectory.appending(path: "gift-\(UUID().uuidString)"), now = Date.now.timeIntervalSince1970
        try FileManager.default.createDirectory(at: web, withIntermediateDirectories: true)
        defer { app.terminate(); app.launchEnvironment["GOT"] = ""; app.launchEnvironment["REMOTE"] = nil; app.launch(); _ = app.buttons["start"].waitForExistence(timeout: 60); app.terminate(); try? FileManager.default.removeItem(at: web) }
        let ok = app.buttons["gift-ok"]
        func begin(_ gift: [[String: Double]]?, got: String) throws {
            var i: [String: Any] = ["pics": [String: String]()]; if let gift { i["gift"] = gift }
            try JSONSerialization.data(withJSONObject: i).write(to: web.appending(path: "index.json"))
            app.terminate(); app.launchEnvironment["REMOTE"] = web.path; app.launchEnvironment["GOT"] = got; open()
            for _ in 0..<120 where !app.buttons["start"].exists && !ok.exists { usleep(500_000) }  // the news may be there before the page is seen
        }
        func plus() -> Bool { app.buttons["crown"].label.hasSuffix("有効") }
        func told(_ name: String) { XCTAssertTrue(ok.waitForExistence(timeout: 20), "no news"); shot(name); ok.tap(); XCTAssertTrue(ok.waitForNonExistence(timeout: 10)) }
        try begin(nil, got: ""); sleep(3); XCTAssertFalse(plus(), "Plus before the test")
        try begin(nil, got: "\(now)"); sleep(4); XCTAssertFalse(plus(), "off, and there is Plus")
        try begin([["from": now - 100]], got: "\(now - 5000)"); sleep(4); XCTAssertFalse(plus(), "had the app before")
        try begin([["from": now - 100]], got: "\(now)"); told("g0-news"); wait("no Plus while it is on") { plus() }; shot("g1-home")
        tap("crown"); XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 20)); shot("g2-settings")
        tap("plus-row"); XCTAssertTrue(app.descendants(matching: .any)["plus-active"].firstMatch.waitForExistence(timeout: 20)); shot("g3-plan")
        XCTAssertTrue(app.staticTexts["永久Plus"].exists); XCTAssertFalse(app.buttons["サブスクリプションを管理・解約"].exists)
        try begin([["from": now - 100, "to": now + 1]], got: ""); sleep(3); XCTAssertFalse(plus(), "a new phone without an answer of the App Store")
        try begin([["from": now - 100, "to": now + 1]], got: "\(now)"); told("g4-news"); wait("a new phone after it is off") { plus() }
        try begin(nil, got: "\(now)"); sleep(4); XCTAssertFalse(ok.exists, "told twice"); XCTAssertTrue(plus(), "gone when it was turned off")
        // For everybody: somebody who had the app long before, and somebody who pays by the year
        try begin(nil, got: ""); sleep(2); XCTAssertFalse(plus())
        try begin([["from": 0]], got: "\(now - 5_000_000)"); XCTAssertTrue(ok.waitForExistence(timeout: 20)); XCTAssertFalse(app.staticTexts["gift-paying"].exists); told("g6-before"); wait("no Plus for who had the app before") { plus() }
        try begin(nil, got: ""); sleep(2); XCTAssertFalse(plus())
        try await shop.buyProduct(identifier: "com.artemis.illustan.plus.yearly")
        try begin([["from": 0]], got: "\(now - 5_000_000)"); XCTAssertTrue(ok.waitForExistence(timeout: 20)); XCTAssertTrue(app.staticTexts["gift-paying"].exists); told("g7-paying")
        app.terminate(); try shop.expireSubscription(productIdentifier: "com.artemis.illustan.plus.yearly")
        try begin(nil, got: "\(now - 5_000_000)"); sleep(4); XCTAssertFalse(ok.exists, "told twice"); XCTAssertTrue(plus(), "gone with the plan that was paid")
    }
    /// The event on the App Store opens the app at the home page, whatever page was open before.
    func testE_Link() throws {
        open(); XCTAssertTrue(app.staticTexts["today"].waitForExistence(timeout: 60))
        app.tabBars.buttons["記録"].tap(); XCTAssertTrue(app.staticTexts["today"].waitForNonExistence(timeout: 10))
        XCUIDevice.shared.press(.home); sleep(2)
        XCUIDevice.shared.system.open(URL(string: "illustan://gift")!)
        let ask = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons.matching(NSPredicate(format: "label IN {'開く', 'Open'}")).firstMatch
        if ask.waitForExistence(timeout: 5) { ask.tap() }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "the link does not open the app")
        XCTAssertTrue(app.staticTexts["today"].waitForExistence(timeout: 10), "not the home page"); shot("g5-link")
    }

    @MainActor func testE_End() async throws {
        try await shop.buyProduct(identifier: "com.artemis.illustan.plus.yearly")
        open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
        wait("Plus is not on") { app.buttons["crown"].label.hasSuffix("有効") }; tap("tab-2")
        tap("plan"); wheel(to: 15); tap("set"); tap("tab-0")
        app.descendants(matching: .any)["設定"].firstMatch.tap(); XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("e0-settings-plus")
        tap("accent"); tap("tone-own"); sleep(10); shot("e0-palette")  // the palette takes its time on the simulator
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.72)).tap(); sleep(2); shot("e0-palette-picked"); print("PALETTE own is chosen:", app.descendants(matching: .any)["tone-own"].firstMatch.isSelected)
        app.terminate(); open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("accent"); tap("tone-2137BF"); shot("e0-accent-blue"); tap("back"); XCTAssertTrue(app.buttons["accent"].waitForExistence(timeout: 10)); shot("e0-settings-blue"); tap("close")
        tap("tab-2"); shot("e0-record-blue"); tap("tab-0")
        // Plus is there from the first screen, every time.
        for i in 0..<10 {
            app.terminate(); open()
            XCTAssertTrue(app.staticTexts["today"].waitForExistence(timeout: 60)); XCTAssertTrue(today.hasPrefix("今日の15語"), "launch \(i): \(today)")
        }
        // Pictures in color and the words under them; without Plus the same pictures are black and white.
        tap("tab-0"); shot("e0-home-color"); tap("book"); tap("book-toeic/860"); tap("set"); tap("tab-1"); tap("find"); app.typeText("venture\n"); tap("row-venture")
        XCTAssertTrue(app.staticTexts["note"].waitForExistence(timeout: 10)); shot("e0-word-color"); tap("close"); tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
        app.terminate(); try shop.expireSubscription(productIdentifier: "com.artemis.illustan.plus.yearly")
        app.launchEnvironment["DAYS"] = "1"; open()
        XCTAssertTrue(app.staticTexts["today"].waitForExistence(timeout: 60))
        wait("still Plus: \(today)") { today.hasPrefix("今日の10語") }
        shot("e1-home-ended"); tap("tab-1"); shot("e2-list-ended"); tap("tab-2")
        shot("e3-record-ended"); tap("tab-0")
        tap("book"); tap("book-toeic/860"); tap("set"); tap("tab-1"); tap("find"); app.typeText("venture\n"); tap("row-venture"); shot("e3-word-ended"); tap("close")
        tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
        // Buying again the way the user does it, on the purchase screen.
        tap("crown"); tap("plus-next"); tap("plus-all")
        wait("no price") { app.buttons["plus-buy"].exists && app.buttons["plus-buy"].isEnabled }
        tap("com.artemis.illustan.plus.monthly"); tap("plus-buy")
        XCTAssertTrue(tab(0).waitForExistence(timeout: 60)); wait("still the purchase screen") { app.buttons["crown"].isHittable && app.buttons["crown"].label.hasSuffix("有効") }
        wait("Plus did not come back: \(today)") { today.hasPrefix("今日の15語") }
        shot("e4-home-again")
    }

    /// "transaction" (a box and money change hands) must not stand beside a picture of two people shaking hands.
    func testH_Near() {
        app.launchEnvironment["DAYS"] = "20"; app.launchEnvironment["FIRST"] = "transaction"; open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0"); tap("book"); tap("book-toeic/730"); tap("set")
        for i in 0..<4 {
            tap("start"); XCTAssertEqual(word, "transaction")
            let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'pic-'")).allElementsBoundByIndex.map { String($0.identifier.dropFirst(4)) }
            print("CHOICES", all); shot("h\(i)-transaction")
            XCTAssertEqual(Set(all).count, 4); XCTAssertTrue(all.contains("transaction"))
            XCTAssertTrue(Set(all).isDisjoint(with: ["settle", "relation", "resolve", "compromise", "reach-an-agreement", "firmly", "negotiate", "negotiation", "reimburse", "purchaser"]), "\(all)")
            tap("close"); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
        }
        tap("book"); tap("book-toeic/500"); tap("set")
    }

    /// The strip and the advertisement at the start, with Google's test units. Run before Plus is bought.
    /// "adsEvery" in the folder that plays the website.
    static var adsEvery: Int {
        guard let p = ProcessInfo.processInfo.environment["REMOTE"], let d = try? Data(contentsOf: URL(fileURLWithPath: p).appending(path: "index.json")),
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return 2 }
        return j["adsEvery"] as? Int ?? 2
    }
    /// The advertisement comes on the right opening, twice in a row; with 0 it never comes.
    func test0_AdsEvery() throws {
        app.launchEnvironment["ADS"] = "1"; app.launchEnvironment["REMOTE"] = ProcessInfo.processInfo.environment["REMOTE"]; open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); sleep(8)
        let cover = app.descendants(matching: .any)["cover"].firstMatch, every = Self.adsEvery
        for i in 1...(every == 0 ? 4 : every * 2) {
            app.terminate(); app.launch(); let due = every > 0 && i % every == 0
            XCTAssertEqual(cover.waitForExistence(timeout: due ? 10 : 4), due, "\(i) of \(every)"); sleep(due ? 20 : 2); shot("e\(every)-\(i)")
            XCTAssertEqual(app.buttons["start"].isHittable, !due, "\(i) of \(every)")
        }
    }
    /// A device that has the app for a minute: the strip is there only when the website says 0 hours.
    func test0_AdFree() throws {
        app.launchEnvironment["REMOTE"] = ProcessInfo.processInfo.environment["REMOTE"]; open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); sleep(6)
        guard let p = ProcessInfo.processInfo.environment["REMOTE"], let d = try? Data(contentsOf: URL(fileURLWithPath: p).appending(path: "index.json")),
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return XCTFail("no index") }
        let none = (j["adFreeHours"] as? Double ?? 24) == 0
        app.terminate(); app.launch()
        let strip = app.descendants(matching: .any).matching(identifier: "ad-strip").firstMatch
        XCTAssertEqual(strip.waitForExistence(timeout: none ? 40 : 12), none); sleep(none ? 8 : 1); shot("free-\(none)")
    }
    func test0_Ads() throws {
        app.launchEnvironment["ADS"] = "1"; open()
        let strip = app.descendants(matching: .any).matching(identifier: "ad-strip").firstMatch
        XCTAssertTrue(strip.waitForExistence(timeout: 60)); sleep(12); shot("ad1-home")
        // The strip stands above the tab bar (on the Duo the tabs are at the side). Its white ground goes on behind the bar, so its upper edge is measured.
        let bar = app.tabBars.firstMatch
        if bar.exists { print("STRIP", strip.frame, "BAR", bar.frame); XCTAssertLessThanOrEqual(strip.frame.minY + 50, bar.frame.minY + 1) }
        tap("tab-1"); shot("ad2-list"); tap("tab-2"); shot("ad3-record")
        // コア has no strip: the button of its questions is in that place.
        tap("tab-3"); XCTAssertTrue(app.buttons["core-quiz-all"].waitForExistence(timeout: 20)); sleep(2); shot("ad3-core")
        XCTAssertTrue(app.descendants(matching: .any)["core-say"].firstMatch.label.contains("英語のコア（核）となるイメージを押さえると"))
        XCTAssertTrue(app.buttons["core-quiz-all"].isHittable); XCTAssertFalse(strip.exists && strip.isHittable)
        tap("core-on"); sleep(1); shot("ad3-core-on"); tap("core-back"); tap("core-quiz-all"); XCTAssertTrue(app.buttons["core-close"].waitForExistence(timeout: 20)); sleep(1); shot("ad3-core-quiz"); app.buttons["core-close"].firstMatch.tap(); tap("tab-0"); XCTAssertTrue(strip.waitForExistence(timeout: 20)); shot("ad3-home-again")
        // The time the website asks for: the app is started again until then.
        let cover = app.descendants(matching: .any)["cover"].firstMatch, every = Self.adsEvery
        for i in 0..<every {
            app.terminate(); app.launch()
            if i == every - 1 { if cover.waitForExistence(timeout: 10) { shot("ad4-cover") } } else { XCTAssertFalse(cover.exists) }  // the icon is there only while an advertisement is waited for
            sleep(i == every - 1 ? 25 : 8); shot("ad4-open-\(i)")
        }
        print("OPENAD home hidden:", !app.buttons["start"].isHittable)
        app.terminate(); app.launchEnvironment["ADS"] = "probe"; app.launch()
        let p = app.staticTexts["probe"]
        if p.waitForExistence(timeout: 90) { print("PROBE", p.label); shot("ad5-probe") }
        // In the first 24 hours there is nothing.
        app.terminate(); app.launchEnvironment["ADS"] = nil; app.launch()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); sleep(5)
        XCTAssertFalse(strip.exists)
        // TestFlight has a switch for the advertisements; turned on, they are there on the first day too.
        for on in [false, true, false] {  // it stays off for the tests after this one
            app.descendants(matching: .any)["設定"].firstMatch.tap()
            let s = app.switches["ads-on"].firstMatch
            XCTAssertTrue(s.waitForExistence(timeout: 20)); sleep(1)  // the sheet stands still
            for _ in 0..<4 where !s.isHittable { app.swipeUp(); sleep(1) }
            let want = on ? "1" : "0"
            for _ in 0..<3 where s.value as? String != want { s.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap(); sleep(3) }
            XCTAssertEqual(s.value as? String, want); shot("ad5-switch-\(on)"); tap("close")
            XCTAssertTrue(on ? strip.waitForExistence(timeout: 20) : strip.waitForNonExistence(timeout: 20)); shot("ad5-home-\(on)")
        }
    }

    /// The universities in their folder, 共通テスト as the first of 大学受験, a book begun anew, and the record of one book erased in the settings.
    @MainActor func testK_Uni() async throws {
        app.launchEnvironment["FRESH"] = "1"; open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); app.launchEnvironment["FRESH"] = nil; tap("tab-0")
        func bring(_ id: String) { let e = app.buttons[id].firstMatch; for _ in 0..<14 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }; XCTAssertTrue(e.isHittable, "no \(id)"); sleep(1) }
        func plan() { XCTAssertTrue(app.buttons["set"].waitForExistence(timeout: 10)); sleep(1) }
        func home() { tap("set"); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20)); sleep(1) }
        /// Two words of today, then back to the home screen.
        func learn() { tap("start"); right(); right(); tap("close"); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20)) }
        /// The red button of a question. The button below it can have the same words.
        func yes(_ t: String, _ name: String) {
            let b = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'start-over' AND identifier != 'erase-go'", t)).firstMatch
            XCTAssertTrue(b.waitForExistence(timeout: 10), "no question"); shot(name); b.tap(); sleep(1)
        }
        // The shelf, the folder and its two pages.
        tap("book"); XCTAssertTrue(app.buttons["now"].waitForExistence(timeout: 10)); sleep(1); shot("u0-top")
        bring("folder"); shot("u1-daigaku"); XCTAssertTrue(app.buttons["book-daigaku/2"].exists)
        XCTAssertLessThan(app.buttons["book-daigaku/2"].frame.minX, app.buttons["book-daigaku/1"].frame.minX)
        tap("folder"); XCTAssertTrue(app.buttons["book-uni/tokyo"].waitForExistence(timeout: 10)); sleep(1); shot("u2-national")
        tap("side-私立大学"); XCTAssertTrue(app.buttons["book-uni/waseda"].waitForExistence(timeout: 10)); sleep(1); shot("u3-private"); app.swipeUp(); sleep(1); shot("u4-private-2"); app.swipeUp(); app.swipeUp(); sleep(1); shot("u5-private-3")
        for _ in 0..<5 { app.swipeDown() }
        // A new book has nothing to begin anew.
        tap("book-uni/waseda"); plan(); shot("u6-plan"); XCTAssertFalse(app.buttons["start-over"].exists); home(); shot("u7-home")
        XCTAssertEqual(today, "今日の10語　覚えた 0"); learn(); XCTAssertEqual(today, "今日の10語　覚えた 2")
        // The folder shows where the user is, and opens at that page.
        tap("book"); sleep(1); shot("u8-shelf-now"); bring("folder"); tap("folder"); XCTAssertTrue(app.buttons["book-uni/waseda"].waitForExistence(timeout: 10)); sleep(1); shot("u9-folder-now"); tap("folder-back"); XCTAssertTrue(app.buttons["folder-back"].waitForNonExistence(timeout: 10))
        // The book from its beginning.
        tap("now"); plan(); shot("ua-plan-learned"); tap("start-over"); yes("はじめからやり直す", "ub-ask")
        XCTAssertTrue(app.buttons["start-over"].waitForNonExistence(timeout: 10)); shot("uc-begun"); home(); XCTAssertEqual(today, "今日の10語　覚えた 0")
        // Learned again, then erased in the settings.
        learn(); XCTAssertEqual(today, "今日の10語　覚えた 2"); tap("設定"); shot("ud-settings"); tap("erase")
        XCTAssertTrue(app.buttons["erase-uni/waseda"].waitForExistence(timeout: 10)); sleep(1); shot("ue-erase"); XCTAssertFalse(app.buttons["erase-go"].isEnabled)
        tap("erase-uni/waseda"); XCTAssertEqual(app.buttons["erase-go"].label, "1冊の記録を削除"); shot("uf-picked"); tap("erase-go"); yes("削除", "ug-ask")
        XCTAssertTrue(app.buttons["erase-uni/waseda"].waitForNonExistence(timeout: 10)); shot("uh-erased"); tap("erase-back"); XCTAssertTrue(app.buttons["erase-back"].waitForNonExistence(timeout: 10)); tap("close"); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20)); XCTAssertEqual(today, "今日の10語　覚えた 0")
        // In the dark (that needs Plus), and there on the smallest screen too.
        app.terminate(); try await shop.buyProduct(identifier: "com.artemis.illustan.plus.yearly")
        for (n, size) in [("ui", nil), ("uj", "1")] as [(String, String?)] {
            app.terminate(); app.launchArguments = ["-look", "2"]; app.launchEnvironment["SMALL"] = size; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); wait("Plus is not on") { app.buttons["crown"].label.hasSuffix("有効") }
            tap("book"); sleep(1); shot(n + "-shelf"); bring("folder"); tap("folder"); sleep(1); shot(n + "-folder"); tap("folder-back"); XCTAssertTrue(app.buttons["folder-back"].waitForNonExistence(timeout: 10)); tap("back")
        }
        // Everything erased: the tests after this one begin with nothing learned.
        app.terminate(); app.launchArguments = []; app.launchEnvironment["SMALL"] = nil; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        tap("設定"); tap("erase"); tap("erase-all"); XCTAssertEqual(app.buttons["erase-go"].label, "すべての記録を削除"); tap("erase-go"); yes("削除", "uk-ask-all"); tap("erase-back"); XCTAssertTrue(app.buttons["erase-back"].waitForNonExistence(timeout: 10)); tap("close")
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20)); XCTAssertTrue(today.hasSuffix("覚えた 0"), today)
    }

    /// "コア": the five groups, a drawing with its phrases, one with its words, one with sentences, and the questions with a miss.
    func testH_Core() throws {
        open()
        func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
        // The row of groups moves sideways, so the one to tap may be outside the screen.
        func group(_ i: Int) {
            let g = app.buttons["core-group-\(i)"]; XCTAssertTrue(g.waitForExistence(timeout: 20))
            let w = app.windows.firstMatch.frame, mid = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width / 2, dy: g.frame.midY))
            for _ in 0..<4 {
                let d: CGFloat = g.frame.minX < 0 ? 140 : g.frame.maxX > w.width ? -140 : 0
                if d == 0 { break }
                mid.press(forDuration: 0.05, thenDragTo: mid.withOffset(CGVector(dx: d, dy: 0))); usleep(600_000)
            }
            tap("core-group-\(i)")
        }
        tap("tab-3"); XCTAssertTrue(el("core-in").waitForExistence(timeout: 30)); shot("k1-prepositions")
        app.swipeUp(); shot("k1-prepositions-2")
        for i in 1..<5 { group(i); shot("k2-group-\(i)") }
        group(0); tap("core-off"); XCTAssertTrue(el("item-get off").waitForExistence(timeout: 20)); shot("k3-off")
        tap("item-get off") ; XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("k3-get-off"); tap("close")
        app.swipeUp(); shot("k3-off-2")
        tap("core-back"); tap("core-through"); shot("k3-through"); tap("core-back")
        group(2); tap("core-trans-"); shot("k4-trans"); tap("item-transport"); shot("k4-transport"); tap("close"); tap("core-back")
        group(1); tap("core-however"); shot("k5-however"); tap("core-back")
        group(0); tap("core-on"); tap("core-quiz")
        // Which drawing is asked for stands in the identifier of the sentence.
        var missed = false, n = 0
        while !app.buttons["core-end"].exists, n < 14 {
            let ask = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'ask-'")).firstMatch
            XCTAssertTrue(ask.waitForExistence(timeout: 20)); let w = String(ask.identifier.dropFirst(4)); n += 1
            shot("k6-ask-\(n)")  // the gap stands at the start, inside or at the end of a line
            if !missed {
                shot("k6-question")
                let wrong = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'pick-' AND identifier != %@", "pick-" + w)).firstMatch
                wrong.tap(); XCTAssertTrue(app.buttons["core-next"].waitForExistence(timeout: 10)); shot("k6-wrong"); usleep(500_000); tap("core-next"); missed = true; continue
            }
            tap("pick-" + w); XCTAssertTrue(app.buttons["core-next"].waitForExistence(timeout: 10)); if n == 2 { shot("k6-right") }
            usleep(500_000); tap("core-next"); usleep(500_000)
        }
        XCTAssertEqual(app.staticTexts["core-score"].label, "8 / 9 正解"); shot("k7-score"); tap("core-end"); tap("core-back")
        XCTAssertFalse(app.staticTexts["覚えた図"].exists)
        // The quiz over the whole group: ten different drawings, then ten more that have not been asked yet.
        var seen = Set<String>()
        tap("core-quiz-all"); shot("k7-all")
        for round in 0..<2 {
            for _ in 0..<10 {
                let ask = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'ask-'")).firstMatch
                XCTAssertTrue(ask.waitForExistence(timeout: 20)); let w = String(ask.identifier.dropFirst(4)); XCTAssertTrue(seen.insert(w).inserted, "\(w) came twice")
                tap("pick-" + w); XCTAssertTrue(app.buttons["core-next"].waitForExistence(timeout: 10)); usleep(500_000); tap("core-next"); usleep(500_000)
            }
            XCTAssertEqual(app.staticTexts["core-score"].label, "10 / 10 正解"); shot("k7-all-score-\(round)"); tap(round == 0 ? "core-more" : "core-end")
        }
        XCTAssertTrue(app.buttons["core-quiz-all"].waitForExistence(timeout: 20)); shot("k7-list-again")

        // The owner looks at these drawings too, in a pile of their own.
        tap("tab-0"); app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("check"); tap("check-core")
        let card = el("check-card"), rest = app.staticTexts["check-rest"]
        XCTAssertTrue(card.waitForExistence(timeout: 20)); shot("k8-check")
        XCTAssertEqual(rest.label, "残り 250")
        card.swipeRight(); sleep(1); XCTAssertEqual(rest.label, "残り 249"); shot("k8-check-2")
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.93)).tap(); XCTAssertTrue(app.buttons["note-save"].waitForExistence(timeout: 10)); app.typeText("abc"); shot("k8-note"); tap("note-save")
        sleep(1); XCTAssertEqual(rest.label, "残り 248"); tap("check-list"); shot("k9-fix"); tap("folder-ok"); shot("k9-ok")
    }

    /// The name is there after a restart, can be changed in the settings, and a long one stays in its line.
    func test2_Name() throws {  // before anything is bought
        open(); app.terminate(); open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0")
        hello(""); XCTAssertFalse(app.textFields["name"].exists)
        func change(_ to: String, _ pic: String) {
            app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("name-row")
            let f = app.textFields["name"]; XCTAssertTrue(f.waitForExistence(timeout: 20)); XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 20))
            for _ in 0..<4 where app.buttons["name-set"].isEnabled { app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 24)) }  // some of a fast row of keys get lost
            XCTAssertFalse(app.buttons["name-set"].isEnabled)
            app.typeText(to); shot(pic); tap("name-set"); XCTAssertTrue(app.buttons["name-set"].waitForNonExistence(timeout: 20)); tap("close")
            XCTAssertTrue(app.buttons["close"].waitForNonExistence(timeout: 20)); shot(pic + "-home")
        }
        // Ten letters are the most: with more the button stays gray, and nothing is cut.
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("name-row"); XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 20))
        app.typeText("Alexandria Smith"); sleep(1); XCTAssertFalse(app.buttons["name-set"].isEnabled); shot("n0-over"); tap("back"); tap("close")
        change("さくらんぼだいすきで", "n1-long"); hello("さくらんぼだいすきで")
        change("ユイ", "n2-short"); hello("ユイ")
        // The first line of the page about Plus, for the book with one of the longest names.
        tap("book"); tap("book-toefl/4"); tap("set"); tap("crown"); XCTAssertTrue(app.buttons["plus-back"].waitForExistence(timeout: 20)); shot("n3-plus-toefl"); tap("plus-back")
        tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
    }

    /// A word is asked with its sentence and four drawings every time it comes back. After the answer the page waits for a tap.
    func testK_Forms() throws {
        app.launchEnvironment["FIRST"] = "transaction"
        for (d, day) in [(30, "first"), (31, "second"), (34, "third")] {
            app.terminate(); app.launchEnvironment["DAYS"] = "\(d)"; open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("start")
            XCTAssertEqual(word, "transaction")
            XCTAssertTrue(app.staticTexts["example"].exists)
            XCTAssertTrue(app.buttons["pic-transaction"].label.hasPrefix("絵")); shot("k-" + day)
            right(now: "k-right-" + day); tap("close"); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 10))
        }
        app.terminate(); app.launchEnvironment["FIRST"] = nil; app.launchEnvironment["STAY"] = nil; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("start")
        let id = word, c = count; tap("pic-" + id); XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 10)); sleep(7); shot("k-time")
        XCTAssertEqual(count, c, "the page turned by itself")
        tap("next"); wait("the tap did not turn the page") { app.staticTexts["count"].exists && count != c }
        tap("close")
    }

    /// The books: one to pick, then the two wheels. Each of them turns the other.
    func testL_Books() throws {
        open()
        func n(_ i: String) -> XCUIElement { app.descendants(matching: .any)[i].firstMatch }
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("book"); shot("q0-books"); app.swipeUp(); shot("q1-books-2"); app.swipeUp(); shot("q2-books-3")
        app.swipeDown(); app.swipeDown(); tap("book-toefl/4"); XCTAssertTrue(app.buttons["set"].waitForExistence(timeout: 10)); shot("q3-plan")
        // More words, fewer days: the right wheel goes the other way.
        tap("n-15"); sleep(1); XCTAssertTrue(n("d-153").isHittable); shot("q4-15")
        tap("d-230"); sleep(2); XCTAssertTrue(n("n-10").isHittable); shot("q5-days")
        tap("books-0"); shot("q6-back"); tap("book-toeic/500"); tap("n-10"); sleep(1); tap("set"); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
    }

    /// The page that asks for the name, as at the first start, on both sizes.
    func test1_Name() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        for s in ["", "-se"] {
            app.terminate(); app.launchArguments = ["-user.name", ""]; app.launchEnvironment["SMALL"] = s.isEmpty ? nil : "1"; app.launch()
            XCTAssertTrue(app.textFields["name"].waitForExistence(timeout: 60)); sleep(2); shot("n0" + s); app.typeText("ユイ\n"); sleep(1); shot("n1" + s)
        }
    }

    /// The calendar and the coins with two days of learning, in the light look and in navy with another accent color.
    func test1_Record() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); app.terminate(); app.launchEnvironment["OLD"] = "1"
        app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-2"); sleep(4); shot("rec-light"); tap("tab-0")
        tap("設定"); app.swipeUp(); tap("plus-test"); app.buttons["Plus にする"].firstMatch.tap(); sleep(1); app.swipeDown()
        tap("look"); app.buttons["ネイビー"].firstMatch.tap(); sleep(1); tap("accent"); tap("tone-85CED1"); tap("back"); tap("close"); tap("tab-2"); sleep(4); shot("rec-navy")
        tap("tab-0"); tap("設定"); tap("accent"); tap("tone-FFD21F"); tap("back"); tap("look"); app.buttons["ライト"].firstMatch.tap(); sleep(1)
        app.swipeUp(); tap("plus-test"); app.buttons["自動"].firstMatch.tap(); sleep(1); tap("close")
        app.launchEnvironment["OLD"] = nil
    }

    /// The book of 英検2級 and its last words.
    func test1_Eiken() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0"); tap("book"); tap("book-eiken/2"); sleep(1); shot("k0-book"); tap("set")
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20)); sleep(1); shot("k1-home"); tap("tab-1")
        for w in ["realization", "unwilling", "tenure"] {
            tap("find"); app.typeText(w + "\n"); tap("row-" + w); sleep(1); shot("k2-" + w); tap("close"); app.buttons["入力を削除"].firstMatch.tap()
        }
        tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
    }

    /// The books of the upper levels and some of their words.
    func test1_Wide() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0")
        for (b, ws) in [("toefl/5", []), ("ielts/7", []), ("daigaku/4", []), ("daigaku/5", []), ("toefl/6", []), ("ielts/8", []), ("eiken/pre1", []), ("eiken/1", (ProcessInfo.processInfo.environment["WORDS"] ?? "").split(separator: " ").map(String.init))] {
            tap("book"); sleep(1); shot("w3-" + b.replacingOccurrences(of: "/", with: "-")); tap("book-" + b); sleep(1); shot("w0-" + b.replacingOccurrences(of: "/", with: "-")); tap("set")
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20)); sleep(1); shot("w1-" + b.replacingOccurrences(of: "/", with: "-"))
            if ws.isEmpty { continue }
            tap("tab-1")
            for w in ws { tap("find"); app.typeText(w + "\n"); tap("row-" + w); sleep(1); shot("w2-" + w); tap("close"); app.buttons["入力を削除"].firstMatch.tap() }
            tap("tab-0")
        }
        tap("start"); sleep(4); shot("w4-quiz")
    }

    /// Every row of the words that came last, and the core pages with new drawings.
    func test1_New() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-0"); tap("book"); tap("book-eiken/2"); tap("set")
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20)); tap("tab-3")
        for w in ["behind", "in front of", "beyond", "within"] {
            let c = app.descendants(matching: .any)["core-" + w].firstMatch
            for _ in 0..<8 where !(c.exists && c.isHittable && c.frame.midY < app.windows.firstMatch.frame.height * 0.74) { app.swipeUp(velocity: .slow) }  // not under the button of the quiz
            tap("core-" + w); sleep(1); shot("n0-" + w); tap("core-back")
        }
        tap("tab-1"); let first = app.buttons["row-miniature"], last = app.buttons["row-chew"]
        let some = app.buttons.matching(NSPredicate(format: "identifier IN %@", "row-miniature row-prose row-stapler row-thrill row-illusion row-customize row-funk row-illustrate row-prophecy row-bundle row-litigation row-cleanliness row-captive row-functionality row-moody row-roar row-unwilling row-sensor row-broadband row-ghetto row-manipulate row-trait row-albeit row-continental row-navigate row-rehearsal row-suspend row-coordination row-mortality row-transparency row-chaotic row-goodwill row-rash row-transmit row-escort row-casually".components(separatedBy: " "))).firstMatch
        for _ in 0..<70 where !some.exists { app.swipeUp(velocity: 4000) }
        for _ in 0..<30 where !first.exists { app.swipeDown() }
        XCTAssertTrue(first.exists); let a = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.78)), z = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.3))
        for i in 0..<30 {
            shot(String(format: "n1-%02d", i)); if last.exists && last.isHittable { break }
            a.press(forDuration: 0.05, thenDragTo: z, withVelocity: 900, thenHoldForDuration: 0.15)
        }
        XCTAssertTrue(last.exists)
        tap("tab-0"); tap("book"); tap("book-toeic/500"); tap("set")
    }

    /// The days from before the numbers were kept are in the chart too.
    func test1_Old() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); app.terminate()
        app.launchEnvironment["OLD"] = "1"; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("tab-2")
        func has(_ t: String) -> Bool { app.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH %@", t)).firstMatch.waitForExistence(timeout: 10) }
        let ok = has("新しい単語10語、復習0語") && has("新しい単語5語、復習9語")
        sleep(3); shot("old-record"); app.swipeUp(); sleep(1); shot("old-record-low"); app.launchEnvironment["OLD"] = nil; XCTAssertTrue(ok)
        app.terminate(); app.launchEnvironment["SEED"] = "0"; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); app.launchEnvironment["SEED"] = nil  // the next test finds no words
    }

    /// The first page on both sizes. The circle keeps its size when an advertisement comes.
    func test1_Home() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        func look(_ n: String, _ e: [String: String], _ wait: UInt32 = 1) -> CGFloat {
            app.terminate(); for x in ["SEED", "PER", "ADS", "SMALL"] { app.launchEnvironment[x] = e[x] }
            app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); sleep(wait); shot("h-" + n)
            return app.staticTexts["today"].frame.width
        }
        func plus(_ t: String) { tap("設定"); app.swipeUp(); tap("plus-test"); app.buttons[t].firstMatch.tap(); sleep(1); tap("close") }
        plus("Plus にする")
        for (n, k) in [("dark", "2"), ("cream", "3"), ("forest", "6")] { app.launchArguments = ["-look", k]; _ = look(n, ["SEED": "180"]) }
        app.launchArguments = []
        for (n, hex) in [("blue", "2137BF"), ("pink", "DFA0BE"), ("yellow", "FFD21F")] { tap("設定"); tap("accent"); tap("tone-" + hex); tap("back"); tap("close"); sleep(1); shot("h-" + n) }
        _ = look("first", ["SEED": "0"]); _ = look("many", ["SEED": "26", "PER": "100"]); _ = look("lit", ["SEED": "180"])
        let big = look("day", ["SEED": "26", "PER": "10"]), little = look("se", ["SEED": "26", "SMALL": "1"])
        _ = look("day", ["SEED": "26"]); tap("days"); XCTAssertTrue(app.staticTexts["連続日数"].waitForExistence(timeout: 10)); shot("h-days"); tap("tab-0")
        plus("無料にする")
        for (n, size, e) in [("ad", big, ["SEED": "26", "ADS": "1"]), ("ad-se", little, ["SEED": "26", "ADS": "1", "SMALL": "1"])] {
            for _ in 0..<3 {  // the advertisement at the start covers the page now and then
                let w = look(n, e, 8); if app.buttons["start"].isHittable { XCTAssertEqual(w, size, accuracy: 1, n); break }
            }
        }
        _ = look("free", ["SEED": "26"]); tap("tab-2"); sleep(1); shot("h-free-record"); tap("tab-0"); plus("自動")
    }

    /// The books and the color of the icon, on the first page, in the settings and on the home screen.
    func test1_Icon() throws {
        Self.icon = "E9F056"
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); app.launchEnvironment["SEED"] = "26"; if let r = ProcessInfo.processInfo.environment["REMOTE"] { app.launchEnvironment["REMOTE"] = r }
        func plus(_ t: String) { tap("設定"); app.swipeUp(); tap("plus-test"); app.buttons[t].firstMatch.tap(); sleep(1); tap("close") }
        app.terminate(); app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); plus("Plus にする"); sleep(1); shot("k0-home")
        tap("book"); sleep(1); shot("k1-shelf"); app.swipeUp(); sleep(1); shot("k2-shelf"); tap("books-1"); sleep(1); shot("k3-plan"); tap("back")
        tap("設定"); sleep(1); shot("k4-settings"); tap("icon"); sleep(1); shot("k5-icon"); tap("icon-1E1E20"); sleep(2); shot("k7-changed")
        let ok = app.buttons["OK"], sb = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["OK"]; if ok.exists { ok.tap() } else if sb.exists { sb.tap() }; sleep(1); shot("k7-black"); tap("back")
        sleep(1); shot("k8-settings"); tap("close"); sleep(1); shot("k9-home"); XCUIDevice.shared.press(.home); sleep(3); shot("ka-screen")
        app.activate(); tap("設定"); tap("pics"); sleep(1); shot("kb-menu"); app.buttons["モノクロ"].firstMatch.tap(); sleep(1); shot("kb-settings"); tap("close"); sleep(1); shot("kb-home-mono")
        tap("設定"); tap("pics"); app.buttons["カラー"].firstMatch.tap(); sleep(1); tap("close"); sleep(1); shot("kb-home-color")
        for (n, hex) in [("blue", "2137BF"), ("pink", "DFA0BE"), ("yellow", "FFD21F")] { tap("設定"); tap("accent"); tap("tone-" + hex); sleep(1); shot("kb-accent-" + n); tap("back"); tap("close"); sleep(1); shot("kb-" + n) }
        plus("無料にする"); tap("設定"); tap("pics"); app.buttons["カラー"].firstMatch.tap(); sleep(2); shot("kb-free-buy"); tap("plus-back")
        tap("accent"); tap("tone-2137BF"); XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); tap("plus-back"); sleep(1); shot("kb-accent-free"); tap("back")
        tap("icon"); tap("icon-FFD21F"); sleep(2); if ok.exists { ok.tap() } else if sb.exists { sb.tap() }
        sleep(1); tap("back"); tap("close"); app.terminate(); app.launchArguments = ["-look", "2"]; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); plus("Plus にする"); sleep(1); shot("kc-dark"); tap("book"); sleep(1); shot("kd-shelf-dark"); tap("back"); plus("自動"); app.terminate(); app.launchArguments = []; app.launch()
    }

    func test1_Look() throws {  // the other looks need Plus
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        func look(_ t: String) { app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("look"); if t == "ダーク" { shot("r0-menu") }; app.buttons[t].firstMatch.tap(); sleep(1); shot("r1-settings-" + t); tap("close") }
        tap("設定"); app.swipeUp(); tap("plus-test"); app.buttons["Plus にする"].firstMatch.tap(); sleep(1); tap("close")
        look("ダーク"); shot("r2-home"); tap("book"); shot("r3-books"); tap("books-1"); shot("r4-plan"); tap("back")
        tap("tab-1"); shot("r5-list"); app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'row-'")).firstMatch.tap(); XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 10)); shot("r6-word"); tap("close")
        tap("tab-2"); shot("r7-record"); tap("tab-0"); tap("設定"); tap("plus-row"); XCTAssertTrue(app.buttons["plus-back"].waitForExistence(timeout: 20)); shot("r8-plus"); app.swipeUp(); app.swipeUp(); sleep(1); shot("r8b-plus"); tap("plus-back"); tap("close")
        tap("tab-3"); shot("r9-core"); tap("core-on"); shot("r10-core-on"); tap("core-back"); tap("core-quiz-all"); shot("r11-quiz"); app.buttons["core-close"].firstMatch.tap()
        tap("tab-0"); tap("start"); XCTAssertTrue(app.staticTexts["word"].waitForExistence(timeout: 20)); shot("r12-question"); tap("skip"); usleep(600_000); shot("r13-card"); tap("close")
        look("自動"); look("ライト"); tap("設定"); app.swipeUp(); tap("plus-test"); app.buttons["自動"].firstMatch.tap(); sleep(1); tap("close")
    }

    /// An account from its first day to its last, with a Firebase on this machine: made, seen on a new phone, wrong password, another person, deleted.
    func testI_Account() throws {
        XCTAssertNotNil(ProcessInfo.processInfo.environment["CLOUD"], "no Firebase on this machine")
        let a = "a\(Int(Date.now.timeIntervalSince1970))@example.com", b = "b" + a.dropFirst()
        app.launchEnvironment["CLOUD"] = "emulator"
        // iOS asks "Save Password?" over the app, a moment after the page with the password has closed. It is not in the recordings, and nothing below it can be pressed.
        let notNow = app.buttons.matching(NSPredicate(format: "label IN %@", ["Not Now", "今はしない"])).firstMatch
        func answer(within s: TimeInterval) { 
            guard notNow.waitForExistence(timeout: s) else { return }
            for _ in 0..<4 { sleep(1); if notNow.exists { notNow.tap() }; if notNow.waitForNonExistence(timeout: 4) { return } }  // a press while it still slides in is lost
            XCTFail("the question about the password stays")
        }
        func tap(_ id: String) {
            let e = app.descendants(matching: .any)[id].firstMatch
            XCTAssertTrue(e.waitForExistence(timeout: 20), "no \(id)")
            if !e.isHittable { answer(within: 5) }
            e.tap()
        }
        func start(fresh: Bool = false) {
            app.terminate(); app.launchEnvironment["FRESH"] = fresh ? "1" : nil; open()
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); app.launchEnvironment["FRESH"] = nil
        }
        func settings() { tap("設定"); XCTAssertTrue(app.buttons["account"].waitForExistence(timeout: 20)) }
        func enter(_ mail: String, _ password: String, new: Bool = false, _ name: String? = nil) {
            tap("account"); if let name { shot(name) }
            if new { tap("account-other"); if let name { shot(name + "-new") } }
            tap("mail"); app.typeText(mail); tap("password"); app.typeText(password)
            if let name { shot(name + "-typed") }
            tap("account-go")
        }
        /// The row in the settings, once the page of the account is gone. What it says is printed if it is something else.
        func signed(_ mail: String) {
            let row = app.buttons["account"], back = app.buttons["account-back"]
            for _ in 0..<60 { if !back.exists, row.exists, row.label.contains(mail) { if mail != "未ログイン" { answer(within: 6) }; return }; usleep(500_000) }
            print("ROW", row.exists ? row.label : "-", "| hittable", row.isHittable, "| page", back.exists, "\n", app.debugDescription)
            XCTFail("the row of the account does not say \(mail)")
        }
        func learned(_ n: Int) { wait("not \(n) words") { today.hasSuffix("覚えた \(n)") } }

        start(fresh: true); tap("book"); tap("book-toeic/600"); tap("set"); learned(0)
        tap("start"); for i in 0..<3 { tap("skip"); wait("no next") { app.staticTexts["count"].exists }; if i == 2 { usleep(800_000) } }; tap("close"); learned(3)
        settings(); shot("s0-settings"); enter(a, "secret12", new: true, "s1"); signed(a); shot("s2-settings-in")
        tap("account"); XCTAssertTrue(app.staticTexts["account-mail"].waitForExistence(timeout: 10)); shot("s3-account"); tap("account-back"); tap("close")
        sleep(8)  // it goes up a few seconds after the change

        // A new phone: empty, then everything is there, the book too.
        start(fresh: true); tap("book"); tap("book-toeic/500"); tap("set"); learned(0); settings()
        enter(a, "wrong-one", "s4"); XCTAssertTrue(app.staticTexts["account-message"].waitForExistence(timeout: 20)); shot("s5-wrong"); tap("account-back"); answer(within: 6)
        enter(a, "secret12"); signed(a); tap("close"); tap("book"); tap("book-toeic/600"); tap("set"); learned(3); shot("s6-new-phone")
        tap("start"); tap("skip"); wait("no next") { app.staticTexts["count"].exists }; usleep(800_000); tap("close"); learned(4); sleep(8)

        // Out: the record stays. Another person starts with nothing, and the first one gets everything back.
        settings(); tap("account"); tap("sign-out"); shot("s7-out"); app.alerts.buttons["ログアウト"].firstMatch.tap()
        signed("未ログイン"); tap("close"); learned(4)
        settings(); enter(b, "secret34", new: true); signed(b); tap("close"); tap("book"); tap("book-toeic/600"); tap("set"); learned(0)
        settings(); tap("account"); tap("sign-out"); app.alerts.buttons["ログアウト"].firstMatch.tap(); signed("未ログイン")
        enter(a, "secret12"); signed(a); tap("close"); tap("book"); tap("book-toeic/600"); tap("set"); learned(4)

        // Gone from the cloud, still on this phone. The account cannot be used any more.
        settings(); tap("account"); tap("delete-account"); shot("s8-delete"); app.alerts.buttons["削除"].firstMatch.tap()
        signed("未ログイン"); shot("s9-deleted")
        enter(a, "secret12"); XCTAssertTrue(app.staticTexts["account-message"].waitForExistence(timeout: 20)); tap("account-back"); answer(within: 6); tap("close"); learned(4)
        app.terminate(); app.launchEnvironment["CLOUD"] = nil
    }

    /// One account with a password and with Apple. Deleting it needs Apple's code, so the page before it has to ask Apple: with the password it would only come back.
    @MainActor func testJ_Both() async throws {
        XCTAssertNotNil(ProcessInfo.processInfo.environment["CLOUD"], "no Firebase on this machine")
        let mail = "j\(Int(Date.now.timeIntervalSince1970))@example.com"
        func ask(_ what: String, _ body: [String: Any]) async throws -> [String: Any] {
            var r = URLRequest(url: URL(string: "http://localhost:9099/identitytoolkit.googleapis.com/v1/accounts:\(what)?key=demo")!)
            r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type"); r.httpBody = try JSONSerialization.data(withJSONObject: body)
            return try JSONSerialization.jsonObject(with: await URLSession.shared.data(for: r).0) as? [String: Any] ?? [:]
        }
        let made = try await ask("signUp", ["email": mail, "password": "secret12", "returnSecureToken": true])
        let apple = #"{"sub":"apple-\#(mail)","email":"\#(mail)","email_verified":true}"#.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        let both = try await ask("signInWithIdp", ["idToken": made["idToken"] as? String ?? "", "postBody": "providerId=apple.com&id_token=" + apple, "requestUri": "http://localhost", "returnSecureToken": true])
        XCTAssertEqual(both["localId"] as? String, made["localId"] as? String, "\(both)")

        app.launchEnvironment["CLOUD"] = "emulator"; app.launchEnvironment["FRESH"] = "1"; open()
        let notNow = app.buttons.matching(NSPredicate(format: "label IN %@", ["Not Now", "今はしない"])).firstMatch
        func tap(_ id: String) {
            let e = app.descendants(matching: .any)[id].firstMatch
            XCTAssertTrue(e.waitForExistence(timeout: 20), "no \(id)")
            if !e.isHittable, notNow.waitForExistence(timeout: 5) { notNow.tap() }
            e.tap()
        }
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        tap("設定"); tap("account"); tap("mail"); app.typeText(mail); tap("password"); app.typeText("secret12"); tap("account-go")
        XCTAssertTrue(app.buttons["account-back"].waitForNonExistence(timeout: 30), "not signed in")
        if notNow.waitForExistence(timeout: 20) { notNow.tap(); XCTAssertTrue(notNow.waitForNonExistence(timeout: 10)) }
        tap("account"); sleep(1); tap("delete-account")
        let yes = app.alerts.buttons["削除"].firstMatch
        XCTAssertTrue(yes.waitForExistence(timeout: 20), "no question before deleting"); yes.tap()
        XCTAssertTrue(app.staticTexts["アカウントを削除する前に本人確認をします。"].waitForExistence(timeout: 20)); shot("j1-proof")
        XCTAssertFalse(app.secureTextFields["proof-password"].exists, "the password does not give Apple's code")
        XCTAssertTrue(app.descendants(matching: .any)["apple"].firstMatch.exists, "no button of Apple")
        app.terminate(); app.launchEnvironment["CLOUD"] = nil; app.launchEnvironment["FRESH"] = nil
    }

    /// The first page in its looks and accent colors, and with an advertisement. ios/tools/homes.py puts these pictures on the page about Plus.
    func testP_Homes() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        func plus(_ t: String) { tap("設定"); app.swipeUp(); tap("plus-test"); app.buttons[t].firstMatch.tap(); sleep(1); tap("close") }
        plus("Plus にする")
        app.launchEnvironment["SEED"] = "1130"; app.launchEnvironment["PER"] = "10"
        for (n, k) in [("light", "1"), ("cream", "3"), ("navy", "4"), ("forest", "6")] {
            app.terminate(); app.launchArguments = ["-look", k]; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); sleep(1); shot("home-" + n)
        }
        app.terminate(); app.launchArguments = ["-look", "1"]; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        for (n, hex) in [("aqua", "85CED1"), ("blue", "2137BF"), ("orange", "FF5C34"), ("pink", "DFA0BE")] { tap("設定"); tap("accent"); tap("tone-" + hex); tap("back"); tap("close"); sleep(1); shot("home-" + n) }
        plus("無料にする"); app.launchEnvironment["ADS"] = "1"
        for _ in 0..<3 {
            app.terminate(); app.launch(); let strip = app.descendants(matching: .any).matching(identifier: "ad-strip").firstMatch
            if strip.waitForExistence(timeout: 40), app.buttons["start"].isHittable { sleep(2); print("STRIP", strip.frame); shot("home-ad"); break }
        }
        app.launchEnvironment["ADS"] = nil
    }

    /// The two pages of the introduction on both sizes. Works only on a fresh simulator.
    func testQ_Intro() throws { try XCTSkipIf(Self.asked); little = true; open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)) }

    /// The first start on a telephone from America and from Germany: both pages, the name and the home screen, up to the first question.
    func testQ_US() throws { try west("en", "en_US") }
    func testQ_DE() throws { try west("de", "de_DE") }
    private func west(_ language: String, _ place: String) throws {
        try XCTSkipIf(Self.asked)
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", place]
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); shot("w1-home-" + place)
        tap("start"); XCTAssertTrue(app.staticTexts["word"].waitForExistence(timeout: 20)); sleep(1); shot("w2-first-" + place)
    }

    /// The page about Plus on both sizes, with the free days that App Store Connect gives. Every line of the table is seen at once.
    func testP_Plus() throws {
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        for (n, small) in [("", nil), ("-se", "1")] {
            app.terminate(); app.launchEnvironment["SMALL"] = small; app.launch(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
            tap("crown"); XCTAssertTrue(app.buttons["plus-next"].waitForExistence(timeout: 20)); shot("u1" + n)
            app.swipeUp(velocity: .slow); sleep(1); shot("u1c" + n); app.swipeUp(); app.swipeUp(); sleep(1); shot("u1b" + n); tap("plus-next")
            wait("no price") { app.buttons["plus-buy"].exists && app.buttons["plus-buy"].isEnabled }
            shot("u2" + n); XCTAssertTrue(app.staticTexts["plus-trial"].label.hasPrefix("3日間無料、その後"), app.staticTexts["plus-trial"].label)
            tap("plus-all"); shot("u3" + n); tap("com.artemis.illustan.plus.monthly"); XCTAssertFalse(app.staticTexts["plus-trial"].exists); shot("u3b" + n)
        }
    }

    /// One drawing refused, one put off, and both drawn anew on the website: the new ones are in the two folders, and the first to be looked at.
    func test1_Check() throws {
        let web = URL.temporaryDirectory.appending(path: "web-\(UUID().uuidString)"), fm = FileManager.default
        try fm.createDirectory(at: web.appending(path: "p"), withIntermediateDirectories: true)
        func index(_ pics: [String: String]) throws { try JSONSerialization.data(withJSONObject: ["pics": pics]).write(to: web.appending(path: "index.json")) }
        try index([:]); app.launchEnvironment["REMOTE"] = web.path
        open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("設定"); tap("check")
        let card = app.descendants(matching: .any)["check-card"].firstMatch, rest = app.staticTexts["check-rest"]
        XCTAssertTrue(card.waitForExistence(timeout: 20))
        func left() -> Int { Int(rest.label.filter(\.isNumber)) ?? -1 }
        func row() -> String { String(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'check-' AND label CONTAINS '20'")).firstMatch.identifier.dropFirst(6)) }
        let n = left(), a = card.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.4))
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.93)).tap(); XCTAssertTrue(app.buttons["note-save"].waitForExistence(timeout: 10)); app.typeText("abc"); tap("note-save"); wait("fix") { left() == n - 1 }
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: -260, dy: 0))); wait("later") { left() == n - 2 }; shot("q0-next")
        tap("check-list"); sleep(1); shot("q1-fix"); let fix = row(); tap("folder-later"); sleep(1); shot("q2-later"); let later = row(); tap("list-back"); tap("check-close")
        XCTAssertFalse(fix.isEmpty || later.isEmpty || fix == later, "\(fix) \(later)")
        var pics: [String: String] = [:]
        for (id, d) in [(fix, "S111111ff|30|r|r||M100 100L500 500M500 100L100 500"), (later, "S111111ff|30|r|r||M100 300L500 300M300 100L300 500")] {
            let h = String(SHA256.hash(data: Data(d.utf8)).map { String(format: "%02x", $0) }.joined().prefix(16)); pics[id] = h
            try Data(d.utf8).write(to: web.appending(path: "p/\(h).txt"))
        }
        try index(pics)
        tap("check"); wait("the new drawings are not in the pile") { left() == n }; sleep(1); shot("q3-first")
        tap("check-list"); sleep(1); XCTAssertEqual(row(), fix); shot("q4-fix"); tap("folder-later"); sleep(1); XCTAssertEqual(row(), later); shot("q5-later"); tap("list-back")
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 260, dy: 0))); wait("approved") { left() == n - 1 }; shot("q6-second"); tap("check-close")
        app.launchEnvironment["REMOTE"] = nil; try? fm.removeItem(at: web)
    }

    /// The owner looks through the drawings: right, left, a tap; closing the note changes nothing; the three folders.
    func testF_Check() throws {
        // The same website as in testD: otherwise the words under "time" change between the two launches, and its card rightly comes back.
        if let r = ProcessInfo.processInfo.environment["REMOTE"] { app.launchEnvironment["REMOTE"] = r }
        open()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("check")
        let card = app.descendants(matching: .any)["check-card"].firstMatch, rest = app.staticTexts["check-rest"]
        XCTAssertTrue(card.waitForExistence(timeout: 20)); shot("c1-card")
        let picture = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)), words = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.93))
        XCTAssertEqual(card.value as? String, "白黒"); picture.tap(); wait("no color") { card.value as? String == "カラー" }; shot("c1b-color")
        XCTAssertFalse(app.buttons["note-save"].exists); picture.tap(); wait("still color") { card.value as? String == "白黒" }; picture.tap(); wait("no color again") { card.value as? String == "カラー" }
        func left() -> Int { Int(rest.label.filter(\.isNumber)) ?? -1 }
        let n = left(), names = [card.label]
        XCTAssertGreaterThan(n, 4000)
        words.tap(); XCTAssertTrue(app.buttons["note-save"].waitForExistence(timeout: 10)); app.typeText("abc"); shot("c2-note"); tap("note-close")
        XCTAssertTrue(app.buttons["note-save"].waitForNonExistence(timeout: 10)); XCTAssertEqual(left(), n); XCTAssertEqual([card.label], names)
        words.tap(); XCTAssertTrue(app.buttons["note-save"].waitForExistence(timeout: 10)); app.typeText(" def"); tap("note-save"); wait("not saved") { left() == n - 1 }
        let a = card.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.4))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 260, dy: 0))); wait("right") { left() == n - 2 }; wait("the next card is in color") { card.value as? String == "白黒" }
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: -260, dy: 0))); wait("left") { left() == n - 3 }
        card.swipeRight(); wait("swipe") { left() == n - 4 }
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 60, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.5); sleep(1); XCTAssertEqual(left(), n - 4)
        tap("check-list"); shot("c3-fix"); XCTAssertTrue(app.staticTexts["abc def"].exists || app.buttons.matching(NSPredicate(format: "label CONTAINS 'abc def'")).firstMatch.exists)
        tap("folder-later"); shot("c4-later"); tap("folder-ok"); shot("c5-ok")
        XCTAssertGreaterThan(Int(app.buttons["folder-ok"].label.filter(\.isNumber)) ?? 0, 50, "the ones approved before are missing")
        app.swipeUp(velocity: .slow); shot("c5b-ok-before"); app.swipeDown(); app.swipeDown(); usleep(500_000)
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'check-' AND label CONTAINS '20'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["未確認に戻す"].firstMatch.waitForExistence(timeout: 10)); shot("c6-change"); app.buttons["未確認に戻す"].firstMatch.tap(); tap("list-back")
        wait("not back") { left() == n - 3 }
        app.terminate(); open(); XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
        app.descendants(matching: .any)["設定"].firstMatch.tap(); tap("check"); wait("not kept") { left() == n - 3 }
    }

    /// Three days in a row: nothing on the first, the page with the share button from the second, the question for a rating on any day, the first too.
    func testG_Streak() throws {
        for d in 0..<4 {
            app.terminate(); app.launchEnvironment["DAYS"] = "\(10 + d)"; app.launchEnvironment["RATE"] = d == 0 || d == 3 ? "1" : nil; open()
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60)); tap("book"); tap("book-toeic/500"); tap("set"); tap("start")
            var n = 0
            while !app.buttons["finish"].exists, !app.buttons["to-streak"].exists, n < 150 { app.buttons["skip"].tap(); usleep(500_000); n += 1 }
            if d == 0 { XCTAssertTrue(app.buttons["finish"].exists); shot("g0-first-day") }
            if d == 0 || d == 3 { sleep(5); shot("g\(d)-rating"); continue }
            shot("g\(d)-finished"); tap("to-streak")
            XCTAssertTrue(app.staticTexts["streak"].waitForExistence(timeout: 10)); XCTAssertEqual(app.staticTexts["streak"].label, "\(d + 1)日連続"); shot("g\(d)-streak")
            if d == 1 { tap("share"); sleep(4); shot("g1-share") }
        }
        app.terminate(); app.launch(); XCTAssertTrue(app.buttons["days"].waitForExistence(timeout: 60)); sleep(9); shot("g3-home")
    }

    /// The longest idiom, meaning and example of a book still fit.
    func testC_Long() throws {
        open()
        for (book, ids) in [("toeic/860", [("first-come", "on-a-first-come-first-served-basis"), ("absence of", "in-the-absence-of")]), ("toeic/600", [("advance", "advance")])] {
            tap("tab-0"); tap("book"); tap("book-" + book); tap("set"); tap("tab-1")
            for (find, id) in ids {
                tap("find"); app.typeText(find + "\n")
                tap("row-" + id); shot("21-long-" + id); tap("close")
                app.buttons["入力を削除"].firstMatch.tap()
            }
        }
    }
}

/// The screens for the pictures on the App Store.
final class StoreTest: Screens {
    func testStore() throws {
        // Only words whose drawing the owner has approved: the word, then the four choices.
        let quiz = ["loud,stroke,loud,success,threat"] + ["reluctant", "unwavering", "stroke", "success", "possible", "university", "final", "level", "threat", "justice", "proof", "memorable"].map { "\($0),\($0),scan,plug,fax" }
        for q in quiz {
            let w = String(q.prefix { $0 != "," })
            app.terminate(); app.launchEnvironment["QUIZ"] = q; open()
            XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 60))
            if w == "loud" { tap("book"); XCTAssertTrue(app.buttons["back"].waitForExistence(timeout: 10)); shot("books"); tap("back"); tap("tab-1"); shot("list"); tap("tab-0") }
            tap("start"); XCTAssertTrue(app.staticTexts["word"].waitForExistence(timeout: 20))
            if w == "loud" { shot("question") }
            tap("pic-" + w)
            if w == "loud" { shot("circle") }
            app.terminate(); app.launchEnvironment["CARD"] = w; open()
            XCTAssertTrue(app.buttons["close"].waitForExistence(timeout: 20)); shot("word-" + w); app.launchEnvironment["CARD"] = nil
        }
    }
}
