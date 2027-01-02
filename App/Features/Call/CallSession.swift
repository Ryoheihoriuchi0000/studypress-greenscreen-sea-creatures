import Foundation
import SwiftUI

@MainActor
final class CallSession: ObservableObject {

    enum Stage: Equatable {
        case home
        case matching
        case confirming
        case incoming
        case call
        case ended(String)
    }

    @Published private(set) var stage: Stage = .home
    @Published private(set) var messages: [CallMessage] = []
    @Published private(set) var partnerSpeaking = false
    @Published private(set) var isReconnecting = false
    @Published var alertMessage: String?
    @Published private(set) var glimpse: PeerGlimpse?
    @Published private(set) var waitingForPeerConsent = false
    @Published private(set) var friendRequestSent = false
    @Published private(set) var sendingTip = false
    @Published var filterNotice: String?

    let socket = CallSocket()
    let voice = VoiceCallService()
    private let reportBuffer = ReportBuffer()

    private var transcript: [CallRecord.Line] = []
    private var startedAt: Date?
    private var lastPeerId: String?
    private var lastGlimpse: PeerGlimpse?
    @Published private(set) var isDirectCall = false
    @Published private(set) var isRingingFriend = false
    @Published private(set) var ringingName: String?
    @Published private(set) var filter: MatchFilter?
    private var pendingCallTo: String?
    private var pendingVoiceOnConnect = false
    private var isTyping = false

    private var pendingBubbleID: String?
    private var pendingCounter = 0

    var peerId: String? { lastPeerId }

    init() {
        wire()
    }

    func updateIdentity(profile: UserProfile?) {
        socket.myAgeBand = profile?.ageBand ?? "非公開"
        socket.myGender = profile?.gender ?? .undisclosed
        socket.myDisplayName = profile?.displayName ?? ""
        socket.myAvatarSymbol = profile?.avatarSymbol
        socket.idTokenProvider = { await AuthService.shared.idToken() }
    }

    // MARK: - 結線

    private func wire() {
        socket.onMatched = { [weak self] peer, direct, needsConsent in
            guard let self else { return }
            CallTones.shared.stop()
            self.lastPeerId = peer
            self.glimpse = self.socket.peerGlimpse
            self.lastGlimpse = self.socket.peerGlimpse
            self.friendRequestSent = false
            self.isDirectCall = direct
            self.voice.isDirectCall = direct
            self.isRingingFriend = false
            self.ringingName = nil
            self.waitingForPeerConsent = false
            Haptics.success()

            guard !needsConsent else {
                self.stage = .confirming
                return
            }
            let isIncomingFriendCall = direct && self.pendingCallTo != peer
            guard !isIncomingFriendCall else {
                self.stage = .incoming
                CallTones.shared.play(.ringtone)
                return
            }
            self.beginCall()
        }

        socket.onCallStart = { [weak self] in
            guard let self, self.stage == .confirming else { return }
            self.beginCall()
        }

        socket.onQueueFailed = { [weak self] reason in
            guard let self, self.stage == .matching else { return }
            self.cancelMatching()
            self.stage = .home  // 通話はしていないので「通話を終了しました」を出さない
            self.alertMessage = reason == "not_enough"
                ? "ポイントが足りません。" : "いまは相手を絞れません。ポイントは減っていません。"
            Haptics.warning()
        }

        socket.onMatchWaiting = { [weak self] in
            guard let self, self.stage == .confirming else { return }
            self.waitingForPeerConsent = true
        }

        socket.onMatchDeclined = { [weak self] _ in
            guard let self, self.stage == .confirming else { return }
            self.waitingForPeerConsent = false
            self.glimpse = nil
            self.lastPeerId = nil
            self.stage = .matching
            CallTones.shared.play(.searching)
        }

        socket.onCallRinging = { [weak self] in
            self?.isRingingFriend = true
        }

        socket.onCallFailed = { [weak self] reason in
            guard let self else { return }
            CallTones.shared.stop()
            self.pendingCallTo = nil
            self.pendingVoiceOnConnect = false
            self.isRingingFriend = false
            self.ringingName = nil
            self.alertMessage = Self.callFailedLabel(reason)
            Haptics.warning()
            if self.stage == .matching {
                self.socket.teardown(reason: "cancel")
                self.stage = .home
            }
        }

        socket.onMessage = { [weak self] id, text, at in
            guard let self else { return }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            self.partnerSpeaking = false
            self.fillPendingBubble(with: trimmed, at: at)
            let msg = CallMessage(id: id, sender: .partner, text: trimmed, at: at)
            self.reportBuffer.append(mine: false, text: trimmed, at: at)
            self.transcript.append(.init(id: msg.id, mine: false, text: trimmed, at: at))
            Haptics.soft()
        }

        socket.onTip = { [weak self] tip in
            guard let self, self.stage == .call else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                self.append(CallMessage(sender: .partner, text: "", tip: tip))
            }
            Haptics.success()
        }

