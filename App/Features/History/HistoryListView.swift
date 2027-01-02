import SwiftUI

struct HistoryListView: View {
    @ObservedObject private var store = HistoryStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteAllConfirm = false

    var body: some View {
        ZStack {
            UtaBackground()

            if store.records.isEmpty {
                empty
            } else {
                List {
                    ForEach(store.records) { record in
                        NavigationLink {
                            HistoryDetailView(record: record)
                        } label: {
                            row(record)
                        }
                        .listRowBackground(Color.utaBgCard)
                        .listRowSeparatorTint(Color.utaTextMuted.opacity(0.25))
                    }
                    .onDelete { store.delete(at: $0) }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("これまでの通話")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            if !store.records.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(role: .destructive) {
                        showDeleteAllConfirm = true
                    } label: {
                        Text("すべて消す")
                            .font(.utaBody(15))
                            .foregroundStyle(Color.utaRed)
                    }
                }
            }
        }
        .confirmationDialog(
            "履歴をすべて消しますか？",
            isPresented: $showDeleteAllConfirm,
            titleVisibility: .visible
        ) {
            Button("すべて消す", role: .destructive) { store.deleteAll() }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("元に戻せません。")
        }
    }

    private func row(_ record: CallRecord) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(Self.dateFormatter.string(from: record.startedAt))
                    .font(.utaCaption(12))
                    .foregroundStyle(Color.utaAccentSoft)
                Text(Self.durationLabel(record.duration))
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
                Spacer()
                Text("\(record.lines.count)")
                    .font(.utaCaption(11))
                    .foregroundStyle(Color.utaTextMuted)
            }

            Text(record.preview)
                .font(.utaBody(15))
                .foregroundStyle(Color.utaTextPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(.vertical, 6)
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Color.utaTextMuted)
            Text("まだ通話がありません")
                .font(.utaBody(15))
                .foregroundStyle(Color.utaTextSecondary)
            Text("話した内容はこの端末の中だけに残ります")
                .font(.utaCaption(12))
                .foregroundStyle(Color.utaTextMuted)
        }
    }

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ja_JP")
        df.setLocalizedDateFormatFromTemplate("Md HHmm")
        return df
    }()

    private static func durationLabel(_ t: TimeInterval) -> String {
        let m = Int(t) / 60, s = Int(t) % 60
        return m > 0 ? "\(m)分\(s)秒" : "\(s)秒"
    }
}
