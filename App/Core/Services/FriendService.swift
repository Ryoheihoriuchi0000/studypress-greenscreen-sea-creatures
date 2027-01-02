import FirebaseFirestore
import Foundation

@MainActor
final class FriendService: ObservableObject {
    static let shared = FriendService()

    @Published private(set) var friends: [Friend] = []
    @Published private(set) var talked: [TalkedPeer] = []
    @Published private(set) var incoming: [FriendRequest] = []
    @Published private(set) var outgoing: [FriendRequest] = []
    @Published var errorMessage: String?

    private var uid: String?
    private var listeners: [ListenerRegistration] = []
    private let db = Firestore.firestore()

    private init() {}

    var pendingCount: Int { incoming.count }

    func start(uid: String) {
        stop()
        self.uid = uid
        if true { return }

        listeners.append(
            db.collection("users").document(uid).collection("friends")
                .addSnapshotListener { [weak self] snap, _ in
                    Task { @MainActor in
                        self?.friends = (snap?.documents ?? []).map {
                            Friend(id: $0.documentID,
                                   since: Date(timeIntervalSince1970: $0.data()["since"] as? Double ?? 0))
                        }.sorted { $0.since > $1.since }
                    }
                }
        )

        listeners.append(
            db.collection("users").document(uid).collection("talked")
                .addSnapshotListener { [weak self] snap, _ in
                    Task { @MainActor in
                        guard let self else { return }
                        let all = (snap?.documents ?? [])
                            .map { TalkedPeer(id: $0.documentID, dictionary: $0.data()) }
                        let (live, dead) = (all.filter { !$0.isExpired }, all.filter { $0.isExpired })
                        self.talked = live.sorted { $0.lastTalkedAt > $1.lastTalkedAt }
                        for peer in dead { Task { await self.removeTalked(peer.id) } }
                    }
                }
        )

        listeners.append(
            db.collection("friendRequests")
                .whereField("to", isEqualTo: uid)
                .whereField("status", isEqualTo: FriendRequest.Status.pending.rawValue)
                .addSnapshotListener { [weak self] snap, _ in
                    Task { @MainActor in
                        self?.incoming = (snap?.documents ?? [])
                            .compactMap { FriendRequest(id: $0.documentID, dictionary: $0.data()) }
                            .sorted { $0.createdAt > $1.createdAt }
                    }
                }
        )

        listeners.append(
            db.collection("friendRequests")
                .whereField("from", isEqualTo: uid)
                .whereField("status", isEqualTo: FriendRequest.Status.pending.rawValue)
                .addSnapshotListener { [weak self] snap, _ in
                    Task { @MainActor in
                        self?.outgoing = (snap?.documents ?? [])
                            .compactMap { FriendRequest(id: $0.documentID, dictionary: $0.data()) }
                    }
                }
        )
    }

    func stop() {
        listeners.forEach { $0.remove() }
        listeners = []
        friends = []
        talked = []
        incoming = []
        outgoing = []
        uid = nil
    }

    // MARK: - 判定

    func isFriend(_ peer: String) -> Bool { friends.contains { $0.id == peer } }
    func hasTalked(with peer: String) -> Bool { talked.contains { $0.id == peer } }
    func hasOutgoing(to peer: String) -> Bool { outgoing.contains { $0.to == peer } }
    func incomingRequest(from peer: String) -> FriendRequest? { incoming.first { $0.from == peer } }

    // MARK: - 操作

    func send(to peer: String) async {
        guard let uid, uid != peer, !isFriend(peer) else { return }

        if let mutual = incomingRequest(from: peer) {
            await accept(mutual)
            return
        }

        let request = FriendRequest(from: uid, to: peer)
        do {
            try await db.collection("friendRequests").document(request.id)
                .setData(request.dictionary, merge: true)
            await NotifyService.send(.friendRequest, to: peer)
        } catch {
            errorMessage = "申請を送れませんでした"
        }
    }

    func accept(_ request: FriendRequest) async {
        guard let uid, request.to == uid else { return }
        let now = Date().timeIntervalSince1970
        let batch = db.batch()
        batch.setData(["since": now],
                      forDocument: db.collection("users").document(uid)
                          .collection("friends").document(request.from))
        batch.setData(["since": now],
                      forDocument: db.collection("users").document(request.from)
                          .collection("friends").document(uid))
        batch.updateData(["status": FriendRequest.Status.accepted.rawValue],
                         forDocument: db.collection("friendRequests").document(request.id))
        do {
            try await batch.commit()
            await NotifyService.send(.friendAccepted, to: request.from)
        } catch {
            errorMessage = "承認に失敗しました"
        }
    }

    func decline(_ request: FriendRequest) async {
        do {
            try await db.collection("friendRequests").document(request.id)
                .updateData(["status": FriendRequest.Status.declined.rawValue])
        } catch {
            errorMessage = "操作に失敗しました"
        }
    }

    func remove(friend peer: String) async {
        guard let uid else { return }
        let batch = db.batch()
        batch.deleteDocument(db.collection("users").document(uid)
            .collection("friends").document(peer))
        batch.deleteDocument(db.collection("users").document(peer)
            .collection("friends").document(uid))
        batch.deleteDocument(db.collection("friendRequests")
            .document(FriendRequest.makeID(from: uid, to: peer)))
        batch.deleteDocument(db.collection("friendRequests")
            .document(FriendRequest.makeID(from: peer, to: uid)))
        try? await batch.commit()
    }

    // MARK: - 話した相手

    func removeTalked(_ peer: String) async {
        guard let uid else { return }
        try? await db.collection("users").document(uid)
            .collection("talked").document(peer).delete()
    }
}
