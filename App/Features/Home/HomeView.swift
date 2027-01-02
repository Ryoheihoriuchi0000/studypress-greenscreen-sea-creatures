import SwiftUI

struct HomeView: View {
    @ObservedObject var session: CallSession
    let endedNote: String?

    @ObservedObject private var profiles = ProfileService.shared
    @ObservedObject private var friends = FriendService.shared
    @ObservedObject private var push = PushService.shared
    @ObservedObject private var wallet = WalletService.shared
    @State private var showFriends = false
    @State private var showFilter = false
    @State private var showPoints = false
    @State private var path = NavigationPath()

    private var friendList: some View {
        FriendListView { peer, name, withVoice in
            showFriends = false
            path = NavigationPath()
            session.callFriend(peer, name: name, withVoice: withVoice)
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            content
                .safeAreaInset(edge: .bottom) { AdBanner() }
                .navigationDestination(isPresented: $showFriends) { friendList }
                .navigationDestination(isPresented: $showPoints) { PointsView() }
                .sheet(isPresented: $showFilter) {
                    FilterSheet { filter in
                        showFilter = false
                        if let filter { session.startMatching(filter: filter) } else { showPoints = true }
                    }
                }
                .onChange(of: push.pendingOpenFriends) {
                    guard push.pendingOpenFriends else { return }
                    push.pendingOpenFriends = false
                    showFriends = true
                }
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        NavigationLink {
                            SettingsView()
                        } label: {
                            AvatarView(symbol: profiles.me?.avatarSymbol,
                                       name: profiles.me?.displayName ?? "",
                                       seed: profiles.me?.id ?? "",
                                       size: 30)
                        }
                    }
                    if wallet.state != nil {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            NavigationLink { PointsView() } label: {
                                HStack(spacing: 6) {
                                    PointCoin(size: 18)
                                    Text("\(wallet.points)")
                                        .font(.utaTitle(16))
                                        .foregroundStyle(Color.utaTextPrimary)
                                }
                                .padding(.horizontal, 4)
                            }
                            .accessibilityLabel("ポイント \(wallet.points)")
                        }
                        if #available(iOS 26.0, *) {
                            ToolbarSpacer(.fixed, placement: .navigationBarTrailing)
                        }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        HStack(spacing: 16) {
                            NavigationLink {
                                friendList
                            } label: {
                                Image(systemName: "person.2")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(Color.utaTextSecondary)
                                    .overlay(alignment: .topTrailing) {
                                        if friends.pendingCount > 0 {
                                            Circle()
                                                .fill(Color.utaRed)
                                                .frame(width: 8, height: 8)
                                                .offset(x: 5, y: -3)
                                        }
                                    }
                            }
                            NavigationLink {
                                HistoryListView()
                            } label: {
                                Image(systemName: "clock.arrow.circlepath")
                                    .font(.system(size: 17, weight: .medium))
                                    .foregroundStyle(Color.utaTextSecondary)
                            }
                        }
                    }
                }
                .toolbarBackground(.hidden, for: .navigationBar)
        }
        .tint(Color.utaAccentSoft)
    }

    private func headline(title: CGFloat, brand: CGFloat, gap: CGFloat, top: CGFloat) -> some View {
        VStack(spacing: gap) {
            Text("会話があるのは、\nマッチ中だけ")
                .font(.utaTitle(title))
                .foregroundStyle(Color.utaTextPrimary)
                .multilineTextAlignment(.center)
                .lineSpacing(6)

            Text("うたかた")
                .font(.system(size: brand, weight: .heavy))
                .foregroundStyle(Color.utaAccentSoft)
                .padding(.top, top)

            Text("切れば、その場の会話は終わる。")
                .font(.utaBody(13))
                .foregroundStyle(Color.utaTextSecondary)
        }
    }

    private var content: some View {
        ZStack {
            UtaBackground()

            VStack(spacing: 0) {
                Spacer()

                ViewThatFits(in: .vertical) {
                    headline(title: 28, brand: 46, gap: 10, top: 18)
                    headline(title: 24, brand: 38, gap: 8, top: 10)
                    headline(title: 18, brand: 28, gap: 5, top: 2)
                }
                .layoutPriority(1)

                Spacer()

                if let endedNote {
                    Text(endedNote)
                        .font(.utaCaption(12))
                        .foregroundStyle(Color.utaTextSecondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.utaBgCard)
                        .clipShape(Capsule())
                        .padding(.bottom, 18)
                        .transition(.opacity)
                }

                if let daily = wallet.state?.daily, !daily.claimed {
                    DailyPointsCard(daily: daily)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 20)
                        .transition(.opacity)
                }

                Button {
                    session.startMatching()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                        Text("はなしかける")
                    }
                    .font(.utaTitle(18))
                    .foregroundStyle(Color.utaTextPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(
                            colors: [Color.utaAccent, Color.utaAccentDim],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Capsule())
                    .shadow(color: Color.utaAccent.opacity(0.4), radius: 18, y: 6)
                }
                .padding(.horizontal, 32)

                if wallet.state != nil {
                    Button { showFilter = true } label: {
                        HStack(spacing: 9) {
                            PhIcon("ph-sliders-horizontal", 18).foregroundStyle(Color.utaAccentSoft)
                            Text("相手を絞る").font(.utaTitle(15))
                            FilterPrice()
                        }
                        .foregroundStyle(Color.utaTextPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.utaBgCard, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.utaAccentSoft.opacity(0.33), lineWidth: 1))
                        .contentShape(Capsule())
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 12)
                }

                Text("打った言葉だけが相手に届きます。\n会話はこの端末の中にだけ残ります。")
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)
                    .padding(.bottom, 28)
                    .padding(.horizontal, 32)
            }
            .animation(.easeInOut(duration: 0.25), value: wallet.state?.daily.claimed)
        }
    }
}
