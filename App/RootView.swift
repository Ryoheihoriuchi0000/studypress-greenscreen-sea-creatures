import SwiftUI

struct RootView: View {
    @StateObject private var session = CallSession()
    @ObservedObject private var auth = AuthService.shared
    @ObservedObject private var profiles = ProfileService.shared
    @ObservedObject private var push = PushService.shared
    @Environment(\.scenePhase) private var scenePhase

    @State private var endedNote: String?
    @State private var askedForPush = false
    @State private var askedForTracking = false
    @AppStorage("tutorialSeenVersion") private var tutorialSeenVersion = 0

    private func connectIfReady() {
        guard auth.uid != nil,
              let me = profiles.me, me.isComplete, me.isAdult,
              tutorialSeenVersion >= TutorialView.currentVersion else { return }
        session.handleForeground()
    }

    var body: some View {
        ZStack {
            if !auth.isReady || auth.uid == nil {
                UtaBackground()
                VStack(spacing: 14) {
                    ProgressView().tint(Color.utaAccentSoft)
                    if let msg = auth.errorMessage {
                        Text(msg)
                            .font(.utaCaption(12))
                            .foregroundStyle(Color.utaTextMuted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                }
            } else if let me = profiles.me, !me.isAgeVerified {
                AgeGateView()
                    .transition(.opacity)
            } else if let me = profiles.me, !me.isAdult {
                UnderageView()
                    .transition(.opacity)
            } else if let me = profiles.me, !me.isComplete {
                NavigationStack { ProfileEditView(isFirstTime: true) }
                    .tint(Color.utaAccentSoft)
                    .transition(.opacity)
            } else if profiles.me == nil {
                UtaBackground()
                ProgressView().tint(Color.utaAccentSoft)
            } else if tutorialSeenVersion < TutorialView.currentVersion {
                TutorialView(isFirstTime: true) {
                    withAnimation { tutorialSeenVersion = TutorialView.currentVersion }
                }
                .transition(.opacity)
            } else {
                main
            }
        }
        .animation(.easeInOut(duration: 0.25), value: auth.uid)
        .animation(.easeInOut(duration: 0.25), value: profiles.me?.isComplete)
        .animation(.easeInOut(duration: 0.25), value: profiles.me?.isAgeVerified)
        .preferredColorScheme(.dark)
        .task { auth.start() }
        .onChange(of: auth.uid) {
            if let uid = auth.uid {
                profiles.start(uid: uid)
                FriendService.shared.start(uid: uid)
                push.start(uid: uid)
                Task { await WalletService.shared.start() }
                connectIfReady()
            } else {
                profiles.stop()
                FriendService.shared.stop()
                push.stop()
            }
        }
        .onChange(of: profiles.me?.isComplete) { connectIfReady() }
        .onChange(of: tutorialSeenVersion) { connectIfReady() }
        .onChange(of: profiles.me) {
            session.updateIdentity(profile: profiles.me)
        }
        .onChange(of: push.pendingCallPeer) {
            guard push.pendingCallPeer != nil else { return }
            push.pendingCallPeer = nil
            if session.stage == .home { session.handleIncomingPush() }
        }
        .alert("お知らせ", isPresented: .init(
            get: { session.alertMessage != nil },
            set: { if !$0 { session.alertMessage = nil } }
        )) {
            Button("OK") { session.alertMessage = nil }
        } message: {
            Text(session.alertMessage ?? "")
        }
    }

    private var main: some View {
        ZStack {
            switch session.stage {
            case .home:
                HomeView(session: session, endedNote: endedNote)
                    .transition(.opacity)

            case .matching:
                MatchingView(session: session)
                    .transition(.opacity)

            case .confirming:
                MatchFoundView(session: session)
                    .transition(.opacity)

            case .incoming:
                IncomingCallView(session: session)
                    .transition(.opacity)

            case .call:
                CallView(session: session)
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))

            case .ended:
                UtaBackground()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: session.stage)
        .task {
            guard !askedForTracking else { return }
            askedForTracking = true
            try? await Task.sleep(for: .milliseconds(600))
            await AdService.shared.requestTrackingIfNeeded()
            Task { await AdService.shared.refreshRemoteSettings() }
            await AdService.shared.start()
        }
        .onChange(of: session.stage) {
            if case let .ended(note) = session.stage {
                endedNote = note
                session.backToHome()
                if !askedForPush {
                    askedForPush = true
                    Task {
                        await PushService.shared.requestAuthorization()
                        await AdService.shared.start()
                    }
                }
            } else if session.stage == .matching {
                endedNote = nil
            }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .background { session.handleBackground() }
            if scenePhase == .active {
                Task { await WalletService.shared.refresh() }
                connectIfReady()
                Task { await push.refresh() }
            }
        }
    }
}
