import Foundation

enum ContentFilter {

    enum Verdict: Equatable {
        case ok
        case blocked(reason: String)
    }

    static func check(_ text: String) -> Verdict {
        let normalized = normalize(text)

        for word in sexual where contains(normalized, word) {
            return .blocked(reason: "性的な表現が含まれているため送れませんでした")
        }
        for word in violence where contains(normalized, word) {
            return .blocked(reason: "相手を傷つける表現が含まれているため送れませんでした")
        }
        for word in slurs where contains(normalized, word) {
            return .blocked(reason: "差別的な表現が含まれているため送れませんでした")
        }
        if urlPattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil {
            return .blocked(reason: "リンクは送れません")
        }
        return .ok
    }

    // MARK: - 正規化

    private static func normalize(_ s: String) -> String {
        let folded = s.folding(options: [.widthInsensitive, .caseInsensitive, .diacriticInsensitive],
                               locale: Locale(identifier: "ja_JP"))
        return String(folded.unicodeScalars.map { scalar -> Character in
            if (0x30A1...0x30F6).contains(scalar.value),
               let hira = Unicode.Scalar(scalar.value - 0x60) {
                return Character(hira)
            }
            return Character(scalar)
        })
    }

    private static func contains(_ haystack: String, _ needle: String) -> Bool {
        haystack.contains(needle)
    }

    // MARK: - 語彙

    private static let sexual = [
        "せっくす", "sex", "ふぇら", "せいこうい", "なかだし",
        "おっぱい", "ちんこ", "まんこ", "やりたい", "えっちしよ",
        "ぱんつみせ", "はだかみせ", "うりせん", "えんこう", "ぱぱかつ",
    ]

    private static let violence = [
        "ころす", "しね", "しねよ", "ぶっころ", "じさつしろ",
        "おかしてやる", "ばらばらにする", "なぐるぞ",
    ]

    private static let slurs = [
        "きちがい", "かたわ", "めくら", "つんぼ", "きめえ",
    ]

    private static let urlPattern = try! NSRegularExpression(
        pattern: "(https?://|www\\.)[\\w./?=&%-]+", options: [.caseInsensitive]
    )
}
