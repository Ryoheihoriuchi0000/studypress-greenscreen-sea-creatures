import SwiftUI

struct BlockedUsersView: View {
    @ObservedObject private var store = BlockStore.shared
    @State private var showClearConfirm = false

    var body: some View {
        ZStack {
            UtaBackground()

            if store.ids.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "hand.raised")
                        .font(.system(size: 36, weight: .light))
                        .foregroundStyle(Color.utaTextMuted)
                    Text("ブロックした相手はいません")
                        .font(.utaBody(15))
                        .foregroundStyle(Color.utaTextSecondary)
                }
            } else {
                List {
                    Section {
                        ForEach(sorted, id: \.self) { id in
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(label(for: id))
                                        .font(.utaBody(15))
                                        .foregroundStyle(Color.utaTextPrimary)
                                    Text("この相手とはマッチしません")
                                        .font(.utaCaption(11))
                                        .foregroundStyle(Color.utaTextMuted)
                                }
                                Spacer()
                                Button {
                                    store.unblock(id)
                                } label: {
                                    Text("解除")
                                        .font(.utaCaption(13))
                                        .foregroundStyle(Color.utaAccentSoft)
                                        .padding(.horizontal, 14).padding(.vertical, 7)
                                        .background(Color.utaSurface)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                            .listRowBackground(Color.utaBgCard)
                        }
                    } footer: {
                        Text("相手が誰だったかは分かりません。匿名で通話しているため、ブロックした日時だけが残ります。")
                            .font(.utaCaption(11))
                            .foregroundStyle(Color.utaTextMuted)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("ブロックした相手")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            if !store.ids.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(role: .destructive) { showClearConfirm = true } label: {
                        Text("すべて解除")
                            .font(.utaBody(15))
                            .foregroundStyle(Color.utaRed)
                    }
                }
            }
        }
        .confirmationDialog("ブロックをすべて解除しますか？", isPresented: $showClearConfirm,
                            titleVisibility: .visible) {
            Button("すべて解除", role: .destructive) { store.unblockAll() }
            Button("キャンセル", role: .cancel) {}
        }
    }

    private var sorted: [String] {
        store.ids.sorted { (store.dates[$0] ?? .distantPast) > (store.dates[$1] ?? .distantPast) }
    }

    private func label(for id: String) -> String {
        guard let d = store.dates[id] else { return "名前のない相手" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "ja_JP")
        df.setLocalizedDateFormatFromTemplate("yMd HHmm")
        return "\(df.string(from: d)) にブロック"
    }
}
