import AVFoundation
import Foundation
import WebRTC

@MainActor
final class VoiceCallService: NSObject, ObservableObject {

    enum State: Equatable {
        case idle
        case requesting
        case incoming
        case connecting
        case active
        case failed(String)
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var isMuted = false
    @Published private(set) var isSpeakerOn = false
    @Published private(set) var elapsed: TimeInterval = 0

    var sendSignal: ((VoiceSignal) -> Void)?
    var iceServersProvider: (() -> [AppConfig.IceServer])?
    var onActiveChanged: ((Bool) -> Void)?

    private var factory: RTCPeerConnectionFactory?
    private var peerConnection: RTCPeerConnection?
    private var audioTrack: RTCAudioTrack?
    private var isCaller = false
    private var pendingCandidates: [RTCIceCandidate] = []
    private var startedAt: Date?
    private var tickTask: Task<Void, Never>?
    private var requestTimeoutTask: Task<Void, Never>?

    var isDirectCall = false

    // MARK: - 申請

    func request() {
        guard state == .idle else { return }
        isCaller = true
        state = .requesting
        sendSignal?(.request)
        startRequestTimeout()
    }

    func receiveRequest() {
        guard state == .idle else {
            if state == .requesting {
                isCaller = false
                Task { await accept() }
            }
            return
        }
        isCaller = false
        state = .incoming
        Haptics.warning()
        startRequestTimeout()
    }

    func decline() {
        sendSignal?(.decline)
        reset()
    }

    func accept() async {
        guard state == .incoming || state == .requesting else { return }
        cancelRequestTimeout()
        state = .connecting
        sendSignal?(.accept)
        await setupPeerConnection()
    }

    func handleAccepted() async {
        guard state == .requesting else { return }
        cancelRequestTimeout()
        state = .connecting
        await setupPeerConnection()
        await makeOffer()
    }

    func handleDeclined() {
        reset()
    }

    func hangUp() {
        sendSignal?(.end)
        reset()
    }

    func handleRemoteEnd() {
        reset()
    }

    // MARK: - 操作

    func toggleMute() {
        isMuted.toggle()
        audioTrack?.isEnabled = !isMuted
    }

    func toggleSpeaker() {
        isSpeakerOn.toggle()
        let session = RTCAudioSession.sharedInstance()
        session.lockForConfiguration()
        defer { session.unlockForConfiguration() }
        try? session.overrideOutputAudioPort(isSpeakerOn ? .speaker : .none)
    }

    // MARK: - 音声セッション

    private nonisolated static func configureVoiceSession() async throws {
        try await Task.detached(priority: .userInitiated) {
            let session = RTCAudioSession.sharedInstance()
            session.lockForConfiguration()
            defer { session.unlockForConfiguration() }
            try session.setCategory(AVAudioSession.Category.playAndRecord.rawValue,
                                    with: [.allowBluetoothHFP, .duckOthers])
            try session.setMode(AVAudioSession.Mode.voiceChat.rawValue)
            try session.setActive(true)
        }.value
    }

    private nonisolated static func deactivateVoiceSession() async {
        await Task.detached(priority: .userInitiated) {
            let session = RTCAudioSession.sharedInstance()
            session.lockForConfiguration()
            defer { session.unlockForConfiguration() }
            try? session.setActive(false)
        }.value
    }

    // MARK: - WebRTC

    static let micDeniedMessage = "マイクの使用が許可されていません"

    func prewarmMicPermission() async {
        _ = await Self.ensureMicPermission()
    }

