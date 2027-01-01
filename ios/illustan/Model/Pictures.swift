import CryptoKit
import Foundation
import Observation

/// The drawings and the words under them. They come with the app, and the ones changed since are taken from the website when the app opens.
/// Without a connection, or when anything about a download is wrong, the drawing that came with the app stays.
@MainActor @Observable
final class Pictures {
    static let shared = Pictures()
    private static let server: URL = {
        #if DEBUG
        if let p = ProcessInfo.processInfo.environment["REMOTE"] { return URL(fileURLWithPath: p, isDirectory: true) }  // the test plays the website with a folder
        #endif
        return URL(string: "https://ryoheihoriuchi0000.github.io/roze/1/")!
    }()
    private struct Index: Codable { var pics: [String: String]; var more: String?; var core: String?; var ads: Bool?; var adsEvery: Int?; var adFreeHours: Double?; var gift: [Span]? }
    /// From when to when, in seconds since 1970; without "to" it goes on.
    struct Span: Codable, Equatable, Sendable { let from: Double; var to: Double? }

    /// Word id -> hash of the newer drawing that is already on this device.
    private var newer: [String: String] = [:]
    /// The words under the drawings and the colors, when the website has newer ones.
    private var extra: (hash: String, all: [String: More])?
    /// The drawings of "コア" with their words, when the website has newer ones.
    private(set) var cores: [CoreGroup]?
    @ObservationIgnored private var coreHash: String?
    /// The switch for the advertisements: on, unless the index of the website says "ads": false. The last answer is kept on this device.
    private(set) var ads = true
    /// One in how many times the app is opened there is an advertisement: "adsEvery" in the index of the website. 1: every time, 0: never.
    private(set) var adsEvery = 2
    /// Hours without advertisements after the app came to this device: "adFreeHours" in the index of the website.
    private(set) var adFreeHours = 24.0
    /// Whoever got the app for the first time in one of these has Plus for good: "gift" in the index of the website, turned on and off with ios/tools/gift.js. Without it nobody gets anything.
    private(set) var gift: [Span] = []
    private(set) var changes = 0  // counts up whenever a drawing or the words under it became newer
    @ObservationIgnored private var lastCheck = Date.distantPast
    @ObservationIgnored private var busy = false
    private let dir: URL
    private let session: URLSession

    private init() {
        var d = URL.applicationSupportDirectory.appending(path: "pics")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        var r = URLResourceValues()
        r.isExcludedFromBackup = true
        try? d.setResourceValues(r)
        dir = d
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 20
        c.httpMaximumConnectionsPerHost = 6
        session = URLSession(configuration: c)
        if let data = try? Data(contentsOf: dir.appending(path: "index.json")), var i = try? JSONDecoder().decode(Index.self, from: data) {
            // After an update the pictures in the app are the newer ones: those of the version before are not put in front of them.
            let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
            if UserDefaults.standard.string(forKey: "pics.app") != v {
                i.pics = [:]; i.more = nil; i.core = nil
                if (try? JSONEncoder().encode(i).write(to: dir.appending(path: "index.json"), options: .atomic)) != nil { UserDefaults.standard.set(v, forKey: "pics.app") }
            }
            use(i)
        } else { UserDefaults.standard.set(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "", forKey: "pics.app") }
    }

    /// Two words with the same key show the same drawing.
    func key(_ w: Word) -> String { newer[w.id] ?? "\(w.o)" }
    func text(_ w: Word) -> Data {
        if let h = newer[w.id], let d = try? Data(contentsOf: file(h)) { return d }
        return bundled(w)
    }
    private func bundled(_ w: Word) -> Data { Library.shared.pics.subdata(in: w.o ..< w.o + w.l) }
    private nonisolated func file(_ h: String) -> URL { dir.appending(path: h + ".txt") }
    private nonisolated static func hash(_ d: Data) -> String { String(SHA256.hash(data: d).map { String(format: "%02x", $0) }.joined().prefix(16)) }

    private func more(_ w: Word) -> More? { if let e = extra { e.all[w.id] } else { Library.shared.more[w.id] } }
    var version: String { extra?.hash ?? "" }
    func note(_ w: Word) -> String? { more(w)?.n }
    func approved(_ w: Word) -> Bool { more(w)?.a == true }
    /// Line of the drawing -> its color. Empty when the colors were made for another version of the drawing.
    func colors(_ w: Word, _ drawing: Data) -> [Int: Substring] {
        guard let m = more(w), let c = m.c, m.h == String(Self.hash(drawing).prefix(8)) else { return [:] }
        return Dictionary(c.split(separator: ",").compactMap { p in
            let q = p.split(separator: ":")
            return q.count == 2 ? Int(q[0]).map { ($0, q[1]) } : nil
        }, uniquingKeysWith: { $1 })
    }

