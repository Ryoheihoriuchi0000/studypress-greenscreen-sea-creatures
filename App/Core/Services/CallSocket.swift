import Foundation

@MainActor
final class CallSocket: NSObject, ObservableObject {

    enum Phase: Equatable {
        case offline
        case connecting
        case idle          // 接続済み・待機列の外
        case waiting       // 相手を探している
        case matched
        case reconnecting  // 瞬断中（猶予内）
        case ended(String)
    }

    @Published private(set) var phase: Phase = .offline

    var onMessage: ((String, String, Date) -> Void)?
    var onTip: ((Tip) -> Void)?
    var onTipSent: ((Tip) -> Void)?
    var onTipFailed: ((String) -> Void)?
    var onPeerSpeaking: ((Bool) -> Void)?
    var onMatched: ((String, Bool, Bool) -> Void)?
    var onQueueFailed: ((String) -> Void)?
    var onCallStart: (() -> Void)?
    var onMatchWaiting: (() -> Void)?
    var onMatchDeclined: ((Bool) -> Void)?
    var onCallFailed: ((String) -> Void)?
    var onCallRinging: (() -> Void)?
    var onEnded: ((String) -> Void)?
    var onGraceChanged: ((Bool) -> Void)?
    var onVoiceSignal: ((VoiceSignal) -> Void)?
    var onRejected: ((String) -> Void)?

    private var task: URLSessionWebSocketTask?
    private lazy var session: URLSession = {
        let c = URLSessionConfiguration.default
        c.waitsForConnectivity = false
        c.timeoutIntervalForRequest = 15
        return URLSession(configuration: c, delegate: nil, delegateQueue: nil)
    }()

    private var resumeToken: String?
    private var peerId: String?
    private(set) var peerGlimpse: PeerGlimpse?
    private(set) var iceServers: [AppConfig.IceServer] = []
    var myAgeBand = "非公開"
    var myGender: Gender = .undisclosed
    var myDisplayName = ""
    var myAvatarSymbol: String?
    var idTokenProvider: (() async -> String?)?
    private var wantsQueue = false
    private var filter: MatchFilter?
    private var backgroundedAt: Date?
    private var reconnectDeadline: Date?
    private var reconnectTask: Task<Void, Never>?
    private var pingTask: Task<Void, Never>?
    private var closedByUs = false
    private var didHello = false
    private var heldUntilHello: [ClientEvent] = []
    private var pendingOut: [(id: String, text: String)] = []
    private var isTornDown = false

    // MARK: - 接続

    func connect() {
        guard task == nil else { return }
        closedByUs = false
        isTornDown = false
        didHello = false
        heldUntilHello = []
        phase = phase == .reconnecting ? .reconnecting : .connecting

        let t = session.webSocketTask(with: AppConfig.relayURL)
        task = t
        t.resume()
        receiveLoop()
        startPing()

        Task { [weak self] in
            guard let self else { return }
            let token = await self.idTokenProvider?()
            guard self.task === t else { return }
            guard let uid = AuthService.shared.uid else {
                self.discardUnnamed()
                return
            }
            self.didHello = true
            defer { self.flushHeld() }
            self.send(.hello(uid: uid,
                             idToken: token,
                             ageBand: self.myAgeBand,
                             gender: self.myGender.rawValue,
                             displayName: self.myDisplayName,
                             avatarSymbol: self.myAvatarSymbol,
                             blocked: BlockStore.shared.ids,
                             resume: self.resumeToken))
        }
    }

    func startQueue(filter: MatchFilter?) {
        self.filter = filter
        requeue()
    }

    func requeue() {
        wantsQueue = true
        if task == nil { connect() }
        send(.queue(filter))
        if phase != .matched { phase = .waiting }
    }

    func callFriend(_ peer: String) {
        if task == nil { connect() }
        send(.callFriend(to: peer))
    }

    func acceptMatch() {
        send(.acceptMatch)
    }

    func declineMatch() {
        send(.declineMatch)
    }

    func cancelQueue() {
        wantsQueue = false
        filter = nil
        send(.cancelQueue)
        phase = .idle
    }

