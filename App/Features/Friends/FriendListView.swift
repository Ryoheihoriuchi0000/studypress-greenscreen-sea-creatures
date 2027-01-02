import SwiftUI

struct FriendListView: View {
    @ObservedObject private var friends = FriendService.shared
    @ObservedObject private var profiles = ProfileService.shared
    let onCallFriend: (String, _ name: String?, _ withVoice: Bool) -> Void

    @State private var loaded: [String: UserProfile] = [:]

    var body: some View {
        ZStack {
            UtaBackground()

            if friends.friends.isEmpty && friends.incoming.isEmpty && talkedOnly.isEmpty {
                empty
            } else {
                List {
                    if !friends.incoming.isEmpty {
                        Section {
                            ForEach(friends.incoming) { request in
                                requestRow(request)
                                    .listRowBackground(Color.utaBgCard)
                            }
                        } header: {
                            Text("フレンド申請")
                                .font(.utaCaption(12))
                                .foregroundStyle(Color.utaAccentSoft)
                        }
                    }

                    Section {
                        ForEach(friends.friends) { friend in
                            friendRow(friend)
                                .listRowBackground(Color.utaBgCard)
                        }
                        .onDelete { offsets in
                            let targets = offsets.map { friends.friends[$0].id }
                            Task { for t in targets { await friends.remove(friend: t) } }
                        }
                    } header: {
                        if !friends.friends.isEmpty {
                            Text("フレンド")
                                .font(.utaCaption(12))
                                .foregroundStyle(Color.utaTextSecondary)
                        }
                    }

                    if !talkedOnly.isEmpty {
                        Section {
                            ForEach(talkedOnly) { peer in
                                talkedRow(peer)
                                    .listRowBackground(Color.utaBgCard)
                            }
                            .onDelete { offsets in
                                let targets = offsets.map { talkedOnly[$0].id }
                                Task { for t in targets { await friends.removeTalked(t) } }
                            }
                        } header: {
                            Text("話した人")
                                .font(.utaCaption(12))
                                .foregroundStyle(Color.utaTextSecondary)
                        } footer: {
                            Text("30日呼ばないと一覧から消えます。")
                                .font(.utaCaption(11))
                                .foregroundStyle(Color.utaTextMuted)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("フレンド")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .task(id: friends.friends.map(\.id).joined()) { await loadProfiles() }
        .task(id: friends.incoming.map(\.from).joined()) { await loadProfiles() }
    }

    private var talkedOnly: [TalkedPeer] {
        friends.talked.filter { !friends.isFriend($0.id) }
    }

    // MARK: - 行

    private func talkedRow(_ peer: TalkedPeer) -> some View {
        HStack(spacing: 12) {
            AvatarView(symbol: peer.avatarSymbol, name: peer.name ?? "", seed: peer.id)

            VStack(alignment: .leading, spacing: 3) {
                Text(peer.name ?? "名前のない相手")
                    .font(.utaBody(15))
                    .foregroundStyle(Color.utaTextPrimary)
                Text(Self.talkedAt.string(from: peer.lastTalkedAt) + "に話しました")
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
            }

            Spacer()

            Menu {
                Button {
                    onCallFriend(peer.id, peer.name, true)
                } label: {
                    Label("声で話す", systemImage: "phone.fill")
                }
                Button {
                    onCallFriend(peer.id, peer.name, false)
                } label: {
                    Label("文字だけで話す", systemImage: "bubble.left.and.bubble.right.fill")
                }
            } label: {
                Image(systemName: "phone.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.utaTextPrimary)
                    .frame(width: 38, height: 38)
                    .background(Color.utaAccent)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }

    private static let talkedAt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日"
        return f
    }()

    private func friendRow(_ friend: Friend) -> some View {
        let p = loaded[friend.id]
        return HStack(spacing: 12) {
            AvatarView(symbol: p?.avatarSymbol, name: p?.displayName ?? "", seed: friend.id)

            VStack(alignment: .leading, spacing: 3) {
                Text(p?.displayName ?? "読み込み中…")
                    .font(.utaBody(15))
                    .foregroundStyle(Color.utaTextPrimary)
                Text(detail(p))
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
            }

            Spacer()

            Menu {
                Button {
                    onCallFriend(friend.id, p?.displayName, true)
                } label: {
                    Label("声で話す", systemImage: "phone.fill")
                }
                Button {
                    onCallFriend(friend.id, p?.displayName, false)
                } label: {
                    Label("文字だけで話す", systemImage: "bubble.left.and.bubble.right.fill")
                }
            } label: {
                Image(systemName: "phone.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.utaTextPrimary)
                    .frame(width: 38, height: 38)
                    .background(Color.utaAccent)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }

    private func requestRow(_ request: FriendRequest) -> some View {
        let p = loaded[request.from]
        return HStack(spacing: 12) {
            AvatarView(symbol: p?.avatarSymbol, name: p?.displayName ?? "", seed: request.from)

            VStack(alignment: .leading, spacing: 3) {
                Text(p?.displayName ?? "名前のない相手")
                    .font(.utaBody(15))
                    .foregroundStyle(Color.utaTextPrimary)
                Text("フレンド申請が届いています")
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
            }

            Spacer()

            HStack(spacing: 8) {
                Button {
                    Task { await friends.decline(request) }
                } label: {
                    Text("拒否")
                        .font(.utaCaption(13))
                        .foregroundStyle(Color.utaTextSecondary)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Color.utaSurface)
                        .clipShape(Capsule())
                }
                Button {
                    Task { await friends.accept(request) }
                } label: {
                    Text("承認")
                        .font(.utaCaption(13))
                        .foregroundStyle(Color.utaTextPrimary)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Color.utaAccent)
                        .clipShape(Capsule())
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }

    private func detail(_ p: UserProfile?) -> String {
        guard let p else { return "" }
        let age = p.age.map { "\($0)歳" } ?? "年齢非公開"
        return p.gender == .undisclosed ? age : "\(age)・\(p.gender.label)"
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Color.utaTextMuted)
            Text("まだフレンドがいません")
                .font(.utaBody(15))
                .foregroundStyle(Color.utaTextSecondary)
            Text("話した相手は「話した人」として残ります。\nフレンドは申請して承認されると並びます")
                .font(.utaCaption(12))
                .foregroundStyle(Color.utaTextMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    private func loadProfiles() async {
        let ids = Set(friends.friends.map(\.id)).union(friends.incoming.map(\.from))
        for id in ids where loaded[id] == nil {
            loaded[id] = await profiles.profile(of: id)
        }
    }
}
