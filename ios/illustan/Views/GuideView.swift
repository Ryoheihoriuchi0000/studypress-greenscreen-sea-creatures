import SwiftUI

/// "アプリの使い方": everything about the app in words, one part for each page or question.
struct GuideView: View {
    @Environment(\.dismiss) private var dismiss
    private struct Part { let title: String, items: [(String, String)] }
    private static let parts: [Part] = [
        Part(title: "学習の進め方", items: [
            ("学習の開始", "ホームの真ん中の「学習開始」をタップします。今日の新しい単語と、復習の日になった単語が出題されます。"),
            ("答え方", "4つの絵から、単語に合う物を選びます。"),
            ("答え合わせ", "答えを選ぶと、例文の訳と、4つの絵の単語と意味が表示されます。画面をタップすると次の問題に進みます。"),
            ("間違えた単語", "間違えた単語は、正解するまで同じ学習の中で出題されます。"),
        ]),
        Part(title: "問題の画面のボタン", items: [
            ("習得済み", "覚えている単語の場合にタップします。単語が「覚えた」になり、復習の対象から除外されます。"),
            ("ヒント", "間違いの選択肢が2つ減ります。"),
            ("音声", "単語の発音を再生します。"),
        ]),
        Part(title: "復習", items: [
            ("復習の間隔", "正解した単語は、" + Study.gaps.map { "\($0)日" }.joined(separator: "・") + "の間隔で、復習として出題されます。"),
            ("復習で間違えた単語", "間違えた単語は、1日の間隔から復習をやり直します。"),
            ("復習の対象", "ホームに表示されている単語帳の単語が出題されます。別の単語帳の単語は、単語帳を変更すると復習できます。"),
        ]),
        Part(title: "ホーム", items: [
            ("円の中の絵", "今日の単語です。覚えた単語には色が付きます。薄い絵は、次に学習する単語です。"),
            ("円の外側", "単語帳の覚えた単語の割合を、色の付いた長さで表示します。"),
            ("炎の数字", "連続で学習した日数です。タップすると「記録」が表示されます。"),
            ("今日の学習が終わった後", "「学習開始」が「次の\(Study.freeLimit)語」などに変わり、続けて新しい単語を学習できます。無料の場合、新しい単語は1日\(Study.freeLimit)語までです。"),
        ]),
        Part(title: "単語帳", items: [
            ("単語帳の変更", "ホームの上の「変更」をタップして、単語帳を選びます。"),
            ("単語帳を変更した場合", "覚えた単語の記録は残ります。同じ単語が別の単語帳にある場合は、その単語帳でも「覚えた」になります。"),
            ("1日の単語数の変更", "ホームの上の「変更」をタップして「単語学習計画」を開き、1日の単語数を選びます。単語数は5語から選択できます。設定と「記録」の「1日の単語数」からも変更できます。"),
        ]),
        Part(title: "コア", items: [
            ("コアとは", "on や off のような単語の、中心になるイメージです。1枚の絵で表示します。"),
            ("コアの確認", "絵をタップすると、そのイメージに関連する熟語や単語が表示されます。熟語や単語をタップすると、例文が表示されます。"),
            ("クイズ", "例文の空欄に合う絵を選びます。"),
        ]),
        Part(title: "単語一覧", items: [
            ("絞り込み", "「全部」「学習中」「覚えた」「☆」で、単語を絞り込みます。"),
            ("絵・意味の非表示", "上の「絵」「意味」をタップすると非表示になります。単語の行をタップすると、その行だけ表示されます。"),
            ("星", "☆をタップすると、単語に星が付きます。「☆」で絞り込むと、星の付いた単語だけが表示されます。"),
            ("チェック", "チェックをタップすると、単語が「覚えた」になります。もう一度タップすると解除され、復習の対象に戻ります。"),
        ]),
        Part(title: "記録", items: [
            ("カレンダー", "学習した日に色が付きます。"),
            ("グラフ", "最近7日間に覚えた新しい単語と、復習した単語の数を表示します。"),
        ]),
        Part(title: "Plusプラン", items: [
            ("Plusプランの機能", "1日の単語数の上限がなくなり、広告が非表示になります。カラーのピクトグラム、アクセントカラー、外観モードを利用できます。"),
            ("解約した場合", "期限が過ぎると、無料の表示に戻ります。学習の記録は残ります。"),
            ("Plusプランが反映されない場合", "購入した時と同じ Apple Account でサインインして、設定の「購入を復元」をタップします。Apple Account が違う端末では、購入した端末と同じメールアドレスでログインします。"),
        ]),
        Part(title: "機種変更・同期", items: [
            ("記録の引き継ぎ", "設定の「アカウント」でログインします。新しい端末で同じメールアドレスでログインすると、学習の記録・星・単語帳・1日の単語数・Plusプランが同期します。"),
        ]),
    ]

    @State private var open: Set<String> = []
    var body: some View {
        VStack(spacing: 0) {
            PageHead(title: "アプリの使い方") { IconButton(name: "chevron.left", label: "戻る") { dismiss() }.padding(.leading, -14).accessibilityIdentifier("guide-back") } right: { EmptyView() }
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Self.parts, id: \.title) { p in
                        Text(p.title).font(.system(size: 18, weight: .heavy)).accessibilityAddTraits(.isHeader).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 26).padding(.bottom, 9).padding(.leading, 4)
                        VStack(spacing: 0) {
                            ForEach(p.items, id: \.0) { t, x in row(p.title + t, t, x) }
                        }
                        .padding(.horizontal, 16).padding(.bottom, -2).clipped().tile()
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 30)
            }
            .accessibilityIdentifier("guide")
        }
        .background(Color.paper).foregroundStyle(Color.ink).dynamicTypeSize(.large)
    }
    /// A tap anywhere on the row opens it below itself or shuts it, as in TimeSpinner.
    private func row(_ id: String, _ t: String, _ x: String) -> some View {
        let on = open.contains(id)
        return VStack(alignment: .leading, spacing: 0) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { if on { open.remove(id) } else { open.insert(id) } } } label: {
                HStack {
                    Text(t).font(.system(size: 16, weight: .bold))
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down").font(.system(size: 14, weight: .bold)).rotationEffect(.degrees(on ? 180 : 0))
                }
                .frame(minHeight: 52).contentShape(Rectangle())
            }
            .buttonStyle(Touch(feel: .pick)).accessibilityIdentifier("guide-" + t).accessibilityValue(on ? "開いています" : "閉じています")
            if on {
                Text(verbatim: worded(x)).accessibilityLabel(x).font(.system(size: 15)).lineSpacing(4).foregroundStyle(Color.sub).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 16).transition(.opacity)
            }
        }
        .line()
    }
}
