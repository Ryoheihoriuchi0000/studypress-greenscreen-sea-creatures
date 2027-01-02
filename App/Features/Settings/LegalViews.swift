import SwiftUI

enum Legal {
    static let contactEmail = "support@example.com"
    static let enactedOn = "2026年8月21日"

    static let privacyPolicyURL = URL(string: "https://ryoheihoriuchi0000.github.io/utakata-privacy.md")!

    static let sisterAppURL = URL(string: "https://apps.apple.com/jp/app/id6803538617")!

    static let himomenURL = URL(string: "https://himomen.com")!
}

struct TermsView: View {
    var body: some View {
        LegalScroll(title: "利用規約") {
            LegalSection("第1条（適用）",
                         "この利用規約は、うたかた（以下「本アプリ」）の利用に関する条件を定めるものです。")
            LegalSection("第2条（利用資格）",
                         "本アプリは18歳以上の方のみ利用できます。登録時に申告いただいた生年が18歳未満の場合、利用を開始できません。虚偽の申告が判明した場合、運営は利用を停止することがあります。")
            LegalSection("第3条（アカウント）",
                         "本アプリのアカウントは端末ごとに作成され、メールアドレスの登録を行いません。そのため機種変更や再インストールの際に引き継ぐことはできず、運営が復旧することもできません（第11条のポイントを除きます）。")
            LegalSection("第4条（禁止事項）",
                         "次の行為を禁止します。\n・性的な表現を送ること、性的なやり取りを求めること\n・相手を脅迫し、または傷つける言動\n・差別的な言動、いやがらせ、つきまとい\n・宣伝、勧誘、金銭の要求\n・他人になりすますこと\n・法令に違反する行為\n運営は、これらに該当する利用者に対して、事前の通知なく利用の停止その他の措置をとることがあります。")
            LegalSection("第5条（通報とブロック）",
                         "利用者は、通話中の相手を通報またはブロックできます。通報が行われた場合に限り、直近数分のやり取りが運営に送信されます。通報が一定数に達した利用者は、自動的に本アプリを利用できなくなります。")
            LegalSection("第6条（会話の取り扱い）",
                         "打った内容のみが相手へ送信され、運営のサーバーに保存されることはありません。会話の記録は利用者の端末内にのみ残り、いつでも削除できます。")
            LegalSection("第7条（リアル通話）",
                         "双方が同意した場合に限り、音声で通話できます。運営が音声の内容を記録することはありません。音声は原則として端末どうしで直接やり取りされますが、通信環境によって直接つながらない場合は中継用のサーバーを経由します。この場合も音声は端末間で暗号化されています。")
            LegalSection("第8条（サービスの変更・停止）",
                         "運営は、事前の通知なくサービスの内容を変更、または停止することがあります。")
            LegalSection("第9条（免責事項）",
                         "運営は、本アプリの利用により生じた損害について一切の責任を負いません。利用者間のトラブルは当事者間で解決するものとします。")
            LegalSection("第10条（個人情報）",
                         "個人情報の取り扱いについては、別途定めるプライバシーポリシーに従います。")
            LegalSection("第11条（ポイントとうたかたPlus）",
                         "ポイントは、相手を絞って話しかける時と、相手にチップを贈る時に使います。相手を絞って話しかける時のポイントは、話し始めた時に減ります。現金に換えること、他の利用者に渡すことはできません。もらったチップは「今週の人気順位」の数になり、ポイントは増えません。購入したポイントの払い戻しは、法令に定めがある場合と、App Storeの手続きによる場合を除いて行いません。\nうたかたPlusは1か月ごとに自動で更新され、App Storeからいつでも解約できます。解約した後も、ポイントは残ります。\nポイントは、同じApple IDで利用する限り、機種を変えても引き継がれます。アカウントを削除すると消えます。")
            LegalSection("特定商取引法に基づく表示",
                         "・販売する者の氏名・住所・電話番号：下の連絡先へ請求があれば、すぐにメールで知らせます。\n・値段：ポイントとうたかたPlusの画面に表示している金額です（税込み）。\n・値段のほかにかかる費用：インターネットの通信料。\n・支払いの方法と時期：Apple IDに登録した方法で、購入の時に支払います。うたかたPlusは1か月ごとに、解約するまで続きます。\n・使えるようになる時期：購入のすぐ後。\n・返品と返金：商品の性質のため、購入した後の返品と返金はできません。App Storeの手続きによる返金は、Appleが判断します。\n・うたかたPlusの解約：更新日の24時間前までに、App Storeの「サブスクリプション」から。\n・動作環境：iOS 18以降のiPhone。")
        }
    }
}

struct GuidelinesView: View {
    var body: some View {
        LegalScroll(title: "守ってほしいこと") {
            LegalSection("声を出さずに話せる場所です",
                         "ここに来る人の多くは、声を出して電話をかけることに抵抗があります。急かさず、返事を待ってください。")
            LegalSection("してはいけないこと",
                         "・性的な話題を持ちかける\n・相手を脅す、傷つける、見下す\n・しつこく個人情報を聞き出す\n・宣伝、勧誘、金銭の要求\n・他人になりすます")
            LegalSection("嫌だと思ったら、すぐ切ってください",
                         "会話を続ける義務はありません。画面右上から通報とブロックができます。ブロックした相手とは二度とマッチしません。")
            LegalSection("通報について",
                         "通報したときに限り、直近数分のやり取りが運営に届きます。それ以外の会話は誰も見られません。通報が重なった利用者は自動的に利用できなくなります。")
        }
    }
}

// MARK: - 体裁

private struct LegalScroll<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            UtaBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    content

                    Text("制定日: \(Legal.enactedOn)")
                        .font(.utaCaption(11))
                        .foregroundStyle(Color.utaTextMuted)
                        .padding(.top, 8)
                    Text("お問い合わせ: \(Legal.contactEmail)")
                        .font(.utaCaption(11))
                        .foregroundStyle(Color.utaTextMuted)
                        .textSelection(.enabled)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.utaBgDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

private struct LegalSection: View {
    let title: String
    let body_: String

    init(_ title: String, _ body: String) {
        self.title = title
        self.body_ = body
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.utaTitle(15))
                .foregroundStyle(Color.utaTextPrimary)
            Text(body_)
                .font(.utaBody(13))
                .foregroundStyle(Color.utaTextSecondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
