import AuthenticationServices
import CryptoKit
import Foundation
import SwiftUI
import FirebaseAnalytics
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore

@MainActor
final class AuthService: ObservableObject {
    @Published var user: User?
    @Published var errorMessage: String?

    @Published var needsReauth = false

    private var handle: AuthStateDidChangeListenerHandle?
    private var currentNonce: String?

    private var appleAuthCode: String?
    private var anonTask: Task<Void, Never>?

    static var isConfigured: Bool {
        (!SharedStore.isUITest || usesEmulator) && !noCloud && Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
    }

    static var noCloud: Bool {
        #if DEBUG

        #if targetEnvironment(simulator)
        if !UserDefaults.standard.bool(forKey: "SpiderCloud") && !usesEmulator && !analyticsCheck { return true }
        #endif
        return UserDefaults.standard.bool(forKey: "SpiderNoCloud")
        #else
        return false
        #endif
    }

    static var analyticsCheck: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "SpiderAnalyticsCheck")
        #else
        return false
        #endif
    }

    static var usesEmulator: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "SpiderSyncEmulator")
        #else
        return false
        #endif
    }

    static func configure() {
        guard isConfigured, FirebaseApp.app() == nil else { return }
        #if DEBUG

        if usesEmulator, let options = FirebaseOptions.defaultOptions() {
            options.googleAppID = "1:1234567890:ios:0123456789abcdef"
            FirebaseApp.configure(options: options)

            Analytics.setAnalyticsCollectionEnabled(false)
            Auth.auth().useEmulator(withHost: "localhost", port: 9099)
            return
        }
        #endif
        FirebaseApp.configure()
        #if DEBUG

        Analytics.setAnalyticsCollectionEnabled(!usesEmulator)
        #endif
        if usesEmulator { Auth.auth().useEmulator(withHost: "localhost", port: 9099) }
    }

    init() {
        guard Self.isConfigured else { return }
        user = Auth.auth().currentUser
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            MainActor.assumeIsolated {
                self?.user = user

                if user == nil { Task { [weak self] in await self?.ensureAnonymous() } }
                else { PlatformUse.record() }
            }
        }
    }

    deinit {
        if let handle { Auth.auth().removeStateDidChangeListener(handle) }
    }

    var isSignedIn: Bool {
        #if DEBUG
        if Self.shotEmail != nil { return true }
        #endif
        return user != nil && user?.isAnonymous == false
    }
    var email: String? {
        #if DEBUG
        if let e = Self.shotEmail { return e }
        #endif
        return user?.email
    }

    #if DEBUG

    static var shotEmail: String? { UserDefaults.standard.string(forKey: "SpiderShotEmail") }
    #endif

    var syncUid: String? { !Self.analyticsCheck && user != nil && user?.isAnonymous == false ? user?.uid : nil }

    static func handOverToWidget() {

        guard isConfigured, !usesEmulator, let user = Auth.auth().currentUser, !user.isAnonymous, let options = FirebaseApp.app()?.options else {
            CloudPeek.remember(uid: nil, refresh: nil, apiKey: nil, project: nil)
            return
        }
        CloudPeek.remember(uid: user.uid, refresh: user.refreshToken, apiKey: options.apiKey, project: options.projectID)
    }

    func ensureAnonymous() async {
        guard Self.isConfigured, !Self.analyticsCheck, Auth.auth().currentUser == nil else { return }
        if let running = anonTask { await running.value; return }
        let task = Task {
            guard Auth.auth().currentUser == nil else { return }
            _ = try? await FB.value { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in
                Auth.auth().signInAnonymously(completion: done)
            }
        }
        anonTask = task
        await task.value
        anonTask = nil
    }

    func signIn(email: String, password: String) async {
        errorMessage = nil
        do {
            _ = try await FB.value { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in
                Auth.auth().signIn(withEmail: email, password: password, completion: done)
            }
        } catch {
            errorMessage = Self.message(error)
        }
    }

    func signUp(email: String, password: String) async {
        errorMessage = nil
        do {
            try await signInLinking(EmailAuthProvider.credential(withEmail: email, password: password))
        } catch {
            errorMessage = Self.message(error)
        }
    }

    private func signInLinking(_ credential: AuthCredential) async throws {
        guard let current = Auth.auth().currentUser, current.isAnonymous else {
            _ = try await FB.value { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in
                Auth.auth().signIn(with: credential, completion: done)
            }
            return
        }
        do {
            _ = try await FB.value { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in
                current.link(with: credential, completion: done)
            }

            user = Auth.auth().currentUser
        } catch let linkError as NSError {
            let fresh = linkError.userInfo[AuthErrorUserInfoUpdatedCredentialKey] as? AuthCredential
            _ = try await FB.value { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in
                Auth.auth().signIn(with: fresh ?? credential, completion: done)
            }
        }
    }

    func signOut() async {
        await SpiderSync.shared.flushPending()
        SpiderSync.shared.stop()
        try? Auth.auth().signOut()
    }

    @discardableResult
    func deleteAccount() async -> Bool {
        needsReauth = false
        guard let user = Auth.auth().currentUser, !user.isAnonymous else { return false }
        let uid = user.uid

        if signedInWithApple {
            guard appleAuthCode != nil else { needsReauth = true; return false }
        } else if !(await signedInRecently(user)) {
            needsReauth = true
            return false
        }

        SpiderSync.shared.stop()
        guard await SpiderSync.shared.deleteAllUserData(uid: uid) else {
            errorMessage = String(localized: "Couldn’t delete the data in the cloud. Check your connection and try again.", bundle: .localized)
            SpiderSync.shared.forgetCloud()
            SpiderSync.shared.start(uid: uid)
            return false
        }
        SpiderSync.shared.forgetCloud()
        await PlatformUse.delete(uid: uid)

        await PlusCloud.delete(uid: uid)
        do {

            if let code = appleAuthCode {
                appleAuthCode = nil
                try? await FB.run { done in Auth.auth().revokeToken(withAuthorizationCode: code) { done($0) } }
            }
            try await FB.run { user.delete(completion: $0) }
            return true
        } catch {

            needsReauth = Self.isRecentLoginRequired(error)
            errorMessage = needsReauth ? nil : Self.message(error)
            SpiderSync.shared.start(uid: uid)
            PlusCloud.start(uid: uid)
            return false
        }
    }

    private func signedInRecently(_ user: User) async -> Bool {
        guard let result: AuthTokenResult = try? await FB.value(timeout: 15, { (done: @escaping @Sendable (AuthTokenResult?, Error?) -> Void) in
            user.getIDTokenResult(forcingRefresh: false, completion: done)
        }) else { return false }
        return Date().timeIntervalSince(result.authDate) < 4 * 60
    }

    static func isRecentLoginRequired(_ error: Error) -> Bool {
        (error as NSError).code == AuthErrorCode.requiresRecentLogin.rawValue
    }

    var signedInWithPassword: Bool {
        #if DEBUG
        if !Self.isConfigured { return false }
        #endif
        return Auth.auth().currentUser?.providerData.contains { $0.providerID == "password" } ?? false
    }

    var signedInWithApple: Bool {
        #if DEBUG
        if !Self.isConfigured { return false }
        #endif
        return Auth.auth().currentUser?.providerData.contains { $0.providerID == "apple.com" } ?? false
    }

    func reauthenticateWithEmail(password: String) async -> Bool {
        guard let user = Auth.auth().currentUser, let email = user.email else { return false }
        let credential = EmailAuthProvider.credential(withEmail: email, password: password)
        do {
            _ = try await FB.value { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in
                user.reauthenticate(with: credential, completion: done)
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = Self.message(error)
            return false
        }
    }

    func reauthenticateApple(_ result: Result<ASAuthorization, Error>) async -> Bool {
        guard let user = Auth.auth().currentUser, let credential = appleCredential(result) else { return false }
        if case .success(let auth) = result, let cred = auth.credential as? ASAuthorizationAppleIDCredential,
           let data = cred.authorizationCode {
            appleAuthCode = String(data: data, encoding: .utf8)
        }
        do {
            _ = try await FB.value { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in
                user.reauthenticate(with: credential, completion: done)
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = Self.message(error)
            return false
        }
    }

    var signedInWithGoogle: Bool {
        #if DEBUG

        if !Self.isConfigured { return true }
        #endif
        return Auth.auth().currentUser?.providerData.contains { $0.providerID == "google.com" } ?? false
    }

    func signInWithGoogle() async {
        errorMessage = nil
        do {
            guard let credential = try await GoogleWebSignIn.shared.credential() else { return }
            try await signInLinking(credential)
        } catch {
            errorMessage = Self.message(error)
        }
    }

    func reauthenticateGoogle() async -> Bool {
        guard let user = Auth.auth().currentUser else { return false }
        do {
            guard let credential = try await GoogleWebSignIn.shared.credential() else { return false }
            _ = try await FB.value { (done: @escaping @Sendable (AuthDataResult?, Error?) -> Void) in
                user.reauthenticate(with: credential, completion: done)
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = Self.message(error)
            return false
        }
    }

    func configureAppleRequest(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Self.randomNonce()
        currentNonce = nonce
        request.requestedScopes = [.email]
        request.nonce = Self.sha256(nonce)
    }

    func handleAppleCompletion(_ result: Result<ASAuthorization, Error>) async {
        errorMessage = nil
        guard let credential = appleCredential(result) else { return }
        do { try await signInLinking(credential) }
        catch { errorMessage = Self.message(error) }
    }

    private func appleCredential(_ result: Result<ASAuthorization, Error>) -> AuthCredential? {
        switch result {
        case .failure(let error):

            if (error as? ASAuthorizationError)?.code != .canceled { errorMessage = Self.message(error) }
            return nil
        case .success(let auth):
            guard let cred = auth.credential as? ASAuthorizationAppleIDCredential, let nonce = currentNonce,
                  let token = cred.identityToken, let idToken = String(data: token, encoding: .utf8) else {
                errorMessage = String(localized: "Couldn’t log in with Apple.", bundle: .localized)
                return nil
            }
            return OAuthProvider.appleCredential(withIDToken: idToken, rawNonce: nonce, fullName: cred.fullName)
        }
    }

    private static func message(_ error: Error) -> String {
        let code = AuthErrorCode(rawValue: (error as NSError).code)
        switch code {
        case .wrongPassword, .invalidCredential, .userNotFound:
            return String(localized: "The email address or password is incorrect.", bundle: .localized)
        case .emailAlreadyInUse, .credentialAlreadyInUse:
            return String(localized: "This email address is already registered. Log in instead.", bundle: .localized)
        case .invalidEmail:
            return String(localized: "Enter a valid email address.", bundle: .localized)
        case .weakPassword:
            return String(localized: "Use a password with at least 6 characters.", bundle: .localized)
        case .networkError:
            return String(localized: "Couldn’t connect. Check your connection and try again.", bundle: .localized)
        case .tooManyRequests:
            return String(localized: "Too many attempts. Wait a while and try again.", bundle: .localized)
        default:

            return String(localized: "Something went wrong. Try again.", bundle: .localized)
        }
    }

    private static func randomNonce(length: Int = 32) -> String {
        let chars = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length
        while remaining > 0 {
            var random: UInt8 = 0
            _ = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
            if random < UInt8(chars.count) {
                result.append(chars[Int(random)])
                remaining -= 1
            }
        }
        return result
    }

    private static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

@MainActor
final class GoogleWebSignIn: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = GoogleWebSignIn()

    private var session: ASWebAuthenticationSession?

    struct Failed: Error {}

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }

    private static func random() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return base64URL(Data(bytes))
    }

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    func credential() async throws -> AuthCredential? {

        if session != nil { return nil }
        var configured = FirebaseApp.app()?.options.clientID
        #if DEBUG

        configured = configured ?? FirebaseOptions.defaultOptions()?.clientID
        #endif
        guard let clientID = configured else { throw Failed() }
        let scheme = clientID.split(separator: ".").reversed().joined(separator: ".")
        let redirect = scheme + ":/oauth2redirect"
        let verifier = Self.random()
        let state = Self.random()
        var url = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        url.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirect),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "openid email"),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge", value: Self.base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
        ]
        let page = url.url!
        defer { session = nil }
        let callback: URL? = try await withCheckedThrowingContinuation { done in
            let finish: @Sendable (URL?, Error?) -> Void = { back, error in
                if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin { done.resume(returning: nil) }
                else if let error { done.resume(throwing: error) }
                else { done.resume(returning: back) }
            }
            let new: ASWebAuthenticationSession
            if #available(iOS 17.4, *) {
                new = ASWebAuthenticationSession(url: page, callback: .customScheme(scheme), completionHandler: finish)
            } else {
                new = ASWebAuthenticationSession(url: page, callbackURLScheme: scheme, completionHandler: finish)
            }
            new.presentationContextProvider = self
            session = new
            if !new.start() { done.resume(throwing: Failed()) }
        }
        guard let callback else { return nil }
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard items.first(where: { $0.name == "state" })?.value == state,
              let code = items.first(where: { $0.name == "code" })?.value else { throw Failed() }
        var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirect),
            URLQueryItem(name: "code_verifier", value: verifier),
        ]

        request.httpBody = Data((form.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").utf8)
        let (data, _) = try await URLSession.shared.data(for: request)
        guard let body = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let idToken = body["id_token"] as? String, let accessToken = body["access_token"] as? String else { throw Failed() }
        return GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
    }
}

