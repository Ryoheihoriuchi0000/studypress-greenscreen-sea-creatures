import SwiftUI
import UIKit

struct SettingsView: View {
    @ObservedObject private var profiles = ProfileService.shared
    @ObservedObject private var auth = AuthService.shared
    @ObservedObject private var blocks = BlockStore.shared
    @ObservedObject private var push = PushService.shared
    @ObservedObject private var wallet = WalletService.shared
    @Environment(\.scenePhase) private var scenePhase

    @State private var showDeleteConfirm = false
    @State private var deleteError: String?
    @State private var busy = false
    @State private var pushAuthorized = false

    var body: some View {
        ZStack {
            UtaBackground()

            List {
                Section {
                    NavigationLink {
                        ProfileEditView(isFirstTime: false)
                    } label: {
                        HStack(spacing: 12) {
                            AvatarView(symbol: wallet.avatarSymbol(or: profiles.me?.avatarSymbol),
                                       name: profiles.me?.displayName ?? "",
                                       seed: profiles.me?.id ?? "",
                                       size: 46)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(profiles.me?.displayName ?? "")
                                    .font(.utaBody(16))
                                    .foregroundStyle(Color.utaTextPrimary)
                                Text(profileDetail)
                                    .font(.utaCaption(11))
                                    .foregroundStyle(Color.utaTextMuted)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Color.utaBgCard)
                }

                Section {
                    Toggle(isOn: Binding(
                        get: { push.isEnabled && pushAuthorized },
                        set: { on in
                            Task {
                                if on {
                                    let ok = await PushService.shared.setEnabled(true)
                                    pushAuthorized = await PushService.shared.isAuthorized
                                    if !ok { openSystemSettings() }
                                } else {
                                    await PushService.shared.setEnabled(false)
                                }
                            }
                        }
                    )) {
                        HStack(spacing: 12) {
                            Image(systemName: "bell")
                                .font(.system(size: 15))
                                .foregroundStyle(Color.utaAccentSoft)
                                .frame(width: 22)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("通知")
                                    .font(.utaBody(15))
                                    .foregroundStyle(Color.utaTextPrimary)
                                Text(pushNote)
                                    .font(.utaCaption(11))
                                    .foregroundStyle(push.isEnabled && pushAuthorized
                                                     ? Color.utaTextMuted : Color.utaRed)
                            }
                        }
                    }
                    .tint(Color.utaAccent)
                    .listRowBackground(Color.utaBgCard)

                    if wallet.state != nil {
                        Toggle(isOn: Binding(
                            get: { wallet.wantsWaitNotify },
                            set: { on in Task { await wallet.setWaitNotify(on) } }
                        )) {
                            HStack(spacing: 12) {
                                Image(systemName: "person.wave.2")
                                    .font(.system(size: 15))
                                    .foregroundStyle(Color.utaAccentSoft)
                                    .frame(width: 22)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("話せる相手が待っている時の通知")
                                        .font(.utaBody(15))
                                        .foregroundStyle(Color.utaTextPrimary)
                                    Text("1日に2回まで。夜中は届きません")
                                        .font(.utaCaption(11))
                                        .foregroundStyle(Color.utaTextMuted)
                                }
                            }
                        }
                        .tint(Color.utaAccent)
                        .disabled(!(push.isEnabled && pushAuthorized))
                        .listRowBackground(Color.utaBgCard)
                    }

                    row("ブロックした相手", "hand.raised",
                        badge: blocks.ids.isEmpty ? nil : "\(blocks.ids.count)") {
                        BlockedUsersView()
                    }
                    row("守ってほしいこと", "heart.text.square") { GuidelinesView() }
                } header: {
                    header("安全")
                }

                Section {
                    row("使い方", "questionmark.circle") { TutorialView() }
                } header: {
                    header("はじめての方へ")
                }

                if AppConfig.showsSisterApp {
                Section {
                    appRow("MoshimojiIcon", "もしもじ",
                           "話すと文字になる匿名チャット", Legal.sisterAppURL)
                    appRow("HimomenIcon", "ヒモ面接",
                           "面接で相手を選ぶマッチング", Legal.himomenURL)
                } header: {
                    header("おすすめのアプリ")
                }
                }

                Section {
                    row("利用規約", "doc.text") { TermsView() }
                    Link(destination: Legal.privacyPolicyURL) {
                        HStack(spacing: 12) {
                            Image(systemName: "lock.shield")
                                .font(.system(size: 15))
                                .foregroundStyle(Color.utaAccentSoft)
                                .frame(width: 22)
                            Text("プライバシーポリシー")
                                .font(.utaBody(15))
                                .foregroundStyle(Color.utaTextPrimary)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.utaTextMuted)
                        }
                    }
                    .listRowBackground(Color.utaBgCard)
                } header: {
                    header("規約")
                } footer: {
                    Text("お問い合わせ: \(Legal.contactEmail)")
                        .font(.utaCaption(11))
                        .foregroundStyle(Color.utaTextMuted)
                        .textSelection(.enabled)
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Text("アカウントを削除")
                            .font(.utaBody(15))
                            .foregroundStyle(Color.utaRed)
                    }
                    .listRowBackground(Color.utaBgCard)
                } footer: {
                    Text("このアカウントはこの端末にだけあります。機種を変えると引き継げません。サインアウトは用意していません（サインアウト＝アカウント消失になるため）。")
                        .font(.utaCaption(11))
                        .foregroundStyle(Color.utaTextMuted)
                }

