import SwiftUI

struct TutorialView: View {
    var isFirstTime: Bool = false
    var onFinish: () -> Void = {}

    static let currentVersion = 1

    @State private var page = UserDefaults.standard.integer(forKey: "page")

    private var pages: [Page] { Page.all }

    var body: some View {
        ZStack {
            UtaBackground()

            VStack(spacing: 0) {
                if isFirstTime {
                    HStack {
                        Spacer()
                        Button("スキップ") { onFinish() }
                            .font(.utaBody(14))
                            .foregroundStyle(Color.utaTextMuted)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                }

                TabView(selection: $page) {
                    ForEach(pages) { p in
                        pageBody(p).tag(p.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                dots.padding(.bottom, 24)

                if isFirstTime {
                    Button {
                        if page < pages.count - 1 {
                            withAnimation { page += 1 }
                        } else {
                            onFinish()
                        }
                    } label: {
                        Text(page < pages.count - 1 ? "次へ" : "はじめる")
                            .font(.utaTitle(17))
                            .foregroundStyle(Color.utaTextPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.utaAccent)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 36)
                }
            }
        }
        .navigationTitle(isFirstTime ? "" : "使い方")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    private var dots: some View {
        HStack(spacing: 7) {
            ForEach(pages) { p in
                Circle()
                    .fill(p.id == page ? Color.utaAccentSoft : Color.utaTextMuted.opacity(0.35))
                    .frame(width: 7, height: 7)
            }
        }
    }

    private func pageBody(_ p: Page) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)

            illustration(for: p.id)
                .frame(height: 190)

            Text(p.title)
                .font(.utaTitle(23))
                .foregroundStyle(Color.utaTextPrimary)
                .multilineTextAlignment(.center)
                .padding(.top, 30)
                .padding(.horizontal, 28)

            Text(p.body)
                .font(.utaBody(15))
                .foregroundStyle(Color.utaTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.top, 14)
                .padding(.horizontal, 30)

            if let note = p.note {
                Text(note)
                    .font(.utaCaption(12))
                    .foregroundStyle(Color.utaTextMuted)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .padding(.top, 16)
                    .padding(.horizontal, 34)
            }

            Spacer(minLength: 12)
        }
    }

    // MARK: - 図

    @ViewBuilder
    private func illustration(for id: Int) -> some View {
        switch id {
        case 0: typeToBubble
        case 1: matchCard
        case 2: friendRow
        case 3: voiceBar
        default: safetyMenu
        }
    }

    private var typeToBubble: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                Text("メッセージを入力")
                    .font(.utaBody(13))
                    .foregroundStyle(Color.utaTextMuted)
                    .frame(width: 168, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(Color.utaBgCard)
                    .clipShape(Capsule())

                Image(systemName: "arrow.up")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.utaTextPrimary)
                    .frame(width: 36, height: 36)
                    .background(Color.utaAccent)
                    .clipShape(Circle())
            }

            Image(systemName: "arrow.down")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.utaTextMuted)

