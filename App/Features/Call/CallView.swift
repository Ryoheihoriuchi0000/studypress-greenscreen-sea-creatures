import SwiftUI

struct CallView: View {
    @ObservedObject var session: CallSession
    @ObservedObject private var voice: VoiceCallService

    init(session: CallSession) {
        self.session = session
        _voice = ObservedObject(wrappedValue: session.voice)
    }

    @ObservedObject private var friends = FriendService.shared
    @ObservedObject private var profiles = ProfileService.shared

    @State private var showBlockConfirm = false
    @State private var showReportSheet = false
    @State private var showLeaveConfirm = false
    @State private var peerProfile: UserProfile?

    @State private var draft = ""
    @FocusState private var inputFocused: Bool
    @ObservedObject private var wallet = WalletService.shared
    @State private var showTips = false


    var body: some View {
        NavigationStack {
            ZStack {
                UtaBackground()

                VStack(spacing: 0) {
                    if session.isReconnecting {
                        reconnectingBanner
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    VoiceCallBar(voice: voice, peerLabel: peerLabel)

                    transcript

                    composer
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { peerHeader }
            }
            .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        if voice.state == .idle {
                            Button {
                                session.requestVoice()
                            } label: {
                                Label("声で話す", systemImage: "phone")
                            }
                        }
                        if !isFriend && !session.friendRequestSent {
                            Button {
                                Task { await session.sendFriendRequest() }
                            } label: {
                                Label("フレンド申請", systemImage: "person.badge.plus")
                            }
                        }
                        Button {
                            showReportSheet = true
                        } label: {
                            Label("通報する", systemImage: "exclamationmark.bubble")
                        }
                        Button(role: .destructive) {
                            showBlockConfirm = true
                        } label: {
                            Label("ブロック", systemImage: "hand.raised.fill")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .foregroundStyle(Color.utaAccentSoft)
                    }
                }
            }
        }
        .tint(Color.utaAccentSoft)
        .sheet(isPresented: $showReportSheet) {
            ReportSheet { reason, alsoBlock in
                session.report(reason: reason, alsoBlock: alsoBlock)
            }
        }
        .confirmationDialog(
            "この相手をブロックしますか？",
            isPresented: $showBlockConfirm,
            titleVisibility: .visible
        ) {
            Button("ブロック", role: .destructive) { session.block() }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("通話は終了し、今後この相手とはマッチしません。")
        }
        .confirmationDialog(
            "通話を終了しますか？",
            isPresented: $showLeaveConfirm,
            titleVisibility: .visible
        ) {
            Button("終了する", role: .destructive) { session.hangUp() }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("会話はこの端末の履歴にだけ残ります。")
        }
    }

    // MARK: - 会話