@MainActor
final class AdminStatus: ObservableObject {
    static let shared = AdminStatus()
    @Published private(set) var isAdmin = false

    private(set) var decided = false

    private static let confirmedKey = "spider.adminConfirmedUid"
    private init() {}

    func refresh(uid: String?) {
        guard let uid, AuthService.isConfigured else {
            set(false, decided: true)
            return
        }

        if SharedStore.appDefaults.string(forKey: Self.confirmedKey) == uid {
            PlusStore.trace("管理者（前に確かめたアカウント）")
            set(true, decided: true)
        }

        _ = SpiderSync.shared
        let ref = Firestore.firestore().document("admins/\(uid)")
        Task {
            #if DEBUG

            if let s = UserDefaults.standard.string(forKey: "SpiderAdminReadDelay"), let sec = Double(s) { try? await Task.sleep(for: .seconds(sec)) }
            #endif
            let snap: DocumentSnapshot? = try? await FB.value(timeout: 30) { (done: @escaping @Sendable (DocumentSnapshot?, Error?) -> Void) in
                ref.getDocument(source: .server, completion: done)
            }
            guard Auth.auth().currentUser?.uid == uid else { return }

            guard let snap else {
                PlusStore.trace("管理者の読み直しが返らなかった（今の値のまま）")
                return
            }
            if snap.exists {
                SharedStore.appDefaults.set(uid, forKey: Self.confirmedKey)
            } else if SharedStore.appDefaults.string(forKey: Self.confirmedKey) == uid {
                SharedStore.appDefaults.removeObject(forKey: Self.confirmedKey)
            }
            PlusStore.trace("管理者の読み直し exists=\(snap.exists)")
            set(snap.exists, decided: true)
        }
    }