            bubble("ねむれないね", mine: true)
        }
    }

    private var matchCard: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Color.utaAccent.opacity(0.18)).frame(width: 86, height: 86)
                Circle().fill(Color.utaBgCard).frame(width: 68, height: 68)
                Image(systemName: "person.fill")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(Color.utaAccentSoft)
            }
            Text("20代・女性")
                .font(.utaTitle(16))
                .foregroundStyle(Color.utaTextPrimary)
            HStack(spacing: 10) {
                pill("話す", filled: true)
                pill("見送る", filled: false)
            }
        }
    }

    private var friendRow: some View {
        VStack(spacing: 12) {
            HStack(spacing: 11) {
                ZStack {
                    Circle().fill(Color.utaAccent.opacity(0.5)).frame(width: 36, height: 36)
                    Image(systemName: "star.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.utaTextPrimary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("ゆう")
                        .font(.utaBody(14))
                        .foregroundStyle(Color.utaTextPrimary)
                    Text("フレンド申請が届いています")
                        .font(.utaCaption(10))
                        .foregroundStyle(Color.utaTextMuted)
                }
                Spacer()
                pill("承認", filled: true, small: true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.utaBgCard)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 34)

            HStack(spacing: 6) {
                Image(systemName: "person.2")
                    .font(.system(size: 13))
                Text("ホーム右上のここから")
                    .font(.utaCaption(11))
            }
            .foregroundStyle(Color.utaTextMuted)
        }
    }

    private var voiceBar: some View {
        VStack(spacing: 14) {
            HStack(spacing: 11) {
                Image(systemName: "phone.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.utaAccentSoft)
                VStack(alignment: .leading, spacing: 2) {
                    Text("声で話しませんか")
                        .font(.utaBody(14))
                        .foregroundStyle(Color.utaTextPrimary)
                    Text("相手からの申請です")
                        .font(.utaCaption(10))
                        .foregroundStyle(Color.utaTextMuted)
                }
                Spacer()
                pill("承認", filled: true, small: true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.utaBgCard)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 30)

            HStack(spacing: 10) {
                Image(systemName: "waveform")
                    .font(.system(size: 12))
                Text("承認するまで、声はどちらにも届きません")
                    .font(.utaCaption(11))
            }
            .foregroundStyle(Color.utaTextMuted)
        }
    }

    private var safetyMenu: some View {
        VStack(spacing: 0) {
            menuRow("声で話す", "phone")
            divider
            menuRow("フレンド申請", "person.badge.plus")
            divider
            menuRow("通報する", "exclamationmark.bubble", danger: true)
            divider
            menuRow("ブロック", "hand.raised", danger: true)
        }
        .frame(width: 210)
        .background(Color.utaBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(Color.utaTextMuted.opacity(0.2), lineWidth: 1))
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.utaTextMuted.opacity(0.2))
            .frame(height: 1)
    }

    private func menuRow(_ title: String, _ icon: String, danger: Bool = false) -> some View {
        HStack {
            Text(title)
                .font(.utaBody(13))
                .foregroundStyle(danger ? Color.utaRed : Color.utaTextPrimary)
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(danger ? Color.utaRed : Color.utaTextSecondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private func bubble(_ text: String, mine: Bool) -> some View {
        Text(text)
            .font(.utaBody(14))
            .foregroundStyle(Color.utaTextPrimary)
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
            .background(mine ? Color.utaAccent : Color.utaBgCard)
            .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
    }

    private func pill(_ text: String, filled: Bool, small: Bool = false) -> some View {
        Text(text)
            .font(.utaBody(small ? 12 : 14))
            .foregroundStyle(filled ? Color.utaTextPrimary : Color.utaTextSecondary)
            .padding(.horizontal, small ? 13 : 22)
            .padding(.vertical, small ? 7 : 10)
            .background(filled ? Color.utaAccent : Color.utaSurface)
            .clipShape(Capsule())
            .overlay {
                if !filled {
                    Capsule().stroke(Color.utaTextMuted.opacity(0.4), lineWidth: 1)
                }
            }
    }
}

// MARK: - 中身

private struct Page: Identifiable {
    let id: Int
    let title: String
    let body: String
    let note: String?

    static let all: [Page] = [
        Page(id: 0,
             title: "会話があるのは、\nマッチ中だけ",
             body: "知らない誰かと1対1。\n切れば、その場の会話は終わります。",
             note: nil),

        Page(id: 1,
             title: "相手を見てから、\n決められる",
             body: "双方が「話す」を押すまで、\n会話は始まりません。\n見送っても、相手には伝わりません。",
             note: nil),

        Page(id: 2,
             title: "フレンドになれば、\nまた呼べる",
             body: "フレンド申請が承認されると、\n次から名指しで呼べます。",
             note: nil),

        Page(id: 3,
             title: "声で話すこともできる",
             body: "相手が承認したときだけ、声で繋がります。",
             note: nil),

        Page(id: 4,
             title: "合わない相手には、\n我慢しなくていい",
             body: "いつでも通報とブロックができます。\nブロックした相手とは、\n二度とマッチしません。",
             note: nil),
    ]
}
