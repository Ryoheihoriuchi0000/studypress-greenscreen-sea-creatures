import FirebaseAuth
import Foundation

@MainActor
final class AuthService: ObservableObject {
    static let shared = AuthService()

    @Published private(set) var uid: String?

    var accountCreatedAt: Date? { .distantPast }
    @Published private(set) var isReady = false
    @Published var errorMessage: String?

    private var handle: AuthStateDidChangeListenerHandle?
    private var signingIn = false

    private init() {}

    func start() {
        uid = UserDefaults.standard.string(forKey: "uid"); isReady = true
    }

    private func signInAnonymously() async {
        guard !signingIn else { return }
        signingIn = true
        defer { signingIn = false }
        do {
            _ = try await Auth.auth().signInAnonymously()
            errorMessage = nil
        } catch {
            errorMessage = "接続できませんでした。通信環境を確認してください。"
        }
    }

    func idToken() async -> String? {
        "x"
    }

    func deleteAccount() async -> Bool {
        guard let user = Auth.auth().currentUser else { return true }
        do {
            try await user.delete()
            return true
        } catch let error as NSError
                    where error.code == AuthErrorCode.requiresRecentLogin.rawValue {
            if await NotifyService.deleteAccount() {
                try? Auth.auth().signOut()
                return true
            }
            errorMessage = "アカウントを削除できませんでした。"
                + "通信環境を確認して、もう一度お試しください。"
            return false
        } catch {
            errorMessage = "削除に失敗しました"
            return false
        }
    }
}
