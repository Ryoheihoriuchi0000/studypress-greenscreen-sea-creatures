import SwiftUI

struct ReportSheet: View {
    let onSubmit: (String, Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var reason: String = Reason.all.first!
    @State private var alsoBlock = true

    private enum Reason {
        static let all = [
            "性的な内容",
            "暴言・嫌がらせ",
            "しつこい勧誘・宣伝",
            "自傷や他害をほのめかす",
            "その他"
        ]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.utaBg.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 20) {
                    Text("直近数分のやり取りだけが運営に届きます。それ以外の会話がサーバーに渡ることはありません。")
                        .font(.utaBody(13))
                        .foregroundStyle(Color.utaTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 0) {
                        ForEach(Reason.all, id: \.self) { r in
                            Button {
                                reason = r
                            } label: {
                                HStack {
                                    Text(r)
                                        .font(.utaBody(15))
                                        .foregroundStyle(Color.utaTextPrimary)
                                    Spacer()
                                    if reason == r {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.utaAccentSoft)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                            }
                            if r != Reason.all.last {
                                Divider().overlay(Color.utaTextMuted.opacity(0.25))
                                    .padding(.leading, 16)
                            }
                        }
                    }
                    .background(Color.utaBgCard)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Toggle(isOn: $alsoBlock) {
                        Text("この相手をブロックする")
                            .font(.utaBody(15))
                            .foregroundStyle(Color.utaTextPrimary)
                    }
                    .tint(Color.utaAccent)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.utaBgCard)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Spacer()

                    Button {
                        onSubmit(reason, alsoBlock)
                        dismiss()
                    } label: {
                        Text("通報して通話を終了")
                            .font(.utaTitle(16))
                            .foregroundStyle(Color.utaTextPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Color.utaRed)
                            .clipShape(Capsule())
                    }
                }
                .padding(20)
            }
            .navigationTitle("通報")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                        .foregroundStyle(Color.utaTextSecondary)
                }
            }
        }
        .presentationDetents([.large])
    }
}
