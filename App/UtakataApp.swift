import FirebaseCore
import FirebaseMessaging
import SwiftUI
import UIKit

@main
struct UtakataApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        WindowGroup {
            if let s = UserDefaults.standard.string(forKey: "screen") { Gallery(name: s).preferredColorScheme(.dark) } else { RootView() }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        if Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil {
            FirebaseApp.configure()
        } else {
            assertionFailure("GoogleService-Info.plist が App/ に置かれていません")
        }
        return true
    }

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("[push] APNs 登録に失敗: \(error.localizedDescription)")
    }
}

struct Gallery: View {
    let name: String
    @StateObject private var session = CallSession()
    @State private var ready = false

    static func person(_ id: String, _ n: String, _ a: String, _ y: Int, _ g: Gender) -> UserProfile {
        UserProfile(id: id, displayName: n, avatarSymbol: a, birthYear: y, gender: g, ageVerifiedAt: .distantPast)
    }
    static let people = ["a": person("a", "ぽんちゃん", "cloud.fill", 2003, .male), "b": person("b", "そら", "headphones", 1998, .female),
                         "c": person("c", "みけ", "pawprint.fill", 2001, .female)]

    var body: some View {
        ZStack { if ready { view } }.tint(Color.utaAccentSoft).task { prepare(); ready = true }
    }

    private func prepare() {
        UserDefaults.standard.set("gallery_1", forKey: "uid")
        AuthService.shared.start()
        ProfileService.shared.start(uid: "gallery_1")
        session.glimpse = PeerGlimpse(uid: "a", ageBand: "20代", gender: .male, displayName: "ぽんちゃん", avatarSymbol: "cloud.fill")
        let now = Date()
        if name == "friends" {
            FriendService.shared.friends = [Friend(id: "b", since: now)]
            FriendService.shared.talked = [TalkedPeer(id: "a", dictionary: ["name": "ぽんちゃん", "avatarSymbol": "cloud.fill", "lastTalkedAt": now.timeIntervalSince1970 - 90000])]
            FriendService.shared.incoming = [FriendRequest(from: "c", to: "gallery_1")]
        }
        if name == "history" {
            HistoryStore.shared.records = [CallRecord(id: "1", startedAt: now.addingTimeInterval(-900), endedAt: now.addingTimeInterval(-300), peerId: "a", peerName: "ぽんちゃん", peerAvatar: "cloud.fill",
                lines: [.init(id: "1", mine: false, text: "こんばんは", at: now)])]
        }
        if name == "blocked" { BlockStore.shared.block("a") } else { BlockStore.shared.unblockAll() }
        if name == "ring" { session.stage = .matching; session.isRingingFriend = true; session.ringingName = "そら" }
        if name.hasPrefix("call") {
            session.stage = .call; session.isDirectCall = true
            session.messages = [CallMessage(sender: .partner, text: "こんばんは"), CallMessage(sender: .me, text: "こんばんは。今日は寒いですね"), CallMessage(sender: .partner, text: "")]
            session.partnerSpeaking = true
            if name == "call-ask" { session.voice.state = .requesting }
            if name == "call-in" { session.voice.state = .incoming }
            if name == "call-on" { session.voice.state = .active; session.messages.removeLast(); session.partnerSpeaking = false }
        }
    }

    @ViewBuilder private var view: some View {
        switch name {
        case "home": HomeView(session: session, endedNote: nil)
        case "tutorial": TutorialView(isFirstTime: true)
        case "age": AgeGateView()
        case "profile": NavigationStack { ProfileEditView(isFirstTime: true) }
        case "guide": NavigationStack { GuidelinesView() }
        case "settings": NavigationStack { SettingsView() }
        case "friends", "nofriends": NavigationStack { FriendListView { _, _, _ in } }
        case "history", "nohistory": NavigationStack { HistoryListView() }
        case "blocked": NavigationStack { BlockedUsersView() }
        case "points": NavigationStack { PointsView() }
        case "report": ReportSheet { _, _ in }
        case "incoming": IncomingCallView(session: session)
        case "ring", "search": MatchingView(session: session)
        case "found": MatchFoundView(session: session)
        default: CallView(session: session)
        }
    }
}
