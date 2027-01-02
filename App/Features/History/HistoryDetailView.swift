import SwiftUI

struct HistoryDetailView: View {
    let record: CallRecord

    @ObservedObject private var friends = FriendService.shared
    @ObservedObject private var blocks = BlockStore.shared
    @State private var sending = false
    @State private var sent = false

    var body: some View {
        ZStack {
            UtaBackground()

            VStack(spacing: 0) {
                if let peer = record.peerId { peerBar(peer) }

                GeometryReader { geo in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(record.lines) { line in
                            MessageBubble(text: line.text,
                                          isMine: line.mine,
                                          at: line.at,
                                          maxBubbleWidth: geo.size.width * 0.7)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                }
            }
        }
        .navigationTitle(Self.title(record.startedAt))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    @ViewBuilder
    private func peerBar(_ peer: String) -> some View {
        HStack(spacing: 11) {
            AvatarView(symbol: record.peerAvatar,
                       name: record.peerName ?? "",
                       seed: peer,
                       size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(displayName)
                    .font(.utaBody(15))
                    .foregroundStyle(Color.utaTextPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(statusLabel(peer))
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
            }

            Spacer()

            action(peer)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.utaBgCard)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.utaTextMuted.opacity(0.18))
                .frame(height: 1)
        }
    }

    private var displayName: String {
        let n = record.peerName ?? ""
        return n.isEmpty ? "名前のない相手" : n
    }

    private func statusLabel(_ peer: String) -> String {
        if blocks.ids.contains(peer) { return "ブロックしています" }
        if friends.isFriend(peer) { return "フレンドです" }
        if friends.incomingRequest(from: peer) != nil { return "相手から申請が届いています" }
        if sent || friends.hasOutgoing(to: peer) { return "申請中。相手の承認を待っています" }
        return "この通話の相手"
    }

    @ViewBuilder
    private func action(_ peer: String) -> some View {
        if blocks.ids.contains(peer) || friends.isFriend(peer)
            || sent || friends.hasOutgoing(to: peer)
            || friends.incomingRequest(from: peer) != nil {
            EmptyView()
        } else if sending {
            ProgressView().tint(Color.utaAccentSoft)
        } else {
            Button {
                sending = true
                Task {
                    await friends.send(to: peer)
                    sending = false
                    sent = true
                    Haptics.success()
                }
            } label: {
                Text("フレンド申請")
                    .font(.utaCaption(13))
                    .foregroundStyle(Color.utaTextPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.utaAccent)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private static func title(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ja_JP")
        df.setLocalizedDateFormatFromTemplate("Md HHmm")
        return df.string(from: date)
    }
}
