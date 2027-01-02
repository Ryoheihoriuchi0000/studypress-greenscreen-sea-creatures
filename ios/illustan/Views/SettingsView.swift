import SwiftUI

struct SettingsView: View {
    @Environment(Study.self) private var study
    @Environment(\.dismiss) private var dismiss
    @State private var plan = false
    @State private var guide = false
    @State private var accent = false
    @State private var icon = false
    @State private var erase = false
    @State private var restored: String?
    @State private var buy = false
    @State private var next: Int?  // the look that was tapped without Plus
    @State private var user: Bool?  // the page of the account: signed in or not
    @Environment(Account.self) private var account
    @State private var check = false
    @State private var checking = false
    @Environment(Ads.self) private var ads
    @Environment(PlusStore.self) private var store
    @AppStorage(Hello.key) private var hello = ""
    @State private var naming = false
    @AppStorage(Look.key) private var look = Look.light.rawValue
    @Environment(\.colorScheme) private var scheme
    /// Opens a new mail with the address and the subject filled in, as in the sister apps.
    private static let mail = URL(string: "mailto:support@example.com?subject=" + "ロゼ お問い合わせ".addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        + "&body=" + "種類（改善要望・不具合報告・その他）：\r\n\r\n内容：\r\n".addingPercentEncoding(withAllowedCharacters: .alphanumerics)!)!
    private let site = "https://ryoheihoriuchi0000.github.io/roze-"

    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "設定") { EmptyView() } right: { IconButton(name: "xmark", label: "閉じる") { dismiss() }.padding(.trailing, -10).accessibilityIdentifier("close") }
            ScrollView {
                VStack(spacing: 0) {
                    part("Plusプラン") {
                        // The first rows, as in the sister apps: what Plus does and that it is on; then the purchases made before.
                        Button { buy = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "crown.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.onSun).frame(width: 30, height: 30).background(Color.sun, in: RoundedRectangle(cornerRadius: 8))
                                    .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Color.ink, lineWidth: 2) }
                                label("ロゼ Plus", "単語数の上限なし・カラーの絵・広告なし"); Spacer(minLength: 16)
                                Image(systemName: study.plus ? "checkmark.seal.fill" : "chevron.right").font(.system(size: study.plus ? 19 : 14, weight: .bold)).foregroundStyle(Color.ink).accessibilityLabel(study.plus ? "有効" : "")
                            }
                            .frame(minHeight: 68).contentShape(Rectangle()).line()
                        }.accessibilityIdentifier("plus-row")
                        Button { Task { if let t = await store.restore().text { restored = t } } } label: { row("購入を復元", store.busy ? "復元中" : "", "Plusプランが反映されない場合に使用します") }.disabled(store.busy).accessibilityIdentifier("restore-row")
                    }
                    part("使い方") {
                        Button { guide = true } label: { row("アプリの使い方", "", "学習の進め方・復習・単語帳・コアなどの説明") }.accessibilityIdentifier("guide-row")
                        Button { dismiss(); Tips.shared.again() } label: { row("チュートリアルをもう一度見る", "", "最初の説明から順に表示します") }.accessibilityIdentifier("tips-again")
                    }
                    part("アカウント") {
                        if Account.on { Button { withAnimation(.snappy) { user = account.uid != nil } } label: { row("アカウント", name, "記録とPlusプランを同期できます", soft: true) }.accessibilityIdentifier("account") }
                        Button { naming = true } label: { row("名前", hello, "ホームのあいさつに表示されます") }.accessibilityIdentifier("name-row")
                    }
                    part("学習") {
                        Button { plan = true } label: { row("1日の単語数", "\(study.perDay.formatted())語", "1日に新しく学習する単語の数") }
                        menu("pics", "ピクトグラムのカラー", inColor ? "カラー" : "モノクロ", "単語の絵の色") {
                            Picker("ピクトグラムのカラー", selection: Binding(get: { inColor }, set: { Theme.shared.mono = !$0; Haptic.pick.play(); if $0, !study.plus { buy = true } })) { Text("モノクロ").tag(false); Text("カラー").tag(true) }
                        }
                        Toggle(isOn: Binding(get: { study.s.sound }, set: { study.setSound($0); Haptic.pick.play() })) { label("出題時に音声を再生", "問題が表示された時に、単語を読み上げます") }.tint(Color.knob).frame(minHeight: 68).line()
                        Button { withAnimation(.snappy) { erase = true } } label: { row("学習の記録を削除", "", "単語帳を選んで、覚えた単語の記録を削除します") }.accessibilityIdentifier("erase")
                    }
                    part("カラーのカスタマイズ") {
                        Button { accent = true } label: { row("アクセントカラー", "", "ボタンやホームの円に使う色", dot: true) }.accessibilityIdentifier("accent")
                        menu("look", "外観モード", (study.plus ? Look(rawValue: look) ?? .light : .light).name, "アプリの背景の色") {
                            Picker("外観モード", selection: Binding(get: { Look.now(study.plus).rawValue }, set: { Haptic.pick.play(); if study.plus { look = $0 } else if $0 != Look.light.rawValue { next = $0; buy = true } })) { ForEach(Look.allCases, id: \.rawValue) { l in Label { Text(l.name) } icon: { Image(uiImage: l.dot(dark: scheme == .dark)).renderingMode(.original) }.tag(l.rawValue) } }
                        }
                        if UIApplication.shared.supportsAlternateIcons { Button { icon = true } label: { row("アプリのアイコン", "", "iPhone のホーム画面に表示されるアイコンの色", tile: true) }.accessibilityIdentifier("icon") }
                    }
                    part("サポート") {
                        Link(destination: Self.mail) { row("お問い合わせ", "", "改善要望・不具合報告・その他をメールで送信できます") }.accessibilityIdentifier("mail")
                        Link(destination: URL(string: site + "support.html")!) { row("サポートページ", "", "よくある質問をまとめたページです") }
                    }
                    part("アプリについて") {
                        Link(destination: URL(string: site + "terms.html")!) { row("利用規約") }
                        Link(destination: URL(string: site + "privacy.html")!) { row("プライバシーポリシー") }
                        Link(destination: URL(string: site + "credits.html")!) { row("出典とライセンス") }
                        HStack { Text("バージョン"); Spacer(); Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") }.frame(height: 56).line()
                    }
                    if check {  // as in Laynotes: only for the owner
                        part("自分用") {
                            menu("plus-test", "Plus の状態", store.test.map { $0 ? "Plus にする" : "無料にする" } ?? "自動") {
                                Picker("Plus の状態", selection: Binding(get: { store.test }, set: { store.setTest($0); Haptic.pick.play() })) {
                                    Text("自動").tag(Bool?.none); Text("Plus にする").tag(Bool?.some(true)); Text("無料にする").tag(Bool?.some(false))
                                }
                            }
                            Toggle("広告を表示", isOn: Binding(get: { ads.on }, set: { ads.setTest($0); Haptic.pick.play() })).tint(Color.knob).frame(height: 56).line().accessibilityIdentifier("ads-on")
                            Button { checking = true } label: { row("絵の確認", "\(Checks.shared.words.count + Checks.shared.cores.count)") }.accessibilityIdentifier("check")
                        }
                    }
                    Text("TOEIC、TOEFL、TOEFL iBT は ETS の登録商標です。英検® は、公益財団法人 日本英語検定協会の登録商標です。IELTS は共同所有者（British Council、IDP IELTS、Cambridge University Press & Assessment）の登録商標です。このアプリは、これらの団体の承認や推奨を受けたものではありません。")
                        .font(.system(size: 12)).foregroundStyle(Color.sub).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 20)
                    Text(verbatim: "© Artemis").font(.system(size: 12)).foregroundStyle(Color.sub).padding(.top, 14)
                }
                .buttonStyle(Touch()).font(.system(size: 16, weight: .bold)).padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .accessibilityHidden(user != nil || erase)
        .overlay { if let user { AccountView(signedIn: user) { withAnimation(.snappy) { self.user = nil } }.transition(.move(edge: .trailing)).zIndex(1) } }
        .overlay { if erase { EraseView { withAnimation(.snappy) { erase = false } }.transition(.move(edge: .trailing)).zIndex(1) } }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .fullScreenCover(isPresented: $naming) { NameView(back: { naming = false }) { naming = false } }
        .fullScreenCover(isPresented: $guide) { Small { GuideView() } }
        .fullScreenCover(isPresented: $plan) { BooksView(plan: true) }
        .fullScreenCover(isPresented: $accent) { AccentView() }
        .fullScreenCover(isPresented: $icon) { IconView() }
        .fullScreenCover(isPresented: $buy, onDismiss: { if study.plus, let next { look = next }; next = nil }) { PlusView() }
        .task(id: account.owner) { check = await Checks.allowed(account) }
        .fullScreenCover(isPresented: $checking) { CheckView() }
        .alert(restored ?? "", isPresented: Binding(get: { restored != nil }, set: { if !$0 { restored = nil } })) { Button("OK") { Haptic.tap.play() } }
    }
    private var name: String { account.uid == nil ? "未ログイン" : account.email ?? "Apple アカウント" }
    private var inColor: Bool { study.plus && !Theme.shared.mono }  // color is a part of Plus
    /// The rows of one kind under their name.
    @ViewBuilder private func part(_ t: String, @ViewBuilder _ rows: () -> some View) -> some View {
        Text(t).accessibilityAddTraits(.isHeader).font(.system(size: 13, weight: .bold)).foregroundStyle(Color.sub).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 24).padding(.bottom, 8).padding(.leading, 4)
        VStack(spacing: 0) { rows() }.padding(.horizontal, 16).padding(.bottom, -2).clipped().tile()  // the line under the last row is cut off
    }
    private func row(_ t: String, _ v: String = "", _ says: String = "", dot: Bool = false, tile: Bool = false, soft: Bool = false) -> some View {
        HStack { label(t, says); Spacer(minLength: 12); Text(v).font(.system(size: 16, weight: soft ? .medium : .bold)).foregroundStyle(soft ? Color.sub : Color.ink).lineLimit(1).truncationMode(.middle); if dot { Circle().fill(Color.sun).overlay { Circle().strokeBorder(Color.ink, lineWidth: 2.5) }.frame(width: 26, height: 26).accessibilityLabel(Theme.shared.tone.name) }; if tile { IconTile(side: 32) }; Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)) }
            .foregroundStyle(Color.ink).frame(minHeight: says.isEmpty ? 56 : 68).contentShape(Rectangle()).line()
    }
    /// A row with a menu. The system takes the label of an open menu off the page, so the menu lies over the row, and the row stays.
    private func menu(_ id: String, _ t: String, _ v: String, _ says: String = "", @ViewBuilder _ choices: @escaping () -> some View) -> some View {
        row(t, v, says).accessibilityHidden(true).overlay {
            Menu(content: choices) { Color.clear.contentShape(Rectangle()) }
                .accessibilityLabel([t, says, v].filter { !$0.isEmpty }.joined(separator: "、")).accessibilityIdentifier(id)
        }
    }
    /// The name of a row, and under it what it is for.
    private func label(_ t: String, _ says: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(t).lineLimit(1).minimumScaleFactor(0.8)
            if !says.isEmpty { Text(verbatim: worded(says)).accessibilityLabel(says).font(.system(size: 12, weight: .medium)).foregroundStyle(Color.sub).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(.vertical, says.isEmpty ? 0 : 11).layoutPriority(1)
    }
}

