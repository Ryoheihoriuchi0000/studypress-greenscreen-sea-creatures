import SwiftUI

struct DailyPointsCard: View {
    let daily: WalletService.Snapshot.Daily
    @ObservedObject private var wallet = WalletService.shared
    @State private var sending = false

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("毎日のポイント")
                    .font(.utaTitle(15))
                    .foregroundStyle(Color.utaTextPrimary)
                Spacer()
                Button {
                    guard !sending else { return }
                    sending = true
                    Task {
                        if await wallet.claimDaily() { Haptics.success() }
                        sending = false
                    }
                } label: {
                    Text("受け取る")
                        .font(.utaTitle(13))
                        .foregroundStyle(Color.utaBgDeep)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 7)
                        .background(Color.utaAccentSoft, in: Capsule())
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                        .padding(.vertical, -6)
                }
                .disabled(sending)
            }

            HStack(spacing: 5) {
                ForEach(Array(daily.rewards.enumerated()), id: \.offset) { i, reward in
                    cell(day: i + 1, reward: reward, done: i < daily.done, today: i == daily.done)
                }
            }
        }
        .padding(14)
        .background(Color.utaBgCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func cell(day: Int, reward: Int, done: Bool, today: Bool) -> some View {
        VStack(spacing: 5) {
            Text("\(day)日目")
                .font(.system(size: 10))
                .foregroundStyle(Color.utaTextSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if done {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 23))
                    .foregroundStyle(Color.utaAccent)
                    .frame(width: 26, height: 26)
            } else {
                PointCoin(size: 26)
            }
            Text("+\(reward)")
                .font(.utaTitle(12))
                .foregroundStyle(Color.utaTextPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.utaSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .opacity(done ? 0.55 : 1)
        .overlay {
            if today {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(Color.utaAccentSoft, lineWidth: 2)
            }
        }
    }
}
