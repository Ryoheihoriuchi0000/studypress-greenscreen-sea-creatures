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

                if let filter = session.filter {
                    HStack(spacing: 7) {
                        PhIcon("ph-sliders-horizontal", 15)
                        Text(filter.label).font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(Color.utaAccentSoft)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.utaAccentSoft.opacity(0.17), in: Capsule())
                    .padding(.top, 14)
                }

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

struct FilterSheet: View {
    let done: (MatchFilter?) -> Void

    @ObservedObject private var wallet = WalletService.shared
    @State private var filter = MatchFilter()
    @State private var height: CGFloat = 560

    private var enough: Bool { wallet.points >= wallet.filterPrice }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("相手を絞る")
                    .font(.utaTitle(20))
                    .foregroundStyle(Color.utaTextPrimary)
                    .frame(maxWidth: .infinity)

                heading("性別")
                FlowLayout(spacing: 8) {
                    chip("だれでも", on: filter.gender == nil) { filter.gender = nil }
                    ForEach(MatchFilter.genders) { g in
                        chip(g.label, on: filter.gender == g) { filter.gender = g }
                    }
                }

                heading("年代")
                FlowLayout(spacing: 8) {
                    chip("だれでも", on: filter.age == nil) { filter.age = nil }
                    ForEach(MatchFilter.Age.allCases) { a in
                        chip(a.label, on: filter.age == a) { filter.age = a }
                    }
                }

                heading("ひとこと")
                FlowLayout(spacing: 8) {
                    ForEach(ProfileTag.allCases) { t in
                        chip(t.label, on: filter.tag == t) { filter.tag = filter.tag == t ? nil : t }
                    }
                }

                Button {
                    Haptics.light()
                    done(enough ? filter : nil)
                } label: {
                    HStack(spacing: 10) {
                        if enough {
                            Image(systemName: "bubble.left.and.bubble.right.fill")
                            Text("この条件で話しかける")
                            FilterPrice()
                                .padding(.horizontal, 10)
                                .padding(.vertical, 3)
                                .background(Color.black.opacity(0.2), in: Capsule())
                        } else {
                            Text("ポイントを買う")
                        }
                    }
                    .font(.utaTitle(17))
                    .foregroundStyle(Color.utaTextPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .padding(.horizontal, 12)
                    .background(filter.isEmpty && enough ? Color.utaSurface : Color.utaAccent, in: Capsule())
                }
                .disabled(filter.isEmpty && enough)
                .padding(.top, 26)

                Text(enough ? "相手が見つからなければ、ポイントは減りません"
                            : "相手を絞るには\(wallet.filterPrice)ポイントが要ります")
                    .font(.utaCaption(12))
                    .foregroundStyle(Color.utaTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
            }
            .padding(.horizontal, 20)
            .padding(.top, 30)
            .padding(.bottom, 16)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.utaBgCard)
        .preferredColorScheme(.dark)
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.utaTitle(13))
            .foregroundStyle(Color.utaTextSecondary)
            .padding(.top, 20)
            .padding(.bottom, 9)
            .padding(.leading, 2)
    }

    private func chip(_ text: String, on: Bool, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Text(text)
                .font(.system(size: 14, weight: on ? .bold : .regular))
                .foregroundStyle(on ? Color.utaTextPrimary : Color.utaTextSecondary)
                .padding(.horizontal, 15)
                .padding(.vertical, 9)
                .background(on ? Color.utaAccent : Color.utaSurface, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct FilterPrice: View {
    @ObservedObject private var wallet = WalletService.shared

    var body: some View {
        if wallet.filterPrice == 0 {
            Text("無料").font(.utaTitle(14)).foregroundStyle(Color.utaGold)
        } else {
            HStack(spacing: 4) {
                PointCoin(size: 15)
                Text("\(wallet.filterPrice)").font(.utaTitle(14)).foregroundStyle(Color.utaTextPrimary)
            }
        }
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let spots = place(subviews, width)
        let bottom = zip(spots, subviews).map { $0.y + $1.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(width: proposal.width ?? 0, height: bottom)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (spot, view) in zip(place(subviews, bounds.width), subviews) {
            view.place(at: CGPoint(x: bounds.minX + spot.x, y: bounds.minY + spot.y), proposal: .unspecified)
        }
    }

    private func place(_ subviews: Subviews, _ width: CGFloat) -> [CGPoint] {
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        return subviews.map { view in
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += row + spacing; row = 0 }
            defer { x += size.width + spacing; row = max(row, size.height) }
            return CGPoint(x: x, y: y)
        }
    }
}
