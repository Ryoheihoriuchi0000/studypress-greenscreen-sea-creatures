import SwiftUI

struct ProfileEditView: View {
    let isFirstTime: Bool

    @ObservedObject private var service = ProfileService.shared
    @ObservedObject private var auth = AuthService.shared
    @Environment(\.dismiss) private var dismiss

    @ObservedObject private var wallet = WalletService.shared
    @State private var limited: DecoAvatar?
    @State private var tags: [ProfileTag] = []
    @State private var displayName = ""
    @State private var birthYear: Int?
    @State private var gender: Gender = .undisclosed
    @State private var avatarSymbol: String?
    @State private var busy = false
    @State private var nameNotice: String?

    private var lockedBirthYearLabel: String {
        guard let y = birthYear else { return "未登録" }
        let age = Calendar.current.component(.year, from: Date()) - y
        return "\(String(y))年（\(age)歳）"
    }

    var body: some View {
        ZStack {
            UtaBackground()

            ScrollView {
                VStack(spacing: 24) {
                    avatarSection(seed: auth.uid ?? "")

                    section("表示名") {
                        TextField("", text: $displayName,
                                  prompt: Text("マッチした相手に見えます")
                                      .foregroundStyle(Color.utaTextMuted))
                            .font(.utaBody(15))
                            .foregroundStyle(Color.utaTextPrimary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .lineLimit(1)
                            .onChange(of: displayName) {
                                if displayName.contains(where: \.isNewline) {
                                    displayName = displayName
                                        .components(separatedBy: .newlines)
                                        .joined(separator: " ")
                                }
                                if displayName.count > 20 { displayName = String(displayName.prefix(20)) }
                                nameNotice = nil
                            }
                    }

                    section("生まれた年") {
                        HStack {
                            Text(lockedBirthYearLabel)
                                .font(.utaBody(15))
                                .foregroundStyle(Color.utaTextSecondary)
                            Spacer()
                            Image(systemName: "lock.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.utaTextMuted)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }

                    if wallet.state != nil {
                        section("ひとこと（\(ProfileTag.limit)つまで）") { tagGrid }
                    }

                    section("性別") {
                        VStack(spacing: 0) {
                            ForEach(Gender.allCases) { g in
                                Button { gender = g } label: {
                                    HStack {
                                        Text(g.label)
                                            .font(.utaBody(15))
                                            .foregroundStyle(Color.utaTextPrimary)
                                        Spacer()
                                        if gender == g {
                                            Image(systemName: "checkmark")
                                                .foregroundStyle(Color.utaAccentSoft)
                                        }
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 13)
                                }
                                if g != Gender.allCases.last {
                                    Divider().overlay(Color.utaTextMuted.opacity(0.25))
                                        .padding(.leading, 16)
                                }
                            }
                        }
                    }

                    if let nameNotice {
                        Label(nameNotice, systemImage: "exclamationmark.triangle.fill")
                            .font(.utaCaption(12))
                            .foregroundStyle(Color.utaRed)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                    }

                    disclosureNote

                    Button {
                        Task { await save() }
                    } label: {
                        Text(isFirstTime ? "はじめる" : "保存する")
                            .font(.utaTitle(16))
                            .foregroundStyle(Color.utaTextPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(canSave ? Color.utaAccent : Color.utaSurface)
                            .clipShape(Capsule())
                    }
                    .disabled(!canSave || busy)

                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)

            if busy {
                Color.black.opacity(0.35).ignoresSafeArea()
                ProgressView().tint(Color.utaAccentSoft)
            }
        }
        .navigationTitle(isFirstTime ? "プロフィール" : "プロフィールを編集")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .onAppear {
            guard let me = service.me else { return }
            displayName = me.displayName
            birthYear = me.birthYear
            gender = me.gender
            avatarSymbol = me.avatarSymbol
            limited = wallet.deco.avatarKind
            tags = wallet.deco.tagKinds
        }
    }

    private var canSave: Bool {
        !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func avatarSection(seed: String) -> some View {
        VStack(spacing: 14) {
            AvatarView(symbol: limited?.symbol ?? avatarSymbol, name: displayName, seed: seed, size: 96)

            Text("アバターを選ぶ")
                .font(.utaCaption(12))
                .foregroundStyle(Color.utaTextSecondary)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6),
                      spacing: 10) {
                ForEach(UserProfile.avatarSymbols, id: \.self) { symbol in
                    Button {
                        avatarSymbol = (limited == nil && avatarSymbol == symbol) ? nil : symbol
                        limited = nil
                    } label: {
                        Image(systemName: symbol)
                            .font(.system(size: 18))
                            .foregroundStyle(limited == nil && avatarSymbol == symbol
                                             ? Color.utaTextPrimary
                                             : Color.utaTextSecondary)
                            .frame(width: 44, height: 44)
                            .background(limited == nil && avatarSymbol == symbol
                                        ? Color.utaAccent
                                        : Color.utaBgCard)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }

            Text("写真は使いません。不快な画像が誰かに届く経路を作らないためです。")
                .font(.utaCaption(11))
                .foregroundStyle(Color.utaTextMuted)
                .multilineTextAlignment(.center)
        }
    }

    private var tagGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(ProfileTag.allCases) { tag in
                let on = tags.contains(tag)
                Button {
                    if on { tags.removeAll { $0 == tag } }
                    else if tags.count < ProfileTag.limit { tags.append(tag) }
                } label: {
                    HStack(spacing: 5) {
                        PhIcon(tag.icon, 14)
                        Text(tag.label)
                            .font(.utaCaption(12))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(on ? Color.utaTextPrimary : Color.utaTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(on ? Color.utaAccent : Color.utaSurface, in: Capsule())
                }
                .disabled(!on && tags.count >= ProfileTag.limit)
            }
        }
        .padding(12)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.utaCaption(12))
                .foregroundStyle(Color.utaTextSecondary)
                .padding(.leading, 4)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.utaBgCard)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var disclosureNote: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("マッチした相手に見えるのは、表示名・アバター・ひとこと・年齢帯・性別",
                  systemImage: "eye")
            Label("本名や連絡先は入れないでください。知らない相手に見えます",
                  systemImage: "exclamationmark.triangle")
            Label("生まれた年そのものは、誰にも見えません",
                  systemImage: "lock")
        }
        .font(.utaCaption(12))
        .foregroundStyle(Color.utaTextMuted)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.utaBgCard.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func save() async {
        guard let uid = auth.uid else { return }

        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if case let .blocked(reason) = ContentFilter.check(trimmed) {
            nameNotice = "この表示名は使えません（\(reason)）"
            Haptics.warning()
            return
        }
        nameNotice = nil

        busy = true
        defer { busy = false }

        var profile = service.me ?? UserProfile(id: uid)
        profile.displayName = trimmed
        profile.gender = gender
        profile.avatarSymbol = avatarSymbol
        await service.save(profile)
        if wallet.state != nil {
            if limited != wallet.deco.avatarKind { await wallet.equip(avatar: limited) }
            if tags != wallet.deco.tagKinds { await wallet.equip(tags: tags) }
        }

        if !isFirstTime { dismiss() }
    }
}
