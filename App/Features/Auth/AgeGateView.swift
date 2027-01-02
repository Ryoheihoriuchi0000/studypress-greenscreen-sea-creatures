import SwiftUI

struct AgeGateView: View {
    @ObservedObject private var service = ProfileService.shared
    @ObservedObject private var auth = AuthService.shared

    @State private var birthYear: Int?
    @State private var confirmed = false
    @State private var busy = false

    private let years: [Int] = {
        let now = Calendar.current.component(.year, from: Date())
        return Array(((now - 100)...(now - 10)).reversed())
    }()

    private var declaredAge: Int? {
        guard let birthYear else { return nil }
        return Calendar.current.component(.year, from: Date()) - birthYear
    }

    var body: some View {
        NavigationStack {
            content
        }
        .tint(Color.utaAccentSoft)
    }

    private var content: some View {
        ZStack {
            UtaBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    VStack(alignment: .leading, spacing: 8) {
                        Text("生まれた年")
                            .font(.utaCaption(12))
                            .foregroundStyle(Color.utaTextSecondary)
                            .padding(.leading, 4)

                        Picker("", selection: $birthYear) {
                            Text("選択してください").tag(Int?.none)
                            ForEach(years, id: \.self) { y in
                                Text("\(String(y))年").tag(Int?.some(y))
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(Color.utaAccentSoft)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color.utaBgCard)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        if let declaredAge {
                            Text("\(declaredAge)歳として登録されます")
                                .font(.utaCaption(11))
                                .foregroundStyle(Color.utaTextMuted)
                                .padding(.leading, 4)
                        }
                    }

                    Button {
                        confirmed.toggle()
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: confirmed ? "checkmark.square.fill" : "square")
                                .font(.system(size: 20))
                                .foregroundStyle(confirmed ? Color.utaAccent : Color.utaTextMuted)
                            Text("入力した内容に間違いがないこと、18歳以上であること、利用規約とプライバシーポリシーに同意することを確認しました")
                                .font(.utaBody(13))
                                .foregroundStyle(Color.utaTextPrimary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .background(Color.utaBgCard)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    HStack(spacing: 14) {
                        NavigationLink { TermsView() } label: {
                            Text("利用規約").font(.utaCaption(12))
                        }
                        Link(destination: Legal.privacyPolicyURL) {
                            Text("プライバシーポリシー").font(.utaCaption(12))
                        }
                        NavigationLink { GuidelinesView() } label: {
                            Text("守ってほしいこと").font(.utaCaption(12))
                        }
                    }
                    .foregroundStyle(Color.utaAccentSoft)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    note

                    Button {
                        Task { await submit() }
                    } label: {
                        Text("確認して進む")
                            .font(.utaTitle(16))
                            .foregroundStyle(Color.utaTextPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(canSubmit ? Color.utaAccent : Color.utaSurface)
                            .clipShape(Capsule())
                    }
                    .disabled(!canSubmit || busy)

                }
                .padding(20)
            }

            if busy {
                Color.black.opacity(0.35).ignoresSafeArea()
                ProgressView().tint(Color.utaAccentSoft)
            }
        }
    }

    private var canSubmit: Bool { birthYear != nil && confirmed }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("年齢の確認")
                .font(.utaTitle(26))
                .foregroundStyle(Color.utaTextPrimary)
            Text("知らない相手と繋がるアプリのため、\n18歳以上の方だけがご利用いただけます。")
                .font(.utaBody(14))
                .foregroundStyle(Color.utaTextSecondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 30)
        .padding(.bottom, 4)
    }

    private var note: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("身分証やクレジットカードの提出は求めません", systemImage: "hand.raised")
            Label("一度登録した生年はあとから変更できません", systemImage: "lock")
            Label("相手に見えるのは年齢帯（20代 など）だけです", systemImage: "eye")
        }
        .font(.utaCaption(12))
        .foregroundStyle(Color.utaTextMuted)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.utaBgCard.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func submit() async {
        guard let uid = auth.uid, birthYear != nil else { return }
        busy = true
        defer { busy = false }

        var profile = service.me ?? UserProfile(id: uid)
        profile.birthYear = birthYear
        profile.ageVerifiedAt = Date()
        await service.save(profile)
    }
}

struct UnderageView: View {
    var body: some View {
        ZStack {
            UtaBackground()

            VStack(spacing: 16) {
                Spacer()

                Image(systemName: "person.crop.circle.badge.exclamationmark")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(Color.utaTextMuted)

                Text("ご利用いただけません")
                    .font(.utaTitle(20))
                    .foregroundStyle(Color.utaTextPrimary)

                Text("このアプリは18歳以上の方を対象としています。\nご登録の生年では利用を開始できません。")
                    .font(.utaBody(14))
                    .foregroundStyle(Color.utaTextSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 32)

                Spacer()

                Text("お手数ですが、アプリを削除してください。")
                    .font(.utaCaption(12))
                    .foregroundStyle(Color.utaTextMuted)
                    .padding(.bottom, 44)
            }
        }
    }
}