    func hangUp(reason: String = "self") {
        guard let task else {
            teardown(reason: reason)
            return
        }
        guard let data = try? JSONSerialization.data(withJSONObject: ClientEvent.bye.json),
              let payload = String(data: data, encoding: .utf8) else {
            teardown(reason: reason)
            return
        }
        task.send(.string(payload)) { [weak self] _ in
            Task { @MainActor in self?.teardown(reason: reason) }
        }
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            self?.teardown(reason: reason)
        }
    }

    func sendText(_ text: String, id: String) {
        guard phase == .matched, task != nil else {
            pendingOut.append((id, text))
            if pendingOut.count > 40 { pendingOut.removeFirst() }
            return
        }
        send(.message(id: id, text: text))
    }

    private func flushPending() {
        guard !pendingOut.isEmpty else { return }
        let items = pendingOut
        pendingOut = []
        for item in items { send(.message(id: item.id, text: item.text)) }
    }

    func sendTip(_ tip: Tip) -> Bool {
        guard phase == .matched, task != nil else { return false }
        send(.tip(tip))
        return true
    }

    func sendSpeaking(_ on: Bool) {
        send(.speaking(on))
    }

    func sendReport(reason: String, transcript: [ReportLine]) {
        send(.report(reason: reason, transcript: transcript))
    }

    func sendVoice(_ signal: VoiceSignal) {
        guard phase == .matched else { return }
        send(.voice(signal))
    }

    func sendBlock() {
        if let peerId { BlockStore.shared.block(peerId) }
        send(.block)
    }

    var currentPeerId: String? { peerId }

    // MARK: - 送受信

    private func flushHeld() {
        let held = heldUntilHello
        heldUntilHello = []
        held.forEach(send)
    }

    private func send(_ event: ClientEvent) {
        guard let task else { return }
        if !didHello, !event.isHello {
            heldUntilHello.append(event)
            return
        }
        guard let data = try? JSONSerialization.data(withJSONObject: event.json),
              let s = String(data: data, encoding: .utf8) else { return }
        task.send(.string(s)) { _ in }
    }

    private func receiveLoop() {
        guard let task else { return }
        task.receive { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case let .success(message):
                    if case let .string(s) = message {
                        self.handle(ServerEvent.decode(s))
                    }
                    self.receiveLoop()
                case .failure:
                    self.handleDrop()
                }
            }
        }
    }

    private func handle(_ event: ServerEvent) {
        switch event {
        case let .welcome(ads, adsEvery):
            AdService.shared.applyRemoteSettings(enabled: ads, every: adsEvery)
            if phase == .connecting { phase = .idle }
            Task { await WalletService.shared.refresh() }
            if wantsQueue && phase != .matched { send(.queue(filter)) }

        case .waiting:
            if phase != .matched { phase = .waiting }

        case let .matched(peer, resume, glimpse, direct, needsConsent, ice):
            peerId = peer
            peerGlimpse = glimpse
            iceServers = ice
            resumeToken = resume
            wantsQueue = false
            pendingOut = []
            phase = .matched
            onMatched?(peer, direct, needsConsent)

        case .matchWaiting:
            onMatchWaiting?()

        case .callStart:
            filter = nil
            onCallStart?()

        case let .queueFailed(reason):
            wantsQueue = false
            filter = nil
            onQueueFailed?(reason)

        case let .filterUsed(points, free):
            WalletService.shared.applyFilterUsed(points: points, free: free)

        case let .matchDeclined(mine):
            peerId = nil
            peerGlimpse = nil
            resumeToken = nil
            pendingOut = []
            wantsQueue = true
            phase = .waiting
            onMatchDeclined?(mine)

        case let .resumed(peer, resume, glimpse, ice):
            peerId = peer
            peerGlimpse = glimpse
            if !ice.isEmpty { iceServers = ice }
            resumeToken = resume
            cancelGrace()
            phase = .matched
            flushPending()
            onGraceChanged?(false)

        case .resumeFailed:
            resumeToken = nil
            teardown(reason: "lost")

        case let .message(id, text, at):
            onMessage?(id, text, at)

        case let .speaking(on):
            onPeerSpeaking?(on)

        case let .tip(tip):
            onTip?(tip)

        case let .tipSent(tip, points):
            WalletService.shared.applyPoints(points)
            onTipSent?(tip)

        case let .tipFailed(reason, points):
            if let points { WalletService.shared.applyPoints(points) }
            onTipFailed?(reason)

        case .peerGrace:
            onGraceChanged?(true)

        case .peerBack:
            onGraceChanged?(false)

        case let .ended(reason):
            teardown(reason: reason)

        case let .voice(signal):
            onVoiceSignal?(signal)

        case let .callFailed(reason):
            onCallFailed?(reason)

        case .callRinging:
            onCallRinging?()

        case let .rejected(reason):
            onRejected?(reason)
            teardown(reason: "rejected")

        case .pong, .unknown:
            break
        }
    }

    // MARK: - 瞬断と猶予

    private func handleDrop() {
        task?.cancel()
        task = nil
        pingTask?.cancel()
        pingTask = nil

        guard !closedByUs else { return }

        guard phase == .matched || phase == .reconnecting, resumeToken != nil else {
            if wantsQueue {
                phase = .connecting
                scheduleRetryForQueue()
            } else {
                phase = .offline
            }
            return
        }

        if reconnectDeadline == nil {
            reconnectDeadline = Date().addingTimeInterval(AppConfig.reconnectGrace)
            phase = .reconnecting
            onGraceChanged?(true)
        }
        scheduleReconnect()
    }

    private func scheduleReconnect() {
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(AppConfig.reconnectRetryInterval))
                guard let self else { return }
                guard let deadline = self.reconnectDeadline else { return }
                if Date() >= deadline {
                    self.teardown(reason: "timeout")
                    return
                }
                if self.task == nil { self.connect() }
                if self.phase == .matched { return }
            }
        }
    }

    private func scheduleRetryForQueue() {
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(AppConfig.reconnectRetryInterval))
            guard let self, self.wantsQueue, self.task == nil else { return }
            self.connect()
        }
    }

    private func cancelGrace() {
        reconnectDeadline = nil
        reconnectTask?.cancel()
        reconnectTask = nil
    }

    private func startPing() {
        pingTask?.cancel()
        pingTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(20))
                guard let self else { return }
                self.send(.ping)
            }
        }
    }

    // MARK: - 終了

    private func discardUnnamed() {
        closedByUs = true          // 受信ループに再接続させない
        pingTask?.cancel()
        pingTask = nil
        task?.cancel(with: .goingAway, reason: nil)
        task = nil
        didHello = false
        heldUntilHello = []
        phase = .idle
    }

    func suspendForBackground() {
        guard phase == .matched || phase == .reconnecting, resumeToken != nil else { return }
        closedByUs = true
        cancelGrace()
        pingTask?.cancel()
        pingTask = nil
        task?.cancel(with: .goingAway, reason: nil)
        task = nil
        didHello = false
        heldUntilHello = []
        phase = .reconnecting
        backgroundedAt = Date()
    }

    func resumeFromBackground() {
        guard phase == .reconnecting, resumeToken != nil, let left = backgroundedAt else { return }
        backgroundedAt = nil
        guard Date().timeIntervalSince(left) < AppConfig.backgroundGrace else {
            teardown(reason: "timeout")
            return
        }
        reconnectDeadline = Date().addingTimeInterval(AppConfig.reconnectGrace)
        connect()
        scheduleReconnect()
    }

    func teardown(reason: String) {
        guard !isTornDown else { return }
        isTornDown = true
        closedByUs = true
        cancelGrace()
        pingTask?.cancel()
        pingTask = nil
        task?.cancel(with: .goingAway, reason: nil)
        task = nil
        resumeToken = nil
        peerId = nil
        peerGlimpse = nil
        iceServers = []
        wantsQueue = false
        pendingOut = []
        phase = .ended(reason)
        onEnded?(reason)
    }
}
