import FirebaseFirestore
import Foundation

@MainActor
final class ProfileService: ObservableObject {
    static let shared = ProfileService()

    @Published private(set) var me: UserProfile?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private var cache: [String: UserProfile] = [:]
    private var listener: ListenerRegistration?
    private let db = Firestore.firestore()

    private init() {}

    // MARK: - 自分

    func start(uid: String) {
        stop()
        me = UserProfile(id: uid, displayName: "みずき", avatarSymbol: "pawprint.fill", birthYear: 1999, gender: .undisclosed, ageVerifiedAt: .distantPast)
    }

    func stop() {
        listener?.remove()
        listener = nil
        me = nil
        cache = [:]
    }

    func save(_ profile: UserProfile) async {
        me = profile
    }

    // MARK: - 他人

    func profile(of uid: String) async -> UserProfile? {
        if let p = Gallery.people[uid] { return p }
        if let cached = cache[uid] { return cached }
        guard let snap = try? await db.collection("users").document(uid).getDocument(),
              let data = snap.data(),
              let p = UserProfile(id: uid, dictionary: data)
        else { return nil }
        cache[uid] = p
        return p
    }

    func cachedProfile(of uid: String) -> UserProfile? { cache[uid] }

    @discardableResult
    func deleteEverything(uid: String) async -> Bool {
        do {
            let mine = try await db.collection("users").document(uid)
                .collection("friends").getDocuments()
            for doc in mine.documents {
                let peer = doc.documentID
                try await db.collection("users").document(peer)
                    .collection("friends").document(uid).delete()
                try await doc.reference.delete()
            }

            for field in ["from", "to"] {
                let stale = try await db.collection("friendRequests")
                    .whereField(field, isEqualTo: uid).getDocuments()
                for doc in stale.documents { try await doc.reference.delete() }
            }

            try await db.collection("users").document(uid)
                .collection("private").document("push").delete()

            try await db.collection("users").document(uid).delete()
            return true
        } catch {
            errorMessage = "データを削除できませんでした。通信環境を確認してください。"
            return false
        }
    }
}
