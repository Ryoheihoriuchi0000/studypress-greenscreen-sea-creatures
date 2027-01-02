import SwiftUI

struct MatchingView: View {
    @ObservedObject var session: CallSession

    private var title: String {
        guard session.isRingingFriend else { return "相手を探しています…" }
        if let name = session.ringingName?.trimmingCharacters(in: .whitespacesAndNewlines),
           !name.isEmpty {
            return "\(name) さんを呼んでいます…"
        }
        return "フレンドを呼んでいます…"
    }

    var body: some View {
        ZStack {
            UtaBackground()

            VStack(spacing: 0) {
                Spacer()

                PulseRings()
                    .overlay {
                        if session.isRingingFriend {
                            Image(systemName: "phone.fill")
                                .font(.system(size: 30, weight: .medium))
                                .foregroundStyle(Color.utaTextPrimary)
                        }
                    }

                Text(title)
                    .font(.utaTitle(18))
                    .foregroundStyle(Color.utaTextPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 28)
                    .padding(.horizontal, 40)

                Text(session.isRingingFriend
                     ? "相手が出るまで呼び続けます"
                     : "繋がったら、そのまま打ってください")
                    .font(.utaCaption(12))
                    .foregroundStyle(Color.utaTextMuted)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
                    .padding(.horizontal, 40)

                Spacer()

                Button {
                    session.cancelMatching()
                } label: {
                    Text("やめる")
                        .font(.utaBody(16))
                        .foregroundStyle(Color.utaTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.utaSurface)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(Color.utaTextMuted.opacity(0.45), lineWidth: 1)
                        )
                }
                .padding(.horizontal, 48)
                .padding(.bottom, 40)
            }
        }
    }
}