    private func set(_ value: Bool, decided newDecided: Bool) {
        let wasDecided = decided
        decided = decided || newDecided
        guard value != isAdmin || wasDecided != decided else { return }
        isAdmin = value
        PlusStore.shared.applyOwnerOverride()
    }
}

@MainActor
enum PlatformUse {
    static let platform = "ios"
    private static let markKey = "platform.use.mark"
    private static var running = false

    private static let db: Firestore = {
        let store = Firestore.firestore(database: "stats")
        let settings = store.settings
        settings.cacheSettings = MemoryCacheSettings()
        if AuthService.usesEmulator {
            settings.host = "localhost:8080"
            settings.isSSLEnabled = false
        }
        store.settings = settings
        return store
    }()

    static func day(_ date: Date) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Los_Angeles") ?? .gmt
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func record() {
        guard AuthService.isConfigured, !AuthService.analyticsCheck, !running, let uid = Auth.auth().currentUser?.uid else { return }
        let now = Date()
        let today = day(now)
        let mark = uid + "|" + today
        guard SharedStore.appDefaults.string(forKey: markKey) != mark else { return }
        running = true
        let ref = db.document("platforms/" + uid)
        Task {
            defer { running = false }
            guard let snap: DocumentSnapshot = try? await FB.value(timeout: 20, { ref.getDocument(source: .server, completion: $0) }) else { return }
            let old = snap.data()
            let mine = old?[platform] as? [String: Any]
            var days = mine?["days"] as? [String] ?? []
            if !days.contains(today) { days.append(today) }
            let stamp = Timestamp(date: now)
            var data: [String: Any] = [platform: ["firstAt": mine?["firstAt"] ?? stamp, "lastAt": stamp, "days": Array(days.sorted().suffix(62))]]

            if old?["first"] == nil { data["first"] = platform }
            do {
                try await FB.run(timeout: 20) { ref.setData(data, merge: true, completion: $0) }
                SharedStore.appDefaults.set(mark, forKey: markKey)
            } catch {}
        }
    }

    static func delete(uid: String) async {
        guard AuthService.isConfigured else { return }
        let ref = db.document("platforms/" + uid)
        try? await FB.run(timeout: 15) { ref.delete(completion: $0) }
        SharedStore.appDefaults.removeObject(forKey: markKey)
    }
}