/// Settings > 学習の記録を削除: the record of single books, or everything.
private struct EraseView: View {
    let close: () -> Void
    @Environment(Study.self) private var study
    @Environment(Account.self) private var account
    @State private var all = false
    @State private var picked: Set<String> = []
    @State private var ask = false
    @State private var asked = ""  // stays while the question goes away
    var body: some View {
        let books = study.studied, chosen = books.filter { picked.contains($0.id) }
        VStack(spacing: 0) {
            PageHead(title: "学習の記録を削除") { IconButton(name: "chevron.left", label: "戻る", action: close).padding(.leading, -14).accessibilityIdentifier("erase-back") } right: { EmptyView() }
            ScrollView {
                VStack(spacing: 20) {
                    Button { all.toggle(); picked = [] } label: { row(all, nil, "すべて", "覚えた単語・星・カレンダーの記録") }
                        .accessibilityAddTraits(all ? .isSelected : []).accessibilityIdentifier("erase-all").padding(.horizontal, 16).tile(18)
                    if !books.isEmpty {
                        VStack(spacing: 0) { ForEach(books) { b in one(b) } }.padding(.horizontal, 16).padding(.bottom, -2).clipped().tile(18)  // the line under the last row is cut off
                    }
                }
                .buttonStyle(Touch(feel: .pick)).padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            }
            Button(all ? "すべての記録を削除" : chosen.isEmpty ? "記録を削除" : "\(chosen.count)冊の記録を削除") { asked = title(chosen); ask = true }
                .buttonStyle(BigButton(fill: .danger, text: .white)).disabled(!all && chosen.isEmpty).accessibilityIdentifier("erase-go").padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 16)
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
        .confirmationDialog(asked, isPresented: $ask, titleVisibility: .visible) {
            Button("削除", role: .destructive) { go(chosen) }
            Button("キャンセル", role: .cancel) { Haptic.back.play() }
        } message: { Text(says) }
    }
    private func title(_ b: [Book]) -> String { (all ? "学習" : b.count == 1 ? b[0].title : "\(b.count)冊") + "の記録を削除しますか？" }
    private var says: String {
        guard all else { return Study.overText(account.uid != nil) }
        return "覚えた単語、星、カレンダーの記録がすべて削除されます。" + (account.uid == nil ? "" : "同じアカウントのほかの端末の記録も削除されます。") + "元に戻せません。"
    }
    private func go(_ b: [Book]) {
        if all { study.eraseAll(everywhere: account.uid != nil) } else { study.startOver(b.map(\.id)) }
        all = false; picked = []; Haptic.erase.play()
    }
    private func one(_ b: Book) -> some View {
        let on = picked.contains(b.id)
        return Button { all = false; if on { picked.remove(b.id) } else { picked.insert(b.id) } } label: { row(on, b, b.title, "覚えた \(study.learned(in: b).formatted()) / \(b.words.count.formatted())").line() }
            .accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("erase-" + b.id)
    }
    private func row(_ on: Bool, _ b: Book?, _ t: String, _ v: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                if on { Circle().fill(Color.ink); Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(Color.paper) } else { Circle().strokeBorder(Color.off, lineWidth: 2.5) }
            }
            .frame(width: 26, height: 26).accessibilityHidden(true)
            if let b { LeatherBook(color: .level(b), tall: true) { EmptyView() }.frame(width: 40, height: 55).accessibilityHidden(true) }
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: t).font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(verbatim: v).font(.system(size: 12, weight: .medium)).foregroundStyle(Color.sub).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .frame(height: 78).contentShape(Rectangle())
    }
}

extension View {
    func line() -> some View { overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 2) } }
}