    private var transcript: some View {
        GeometryReader { geo in
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    Color.clear.frame(height: 4)

                    ForEach(session.messages) { msg in
                        if let tip = msg.tip {
                            TipNote(tip: tip, isMine: msg.sender == .me)
                                .id(msg.id)
                                .transition(.scale(scale: 0.6).combined(with: .opacity))
                        } else {
                        MessageBubble(text: msg.text,
                                      isMine: msg.sender == .me,
                                      at: msg.at,
                                      isPending: msg.isPending,
                                      maxBubbleWidth: geo.size.width * 0.7,
                                      color: msg.sender == .me
                                          ? wallet.deco.bubbleColor
                                          : session.glimpse?.deco.bubbleColor)
                            .id(msg.id)
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.92, anchor: msg.sender == .me ? .bottomTrailing : .bottomLeading)
                                    .combined(with: .opacity),
                                removal: .opacity
                            ))
                        }
                    }

                    Color.clear.frame(height: 2).id(Self.bottomAnchor)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .defaultScrollAnchor(.bottom)
            .onChange(of: session.messages) {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                    proxy.scrollTo(Self.bottomAnchor, anchor: .bottom)
                }
            }
        }
        }
    }

    private static let bottomAnchor = "uta.bottom"

    // MARK: - 相手の見え方

    private var isFriend: Bool {
        guard let peer = session.peerId else { return false }
        return friends.isFriend(peer)
    }

    private var peerLabel: String {
        if isFriend, let name = peerProfile?.displayName, !name.isEmpty { return name }
        return session.glimpse?.label ?? "名前のない相手"
    }

    private var peerHeader: some View {
        HStack(spacing: 8) {
            AvatarView(symbol: session.glimpse?.deco.avatarKind?.symbol
                           ?? peerProfile?.avatarSymbol ?? session.glimpse?.avatarSymbol,
                       name: peerLabel,
                       seed: session.peerId ?? "",
                       size: 26)
            VStack(spacing: 1) {
                Text(peerLabel)
                    .font(.utaTitle(15))
                    .foregroundStyle(Color.utaTextPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let attributes = session.glimpse?.attributes {
                    Text(attributes)
                        .font(.utaBody(9))
                        .foregroundStyle(Color.utaTextMuted)
                }
            }
        }
        .task(id: session.peerId) {
            guard isFriend, let peer = session.peerId else { peerProfile = nil; return }
            peerProfile = await profiles.profile(of: peer)
        }
    }

    private var friendRequestNote: some View {
        HStack(spacing: 6) {
            Image(systemName: "person.badge.clock")
                .font(.system(size: 11))
            Text("フレンド申請を送りました")
                .font(.utaCaption(11))
        }
        .foregroundStyle(Color.utaTextMuted)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }

    // MARK: - 下部（入力と切断）

    private var composer: some View {
        VStack(spacing: 14) {
            if let notice = session.filterNotice {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle")
                        .font(.system(size: 11))
                    Text(notice)
                        .font(.utaCaption(11))
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(Color.utaRed)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .transition(.opacity)
                .task(id: notice) {
                    try? await Task.sleep(for: .seconds(4))
                    withAnimation { session.filterNotice = nil }
                }
            }

            if session.friendRequestSent && !isFriend {
                friendRequestNote
            }

            if voice.state == .active {
                Text("声で話している間、文字は送られません")
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
                    .multilineTextAlignment(.center)
            } else {
                if showTips, canTip { tipRow }
                inputBar
            }

            Button {
                showLeaveConfirm = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "phone.down.fill")
                    Text("切る")
                }
                .font(.utaTitle(16))
                .foregroundStyle(Color.utaTextPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.utaRed)
                .clipShape(Capsule())
            }
            .padding(.horizontal, 40)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(
            LinearGradient(
                colors: [Color.utaBgDeep.opacity(0), Color.utaBgDeep.opacity(0.85)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .onChange(of: voice.state) { _, new in
            guard new == .active else { return }
            draft = ""
            session.setTyping(false)
            inputFocused = false
        }
    }

    // MARK: - 入力欄

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if canTip {
                Button {
                    withAnimation(.easeOut(duration: 0.18)) { showTips.toggle() }
                } label: {
                    PhIcon("ph-gift", 20)
                        .foregroundStyle(showTips ? Color.utaBgDeep : Color.utaAccentSoft)
                        .frame(width: 38, height: 38)
                        .background(showTips ? Color.utaAccentSoft : Color.utaSurface, in: Circle())
                }
                .accessibilityLabel("チップを贈る")
            }

            TextField("メッセージを入力", text: $draft, axis: .vertical)
                .font(.utaBody(15))
                .foregroundStyle(Color.utaTextPrimary)
                .tint(Color.utaAccentSoft)
                .lineLimit(1...4)
                .focused($inputFocused)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.utaBgCard)
                .clipShape(Capsule())
                .onChange(of: draft) { _, new in
                    session.setTyping(!new.isEmpty)
                }

            Button {
                submit()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(canSend ? Color.utaTextPrimary : Color.utaTextMuted)
                    .frame(width: 38, height: 38)
                    .background(canSend ? Color.utaAccent : Color.utaSurface)
                    .clipShape(Circle())
            }
            .disabled(!canSend)
            .animation(.easeOut(duration: 0.15), value: canSend)
        }
    }

    // MARK: - チップ

    private var canTip: Bool {
        session.glimpse?.acceptsTips == true && wallet.state != nil
    }

    private var tipRow: some View {
        VStack(spacing: 8) {
            HStack(spacing: 5) {
                Text("チップを贈る").font(.utaTitle(13)).foregroundStyle(Color.utaTextPrimary)
                Spacer()
                PointCoin(size: 15)
                Text("\(wallet.points)").font(.utaTitle(13)).foregroundStyle(Color.utaTextPrimary)
            }
            HStack(spacing: 8) {
                ForEach(Tip.allCases) { tip in
                    let price = wallet.state?.catalog.tips[tip.rawValue] ?? 0
                    let enough = wallet.points >= price
                    Button {
                        session.sendTip(tip)
                        withAnimation(.easeOut(duration: 0.18)) { showTips = false }
                    } label: {
                        VStack(spacing: 4) {
                            PhIcon(tip.icon, 24).foregroundStyle(Color.utaAccentSoft)
                            Text(tip.label)
                                .font(.system(size: 10))
                                .foregroundStyle(Color.utaTextSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            HStack(spacing: 3) {
                                PointCoin(size: 11)
                                Text("\(price)").font(.utaTitle(12)).foregroundStyle(Color.utaTextPrimary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.utaSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .opacity(enough ? 1 : 0.4)
                    }
                    .buttonStyle(.plain)
                    .disabled(!enough || session.sendingTip)
                }
            }
        }
        .padding(12)
        .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func submit() {
        let outgoing = draft
        draft = ""
        session.setTyping(false)
        inputFocused = true
        session.send(outgoing)
    }

    private var reconnectingBanner: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
                .tint(Color.utaAccentSoft)
            Text("再接続中")
                .font(.utaCaption(12))
                .foregroundStyle(Color.utaAccentSoft)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.utaBgCard)
    }
}

private struct TipNote: View {
    let tip: Tip
    let isMine: Bool

    var body: some View {
        HStack(spacing: 8) {
            PhIcon(tip.icon, 26).foregroundStyle(Color.utaGold)
            VStack(alignment: .leading, spacing: 1) {
                Text(tip.label).font(.utaTitle(15)).foregroundStyle(Color.utaTextPrimary)
                Text(isMine ? "チップを贈りました" : "チップが届きました")
                    .font(.utaCaption(11)).foregroundStyle(Color.utaTextSecondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(Color.utaGold.opacity(0.14), in: Capsule())
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
