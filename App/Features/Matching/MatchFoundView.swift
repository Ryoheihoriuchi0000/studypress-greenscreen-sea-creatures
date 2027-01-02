import Combine
import SwiftUI

struct MatchFoundView: View {
    @ObservedObject var session: CallSession

    @State private var remaining = AppConfig.consentTimeout

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                Spacer()

                avatar

                Text(session.glimpse?.label ?? "名前のない相手")
                    .font(.utaTitle(26))
                    .foregroundStyle(Color.utaTextPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                    .padding(.top, 22)
                    .padding(.horizontal, 28)

                if let attributes = session.glimpse?.attributes {
                    Text(attributes)
                        .font(.utaBody(14))
                        .foregroundStyle(tinted == nil ? Color.utaTextSecondary : Color(hex: "E3CBD6"))
                        .padding(.top, 6)
                }

                if !tags.isEmpty {
                    HStack(spacing: 8) { ForEach(tags) { chip($0) } }
                        .padding(.top, 14)
                }

                note
                    .padding(.top, 26)
                    .padding(.horizontal, 32)

                Spacer()

                if session.waitingForPeerConsent {
                    waiting
                } else {
                    choice
                }
            }
            .padding(.bottom, 40)
        }
        .onReceive(tick) { _ in
            if remaining > 0 { remaining -= 1 }
        }
    }

    // MARK: - 相手の色

    private var tinted: DecoAvatar? { session.glimpse?.deco.avatarKind }
    private var tags: [ProfileTag] { session.glimpse?.deco.tagKinds ?? [] }

    @ViewBuilder private var background: some View {
        if let tinted {
            LinearGradient(stops: [.init(color: tinted.sky[0], location: 0),
                                   .init(color: tinted.sky[1], location: 0.45),
                                   .init(color: Color(hex: "1B4D4D"), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .overlay(alignment: .top) {
                    RadialGradient(stops: [.init(color: tinted.colors[0].opacity(0.4), location: 0),
                                           .init(color: tinted.colors[1].opacity(0.2), location: 0.45),
                                           .init(color: tinted.colors[1].opacity(0), location: 0.68)],
                                   center: .center, startRadius: 0, endRadius: 360)
                        .frame(width: 510, height: 510)
                        .offset(y: 60)
                }
                .ignoresSafeArea()
        } else {
            UtaBackground()
        }
    }

    private func chip(_ tag: ProfileTag) -> some View {
        let color = tinted == nil ? Color.utaAccentSoft : Color.utaGold
        return HStack(spacing: 6) {
            PhIcon(tag.icon, 15)
            Text(tag.label).font(.system(size: 14, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 13)
        .padding(.vertical, 6)
        .background(color.opacity(0.17), in: Capsule())
    }

    private var avatar: some View {
        ZStack {
            Circle()
                .fill(tinted.map { $0.colors[0].opacity(0.22) } ?? Color.utaAccent.opacity(0.18))
                .frame(width: 148, height: 148)
            AvatarView(symbol: session.glimpse?.avatarSymbol,
                       name: session.glimpse?.displayName ?? "",
                       seed: session.glimpse?.uid ?? "",
                       size: 120)
        }
    }

    private var note: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("相手に見えるのも、あなたの\n名前・アバター・ひとことだけです", systemImage: "eye")
            Label("双方が「話す」を押すまで、声も文字も届きません",
                  systemImage: "lock")
        }
        .font(.utaCaption(12))
        .foregroundStyle(tinted == nil ? Color.utaTextMuted : Color(hex: "C9B3C0"))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(tinted == nil ? Color.utaBgCard.opacity(0.6) : Color.black.opacity(0.27))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var waiting: some View {
        VStack(spacing: 18) {
            HStack(spacing: 10) {
                ProgressView().tint(Color.utaAccentSoft)
                Text("相手の返事を待っています…")
                    .font(.utaBody(15))
                    .foregroundStyle(Color.utaTextPrimary)
            }

            Text("返事が無ければ、自動で次の相手を探します")
                .font(.utaCaption(11))
                .foregroundStyle(Color.utaTextMuted)

            Button {
                session.cancelMatching()
            } label: {
                Text("やめる")
                    .font(.utaBody(15))
                    .foregroundStyle(Color.utaTextSecondary)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 34)
                    .background(Color.utaSurface)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.utaTextMuted.opacity(0.45), lineWidth: 1))
            }
            .padding(.top, 4)
        }
    }

    private var choice: some View {
        VStack(spacing: 14) {
            Button {
                session.acceptMatch()
            } label: {
                Label("話す", systemImage: "phone.fill")
                    .font(.utaTitle(17))
                    .foregroundStyle(Color.utaTextPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(Color.utaAccent)
                    .clipShape(Capsule())
            }

            Button {
                session.declineMatch()
            } label: {
                Text("見送る")
                    .font(.utaBody(16))
                    .foregroundStyle(Color.utaTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.utaSurface)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.utaTextMuted.opacity(0.45), lineWidth: 1))
            }

            Text(remaining > 0 ? "あと \(remaining) 秒" : "まもなく次の相手を探します")
                .font(.utaCaption(11))
                .foregroundStyle(Color.utaTextMuted)
                .padding(.top, 2)
        }
        .padding(.horizontal, 40)
    }
}
