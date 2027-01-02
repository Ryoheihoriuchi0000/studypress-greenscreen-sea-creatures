import SwiftUI

struct IncomingCallView: View {
    @ObservedObject var session: CallSession

    var body: some View {
        ZStack {
            UtaBackground()

            VStack(spacing: 0) {
                Spacer()

                Text("フレンドから")
                    .font(.utaCaption(12))
                    .foregroundStyle(Color.utaTextMuted)

                avatar
                    .padding(.top, 18)

                Text(session.glimpse?.label ?? "フレンド")
                    .font(.utaTitle(26))
                    .foregroundStyle(Color.utaTextPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                    .padding(.top, 22)
                    .padding(.horizontal, 28)

                Text("呼んでいます…")
                    .font(.utaBody(14))
                    .foregroundStyle(Color.utaTextSecondary)
                    .padding(.top, 6)

                Text("出るまで、相手には何も伝わりません")
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
                    .padding(.top, 14)

                Spacer()

                choice
            }
            .padding(.bottom, 40)
        }
    }

    private var avatar: some View {
        ZStack {
            Circle()
                .fill(Color.utaAccent.opacity(0.18))
                .frame(width: 148, height: 148)
            AvatarView(symbol: session.glimpse?.avatarSymbol,
                       name: session.glimpse?.displayName ?? "",
                       seed: session.glimpse?.uid ?? "",
                       size: 120)
        }
    }

    private var choice: some View {
        HStack(spacing: 16) {
            Button { session.declineIncoming() } label: {
                label("断る", icon: "phone.down.fill",
                      fg: Color.utaRed, bg: Color.utaSurface, outlined: true)
            }
            Button { session.answerIncoming() } label: {
                label("出る", icon: "phone.fill",
                      fg: Color.utaTextPrimary, bg: Color.utaAccent, outlined: false)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 28)
    }

    private func label(_ text: String, icon: String,
                       fg: Color, bg: Color, outlined: Bool) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
            Text(text)
                .font(.utaBody(15))
        }
        .foregroundStyle(fg)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            if outlined {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.utaTextMuted.opacity(0.45), lineWidth: 1)
            }
        }
    }
}
