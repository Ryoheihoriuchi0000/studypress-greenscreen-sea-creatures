import Foundation

enum AppConfig {

    // MARK: - 中継サーバー

    static let relayURL: URL = {
        #if DEBUG
        if let s = UserDefaults.standard.string(forKey: "relayURL"),
           let u = URL(string: s) {
            return u
        }
        #if targetEnvironment(simulator)
        return URL(string: "ws://127.0.0.1:8787")!
        #else
        return URL(string: "ws://moshimoji.local:8787")!
        #endif
        #else
        return URL(string: "wss://relay.example.com")!
        #endif
    }()

    static let relayHTTPURL: URL = {
        var c = URLComponents(url: relayURL, resolvingAgainstBaseURL: false)
        c?.scheme = relayURL.scheme == "wss" ? "https" : "http"
        return c?.url ?? relayURL
    }()

    // MARK: - 接続

    static let reconnectGrace: TimeInterval = 5.0

    static let backgroundGrace: TimeInterval = 180

    static let reconnectRetryInterval: TimeInterval = 0.8

    // MARK: - 通報バッファ

    static let reportBufferWindow: TimeInterval = 180

    // MARK: - リアル通話（WebRTC）

    struct IceServer {
        let urls: [String]
        let username: String?
        let credential: String?
    }

    static let iceServers: [IceServer] = {
        var servers = [
            IceServer(urls: ["stun:stun.l.google.com:19302",
                             "stun:stun1.l.google.com:19302"],
                      username: nil, credential: nil)
        ]
        let d = UserDefaults.standard
        if let url = d.string(forKey: "turnURL") {
            servers.append(IceServer(urls: [url],
                                     username: d.string(forKey: "turnUser"),
                                     credential: d.string(forKey: "turnPass")))
        }
        return servers
    }()

    static let voiceRequestTimeout: TimeInterval = 30

    // MARK: - 広告

    static let adsEnabled = true

    // MARK: - 姉妹アプリ

    static let showsSisterApp = true

    enum AdUnit {
        #if DEBUG
        static let interstitial = "ca-app-pub-3940256099942544/4411468910"
        static let banner = "ca-app-pub-3940256099942544/2934735716"
        #else
        static let interstitial = "ca-app-pub-3940256099942544/4411468910"
        static let banner = "ca-app-pub-3940256099942544/2934735716"
        #endif
    }

    static let interstitialEveryNCalls = 10

    // MARK: - 表示

    static let visibleMessageLimit = 200

    static let consentTimeout = 14
}
