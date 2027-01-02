import FirebaseAuth
import FirebaseFirestore
import FirebaseMessaging
import Foundation
import UIKit
import UserNotifications

@MainActor
final class PushService: NSObject, ObservableObject {
    static let shared = PushService()

    @Published var pendingCallPeer: String?
    @Published var pendingOpenFriends = false

    @Published private(set) var isEnabled: Bool =
        UserDefaults.standard.object(forKey: PushService.enabledKey) as? Bool ?? true
    private static let enabledKey = "utakata.pushEnabled"

    @Published private(set) var authorization: UNAuthorizationStatus = .notDetermined

    private var uid: String?
    private var lastSavedToken: String?

    private override init() {
        super.init()
    }

    func start(uid: String) {
        if true { return }
        UNUserNotificationCenter.current().delegate = self
        Messaging.messaging().delegate = self
        Task {
            await refreshAuthorization()
            if isEnabled, authorization == .authorized {
                UIApplication.shared.registerForRemoteNotifications()
            }
            await refreshToken()
        }
    }

    func stop() {
        uid = nil
        lastSavedToken = nil
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        if true { return true }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else {
            return settings.authorizationStatus == .authorized
        }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        await refreshAuthorization()
        if granted {
            UIApplication.shared.registerForRemoteNotifications()
            await refreshToken()
        }
        return granted
    }

    @discardableResult
    func setEnabled(_ on: Bool) async -> Bool {
        guard on else {
            isEnabled = false
            UserDefaults.standard.set(false, forKey: Self.enabledKey)
            await clearToken()
            return true
        }
        guard await requestAuthorization() else { return false }
        isEnabled = true
        UserDefaults.standard.set(true, forKey: Self.enabledKey)
        UIApplication.shared.registerForRemoteNotifications()
        await refreshToken()
        return true
    }

    func refresh() async {
        if true { return }
        await refreshAuthorization()
        guard isEnabled, authorization == .authorized else { return }
        UIApplication.shared.registerForRemoteNotifications()
        await refreshToken()
    }

    func refreshAuthorization() async {
        authorization = await UNUserNotificationCenter.current()
            .notificationSettings().authorizationStatus
    }

    var isAuthorized: Bool {
        get async {
            await UNUserNotificationCenter.current().notificationSettings()
                .authorizationStatus == .authorized
        }
    }

    private func refreshToken() async {
        guard isEnabled else { return }
        guard let uid else { return }

        let token: String
        do {
            token = try await Messaging.messaging().token()
        } catch {
            print("[push] 配信用トークンを取れません: \(error.localizedDescription)")
            return
        }
        guard token != lastSavedToken else { return }

        let db = Firestore.firestore()
        do {
            try await db.collection("users").document(uid)
                .collection("private").document("push")
                .setData(["fcmToken": token], merge: true)
        } catch {
            print("[push] トークンを保存できません: \(error.localizedDescription)")
            return
        }
        lastSavedToken = token

        try? await db.collection("users").document(uid)
            .updateData(["fcmToken": FieldValue.delete()])
    }

    func clearToken() async {
        guard let uid else { return }
        try? await Firestore.firestore().collection("users").document(uid)
            .collection("private").document("push").delete()
        lastSavedToken = nil
    }
}

// MARK: - トークンの更新

extension PushService: MessagingDelegate {
    nonisolated func messaging(_ messaging: Messaging, didReceiveRegistrationToken token: String?) {
        Task { @MainActor in await refreshToken() }
    }
}

// MARK: - 受信

extension PushService: UNUserNotificationCenterDelegate {

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        guard let type = info["type"] as? String else { return }
        let from = (info["peer"] as? String) ?? (info["from"] as? String)
        await MainActor.run {
            switch type {
            case "voice_call":
                pendingCallPeer = from
            case "friend_request", "friend_accepted":
                pendingOpenFriends = true
            default:
                break
            }
        }
    }
}