    private static func ensureMicPermission() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return true
        case .denied:
            return false
        default:
            return await AVAudioApplication.requestRecordPermission()
        }
    }

    private func setupPeerConnection() async {
        guard await Self.ensureMicPermission() else {
            state = .failed(Self.micDeniedMessage)
            sendSignal?(.end)
            return
        }

        do {
            try await Self.configureVoiceSession()
        } catch {
            state = .failed("音声の準備に失敗しました")
        }

        RTCInitializeSSL()
        let factory = RTCPeerConnectionFactory(
            encoderFactory: RTCDefaultVideoEncoderFactory(),
            decoderFactory: RTCDefaultVideoDecoderFactory()
        )
        self.factory = factory

        let config = RTCConfiguration()
        let servers = iceServersProvider?().isEmpty == false
            ? iceServersProvider!() : AppConfig.iceServers
        config.iceServers = servers.map {
            RTCIceServer(urlStrings: $0.urls, username: $0.username, credential: $0.credential)
        }
        config.sdpSemantics = .unifiedPlan
        config.continualGatheringPolicy = .gatherContinually

        let constraints = RTCMediaConstraints(mandatoryConstraints: nil,
                                              optionalConstraints: ["DtlsSrtpKeyAgreement": "true"])
        peerConnection = factory.peerConnection(with: config, constraints: constraints, delegate: self)

        let audioConstraints = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
        let source = factory.audioSource(with: audioConstraints)
        let track = factory.audioTrack(with: source, trackId: "moshi_audio")
        audioTrack = track
        peerConnection?.add(track, streamIds: ["moshi_stream"])
    }

    private func makeOffer() async {
        guard let pc = peerConnection else { return }
        let constraints = RTCMediaConstraints(
            mandatoryConstraints: ["OfferToReceiveAudio": "true", "OfferToReceiveVideo": "false"],
            optionalConstraints: nil
        )
        do {
            let sdp = try await pc.offer(for: constraints)
            try await pc.setLocalDescription(sdp)
            sendSignal?(.sdp(type: "offer", sdp: sdp.sdp))
        } catch {
            state = .failed("接続の開始に失敗しました")
        }
    }

    func handleRemoteSDP(type: String, sdp: String) async {
        guard let pc = peerConnection else { return }
        let sdpType: RTCSdpType = (type == "offer") ? .offer : .answer
        do {
            try await pc.setRemoteDescription(RTCSessionDescription(type: sdpType, sdp: sdp))
            await drainPendingCandidates()

            if sdpType == .offer {
                let constraints = RTCMediaConstraints(
                    mandatoryConstraints: ["OfferToReceiveAudio": "true", "OfferToReceiveVideo": "false"],
                    optionalConstraints: nil
                )
                let answer = try await pc.answer(for: constraints)
                try await pc.setLocalDescription(answer)
                sendSignal?(.sdp(type: "answer", sdp: answer.sdp))
            }
        } catch {
            state = .failed("接続の交渉に失敗しました")
        }
    }

    func handleRemoteCandidate(sdp: String, mLineIndex: Int32, mid: String?) async {
        let candidate = RTCIceCandidate(sdp: sdp, sdpMLineIndex: mLineIndex, sdpMid: mid)
        guard let pc = peerConnection, pc.remoteDescription != nil else {
            pendingCandidates.append(candidate)
            return
        }
        try? await pc.add(candidate)
    }

    private func drainPendingCandidates() async {
        guard let pc = peerConnection else { return }
        let items = pendingCandidates
        pendingCandidates = []
        for c in items { try? await pc.add(c) }
    }

    // MARK: - 後始末

    private func reset() {
        cancelRequestTimeout()
        tickTask?.cancel()
        tickTask = nil
        let wasActive = (state == .active)

        peerConnection?.close()
        peerConnection = nil
        audioTrack = nil
        factory = nil
        pendingCandidates = []
        isCaller = false
        isMuted = false
        isSpeakerOn = false
        startedAt = nil
        elapsed = 0
        state = .idle

        Task { await Self.deactivateVoiceSession() }

        if wasActive { onActiveChanged?(false) }
    }

    private func startRequestTimeout() {
        guard !isDirectCall else { return }
        cancelRequestTimeout()
        requestTimeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(AppConfig.voiceRequestTimeout))
            guard let self, !Task.isCancelled else { return }
            guard self.state == .requesting || self.state == .incoming else { return }
            self.sendSignal?(.decline)
            self.reset()
        }
    }

    private func cancelRequestTimeout() {
        requestTimeoutTask?.cancel()
        requestTimeoutTask = nil
    }

    private func markActive() {
        guard state != .active else { return }
        state = .active
        startedAt = Date()
        Haptics.success()
        onActiveChanged?(true)
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, let s = self.startedAt else { return }
                self.elapsed = Date().timeIntervalSince(s)
            }
        }
    }

    var elapsedLabel: String {
        let t = Int(elapsed)
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

// MARK: - シグナリングの型

enum VoiceSignal {
    case request
    case accept
    case decline
    case end
    case sdp(type: String, sdp: String)
    case ice(sdp: String, mLineIndex: Int32, mid: String?)
}

// MARK: - RTCPeerConnectionDelegate

extension VoiceCallService: RTCPeerConnectionDelegate {

    nonisolated func peerConnection(_ pc: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) {
        Task { @MainActor in
            sendSignal?(.ice(sdp: candidate.sdp,
                             mLineIndex: candidate.sdpMLineIndex,
                             mid: candidate.sdpMid))
        }
    }

    nonisolated func peerConnection(_ pc: RTCPeerConnection,
                                    didChange newState: RTCIceConnectionState) {
        Task { @MainActor in
            switch newState {
            case .connected, .completed:
                markActive()
            case .failed:
                state = .failed("音声が繋がりませんでした")
            case .disconnected, .closed:
                if state == .active { reset() }
            default:
                break
            }
        }
    }

    nonisolated func peerConnectionShouldNegotiate(_ pc: RTCPeerConnection) {}
    nonisolated func peerConnection(_ pc: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}
    nonisolated func peerConnection(_ pc: RTCPeerConnection, didAdd stream: RTCMediaStream) {}
    nonisolated func peerConnection(_ pc: RTCPeerConnection, didRemove stream: RTCMediaStream) {}
    nonisolated func peerConnection(_ pc: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}
    nonisolated func peerConnection(_ pc: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}
    nonisolated func peerConnection(_ pc: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) {}
}