                Section {
                    EmptyView()
                } footer: {
                    Text("うたかた Ver. \(version)")
                        .font(.utaCaption(11))
                        .foregroundStyle(Color.utaTextMuted)
                        .frame(maxWidth: .infinity)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)

            if busy {
                Color.black.opacity(0.35).ignoresSafeArea()
                ProgressView().tint(Color.utaAccentSoft)
            }
        }
        .task { pushAuthorized = await PushService.shared.isAuthorized }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                Task { pushAuthorized = await PushService.shared.isAuthorized }
            }
        }
        .safeAreaInset(edge: .bottom) { AdBanner() }
        .navigationTitle("設定")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .confirmationDialog("アカウントを削除しますか？", isPresented: $showDeleteConfirm,
                            titleVisibility: .visible) {
            Button("削除する", role: .destructive) { Task { await deleteAccount() } }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text(deleteNote)
        }
        .alert("削除できませんでした", isPresented: .init(
            get: { deleteError != nil },
            set: { if !$0 { deleteError = nil } }
        )) {
            Button("OK") { deleteError = nil }
        } message: {
            Text(deleteError ?? "")
        }
    }

    private var pushNote: String {
        if !pushAuthorized { return "iPhone の設定で通知が許可されていません" }
        if !push.isEnabled { return "オフのままだと、フレンドから呼ばれても気づけません" }
        return "フレンド申請と呼び出しを受け取れます"
    }

    private var deleteNote: String {
        var s = "フレンドとプロフィールが消え、元に戻せません。\n通話履歴もこの端末から消えます。"
        if wallet.state != nil { s += "\nポイントと買った物も消えます。" }
        if wallet.isPlus { s += "\nうたかたPlusの解約は、App Storeの「サブスクリプション」からお願いします。" }
        return s
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    private var profileDetail: String {
        guard let me = profiles.me else { return "" }
        let age = me.age.map { "\($0)歳" } ?? ""
        return me.gender == .undisclosed ? age : "\(age)・\(me.gender.label)"
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private func appRow(_ image: String, _ title: String, _ note: String,
                        _ url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 12) {
                Image(image)
                    .resizable()
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.utaBody(15))
                        .foregroundStyle(Color.utaTextPrimary)
                    Text(note)
                        .font(.utaCaption(11))
                        .foregroundStyle(Color.utaTextMuted)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.utaTextMuted)
            }
        }
        .listRowBackground(Color.utaBgCard)
    }

    private func header(_ t: String) -> some View {
        Text(t)
            .font(.utaCaption(12))
            .foregroundStyle(Color.utaTextSecondary)
    }

    private func row(_ title: String, _ icon: String, badge: String? = nil,
                     @ViewBuilder destination: () -> some View) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.utaAccentSoft)
                    .frame(width: 22)
                Text(title)
                    .font(.utaBody(15))
                    .foregroundStyle(Color.utaTextPrimary)
                Spacer()
                if let badge {
                    Text(badge)
                        .font(.utaCaption(12))
                        .foregroundStyle(Color.utaTextMuted)
                }
            }
        }
        .listRowBackground(Color.utaBgCard)
    }

    private func deleteAccount() async {
        guard let uid = auth.uid else { return }
        deleteError = nil
        busy = true
        defer { busy = false }
        guard await wallet.deleteAll() else {
            deleteError = "ポイントを削除できませんでした。通信環境を確認してください。"
            return
        }
        await PushService.shared.clearToken()

        guard await profiles.deleteEverything(uid: uid) else {
            deleteError = profiles.errorMessage
                ?? "データを削除できませんでした。通信環境を確認してください。"
            profiles.errorMessage = nil
            return
        }

        HistoryStore.shared.deleteAll()
        BlockStore.shared.unblockAll()
        if await !auth.deleteAccount() {
            deleteError = auth.errorMessage ?? "アカウントを削除できませんでした。"
            auth.errorMessage = nil
        }
    }
}