    /// Keeps what the index lists, is not already in the app, and is here in full.
    private func use(_ i: Index) {
        if ads != (i.ads ?? true) { ads = i.ads ?? true }
        adsEvery = max(0, i.adsEvery ?? 2)
        adFreeHours = max(0, i.adFreeHours ?? 24)
        if gift != i.gift ?? [] { gift = i.gift ?? [] }
        var n: [String: String] = [:]
        for (id, h) in i.pics {
            guard let w = Library.shared.word(id), FileManager.default.fileExists(atPath: file(h).path), Self.hash(bundled(w)) != h else { continue }
            n[id] = h
        }
        if n != newer { newer = n; changes += 1 }
        if let h = i.more, h != extra?.hash, let d = try? Data(contentsOf: file(h)), let a = try? JSONDecoder().decode([String: More].self, from: d) { extra = (h, a); changes += 1 }
        if let h = i.core, h != coreHash, h != Self.bundledCore, let d = try? Data(contentsOf: file(h)), let g = CoreGroup.checked(d) { coreHash = h; cores = g; changes += 1 }
    }

    private static let bundledCore = Bundle.main.url(forResource: "core", withExtension: "json").flatMap { try? Data(contentsOf: $0) }.map(hash)
    /// Asks the website for newer drawings, at most once in ten minutes, or at once ("now").
    func refresh(now: Bool = false) async {
        guard !busy, now || Date.now.timeIntervalSince(lastCheck) > 600 else { return }
        busy = true
        defer { busy = false }
        guard let data = await get("index.json"), var i = try? JSONDecoder().decode(Index.self, from: data),
              (Array(i.pics.values) + [i.more, i.core].compactMap { $0 }).allSatisfy({ $0.count == 16 && $0.allSatisfy(\.isHexDigit) }) else { return }
        var want = Set(i.pics.compactMap { id, h -> String? in
            guard let w = Library.shared.word(id), !FileManager.default.fileExists(atPath: file(h).path), Self.hash(bundled(w)) != h else { return nil }
            return h
        })
        if let h = i.more, !FileManager.default.fileExists(atPath: file(h).path) { want.insert(h) }
        if let h = i.core, h != Self.bundledCore, !FileManager.default.fileExists(atPath: file(h).path) { want.insert(h) }
        var whole = true
        await withTaskGroup(of: Bool.self) { g in
            for h in want {
                g.addTask {
                    guard let d = await self.get("p/\(h).txt"), Self.hash(d) == h else { return false }
                    return (try? d.write(to: self.file(h), options: .atomic)) != nil
                }
            }
            for await ok in g where !ok { whole = false }
        }
        // What did not come stays as it was until the next time: the drawing from the last time, not the older one in the app.
        if !whole {
            for (id, h) in i.pics where !FileManager.default.fileExists(atPath: file(h).path) { if let o = newer[id], let w = Library.shared.word(id), Self.hash(bundled(w)) != h { i.pics[id] = o } }
            if let h = i.more, !FileManager.default.fileExists(atPath: file(h).path) { i.more = extra?.hash }
            if let h = i.core, h != Self.bundledCore, !FileManager.default.fileExists(atPath: file(h).path) { i.core = coreHash }
        }
        try? (whole ? data : (try? JSONEncoder().encode(i)) ?? data).write(to: dir.appending(path: "index.json"), options: .atomic)
        use(i)
        let keep = Set(i.pics.values.map { $0 + ".txt" } + [(i.more ?? "") + ".txt", (i.core ?? "") + ".txt", "index.json"])
        for f in (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [] where !keep.contains(f) { try? FileManager.default.removeItem(at: dir.appending(path: f)) }
        if whole { lastCheck = .now }  // otherwise the rest is taken the next time the app opens
    }
    private func get(_ path: String) async -> Data? {
        #if DEBUG
        if Self.server.isFileURL { return try? Data(contentsOf: Self.server.appending(path: path)) }
        #endif
        guard let (d, r) = try? await session.data(from: Self.server.appending(path: path)), (r as? HTTPURLResponse)?.statusCode == 200, d.count < 8_000_000 else { return nil }
        return d
    }
}