        socket.onTipSent = { [weak self] tip in
            guard let self else { return }
            self.sendingTip = false
            guard self.stage == .call else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                self.append(CallMessage(sender: .me, text: "", tip: tip))
            }
            Haptics.success()
        }

        socket.onTipFailed = { [weak self] reason in
            guard let self else { return }
            self.sendingTip = false
            self.filterNotice = reason == "not_enough"
                ? "ポイントが足りません" : "チップを贈れませんでした。ポイントは減っていません"
            Haptics.warning()
        }

        socket.onPeerSpeaking = { [weak self] on in
            guard let self, self.stage == .call else { return }
            withAnimation(.easeOut(duration: 0.15)) {
                self.partnerSpeaking = on
                if on {
                    self.openPendingBubble()
                } else {
                    self.discardPendingBubble()
                }
            }
        }

        socket.onGraceChanged = { [weak self] on in
            guard let self else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                self.isReconnecting = on
            }
        }

        socket.onEnded = { [weak self] reason in
            guard let self else { return }
            if self.stage == .incoming {
                CallTones.shared.stop()
                self.glimpse = nil
                self.lastPeerId = nil
                self.stage = .home
                return
            }
            if self.stage == .confirming {
                self.waitingForPeerConsent = false
                self.glimpse = nil
                self.lastPeerId = nil
                self.stage = .matching
                self.socket.requeue()
                CallTones.shared.play(.searching)
                return
            }
            self.finish(reason: reason)
        }

        socket.onRejected = { [weak self] reason in
            guard let self else { return }
            if reason == "suspended" {
                self.alertMessage = "通報が重なったため、ご利用いただけません。"
                    + "お問い合わせ: \(Legal.contactEmail)"
                return
            }
            guard self.stage != .home else { return }
            self.alertMessage = "接続できませんでした。しばらくしてからお試しください。"
        }


        socket.onVoiceSignal = { [weak self] signal in
            guard let self else { return }
            switch signal {
            case .request:  self.voice.receiveRequest()
            case .accept:   Task { await self.voice.handleAccepted() }
            case .decline:  self.voice.handleDeclined()
            case .end:      self.voice.handleRemoteEnd()
            case let .sdp(type, sdp):
                Task { await self.voice.handleRemoteSDP(type: type, sdp: sdp) }
            case let .ice(sdp, mline, mid):
                Task { await self.voice.handleRemoteCandidate(sdp: sdp, mLineIndex: mline, mid: mid) }
            }
        }

        voice.sendSignal = { [weak self] signal in
            self?.socket.sendVoice(signal)
        }

        voice.iceServersProvider = { [weak self] in
            self?.socket.iceServers ?? []
        }
    }

    // MARK: - 入力

    func send(_ raw: String) {
        guard stage == .call else { return }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        if case let .blocked(reason) = ContentFilter.check(text) {
            filterNotice = reason
            Haptics.warning()
            return
        }

        let msg = CallMessage(sender: .me, text: text)
        append(msg)
        socket.sendText(text, id: msg.id)
        reportBuffer.append(mine: true, text: text, at: msg.at)
        transcript.append(.init(id: msg.id, mine: true, text: text, at: msg.at))
    }

    func sendTip(_ tip: Tip) {
        guard stage == .call, !sendingTip, glimpse?.acceptsTips == true else { return }
        guard socket.sendTip(tip) else { return }
        sendingTip = true
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(8))
            self?.sendingTip = false
        }
    }

    func setTyping(_ on: Bool) {
        guard stage == .call, on != isTyping else { return }
        isTyping = on
        socket.sendSpeaking(on)
    }

    private func beginCall() {
        guard stage != .call else { return }
        filter = nil
        sendingTip = false
        waitingForPeerConsent = false
        messages = []
        transcript = []
        startedAt = Date()
        partnerSpeaking = false
        isReconnecting = false
        isTyping = false
        pendingBubbleID = nil
        stage = .call

        if isDirectCall, let peer = lastPeerId, pendingCallTo == peer {
            let wantsVoice = pendingVoiceOnConnect
            pendingCallTo = nil
            pendingVoiceOnConnect = false
            if wantsVoice { voice.request() }
        }
    }

    // MARK: - 合意

    func acceptMatch() {
        Haptics.light()
        waitingForPeerConsent = true
        socket.acceptMatch()
    }

    func declineMatch() {
        Haptics.light()
        AdService.shared.matchSkipped()
        socket.declineMatch()
        waitingForPeerConsent = false
        glimpse = nil
        lastPeerId = nil
        stage = .matching
        CallTones.shared.play(.searching)
    }

    // MARK: - フレンド／リアル通話

    func sendFriendRequest() async {
        guard let peer = lastPeerId else { return }
        await FriendService.shared.send(to: peer)
        friendRequestSent = true
        Haptics.light()
    }

    func requestVoice() {
        voice.request()
        Haptics.light()
    }

    func callFriend(_ peer: String, name: String? = nil, withVoice: Bool) {
        guard stage == .home else { return }
        Task { await voice.prewarmMicPermission() }
        pendingCallTo = peer
        pendingVoiceOnConnect = withVoice
        isRingingFriend = true
        ringingName = name
        stage = .matching
        socket.callFriend(peer)
        Haptics.light()
        CallTones.shared.play(.ringback)
    }

    private static func callFailedLabel(_ reason: String) -> String {
        switch reason {
        case "offline": return "相手はいまアプリを開いていません"
        case "no_answer": return "相手から応答がありませんでした"
        case "busy": return "相手は別の通話中です"
        case "busy_self": return "先にいまの通話を終えてください"
        case "blocked": return "この相手とは通話できません"
        default: return "呼び出せませんでした"
        }
    }

    // MARK: - 「…」から文へ

    private func openPendingBubble() {
        guard pendingBubbleID == nil else { return }
        pendingCounter += 1
        let id = "pending-\(pendingCounter)"
        pendingBubbleID = id
        append(.pending(id: id))
    }

    private func discardPendingBubble() {
        guard let id = pendingBubbleID else { return }
        pendingBubbleID = nil
        messages.removeAll { $0.id == id && $0.isPending }
    }

    private func fillPendingBubble(with text: String, at: Date) {
        withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
            if let id = pendingBubbleID,
               let i = messages.firstIndex(where: { $0.id == id }) {
                messages[i].text = text
                messages[i].at = at
            } else {
                append(CallMessage(sender: .partner, text: text, at: at))
            }
            pendingBubbleID = nil
        }
    }

    private func append(_ msg: CallMessage) {
        messages.append(msg)
        if messages.count > AppConfig.visibleMessageLimit {
            messages.removeFirst(messages.count - AppConfig.visibleMessageLimit)
        }
    }

    // MARK: - 操作

    func startMatching(filter: MatchFilter? = nil) {
        Haptics.light()
        Task { await voice.prewarmMicPermission() }
        AdService.shared.callWillStart {
            guard self.stage == .home else { return }
            self.filter = filter
            self.stage = .matching
            self.socket.startQueue(filter: filter)
            CallTones.shared.play(.searching)
        }
    }

    func cancelMatching() {
        CallTones.shared.stop()
        if stage == .confirming { socket.declineMatch() }
        filter = nil
        waitingForPeerConsent = false
        glimpse = nil
        pendingCallTo = nil
        pendingVoiceOnConnect = false
        isRingingFriend = false
        ringingName = nil
        stage = .home
        socket.cancelQueue()
        socket.teardown(reason: "cancel")
    }

    func answerIncoming() {
        guard stage == .incoming else { return }
        Haptics.light()
        CallTones.shared.stop()
        beginCall()
    }

    func declineIncoming() {
        guard stage == .incoming else { return }
        Haptics.light()
        CallTones.shared.stop()
        glimpse = nil
        lastPeerId = nil
        stage = .home
        socket.hangUp(reason: "declined")
    }

    func hangUp() {
        Haptics.light()
        socket.hangUp()
    }

    func report(reason: String, alsoBlock: Bool) {
        socket.sendReport(reason: reason, transcript: reportBuffer.drain())
        if alsoBlock { socket.sendBlock() }
        socket.hangUp(reason: alsoBlock ? "blocked" : "reported")
    }

    func block() {
        socket.sendBlock()
        socket.hangUp(reason: "blocked")
    }

    func backToHome() {
        stage = .home
    }

    // MARK: - 後始末

    private func finish(reason: String) {
        CallTones.shared.stop()

        if voice.state != .idle { voice.hangUp() }
        glimpse = nil
        friendRequestSent = false
        waitingForPeerConsent = false
        filterNotice = nil
        isDirectCall = false
        isRingingFriend = false
        ringingName = nil
        pendingCallTo = nil
        pendingVoiceOnConnect = false
        if !transcript.isEmpty {
            HistoryStore.shared.save(
                CallRecord(
                    id: UUID().uuidString,
                    startedAt: startedAt ?? transcript.first?.at ?? Date(),
                    endedAt: Date(),
                    peerId: lastPeerId,
                    peerName: lastGlimpse?.displayName,
                    peerAvatar: lastGlimpse?.avatarSymbol,
                    lines: transcript
                )
            )
        }
        transcript = []
        startedAt = nil
        reportBuffer.clear()
        messages = []
        partnerSpeaking = false
        isReconnecting = false
        isTyping = false
        pendingBubbleID = nil
        stage = .ended(Self.endedLabel(for: reason))
    }

    private static func endedLabel(for reason: String) -> String {
        switch reason {
        case "self", "cancel": return "通話を終了しました"
        case "peer": return "相手が通話を終了しました"
        case "timeout", "lost": return "接続が切れました"
        case "blocked": return "この相手とは今後マッチしません"
        case "reported": return "通報を送信しました"
        default: return "通話が終了しました"
        }
    }

    func handleIncomingPush() {
        guard stage == .home else { return }
        socket.connect()
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard let self, self.stage == .home else { return }
            self.alertMessage = "呼び出しは終わっていました。"
                + "こちらから呼んでみてください。"
        }
    }

    func handleForeground() {
        if stage == .call || stage == .matching {
            socket.resumeFromBackground()
            return
        }
        guard stage == .home else { return }
        socket.connect()
    }

    func handleBackground() {
        if stage == .confirming {
            cancelMatching()
            return
        }
        if stage == .incoming {
            declineIncoming()
            return
        }
        if stage == .home {
            socket.teardown(reason: "background")
            return
        }
        guard stage == .call || stage == .matching else { return }
        if voice.state == .active { return }
        socket.suspendForBackground()
    }
}
