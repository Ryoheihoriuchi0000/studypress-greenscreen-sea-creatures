import Foundation

struct CallMessage: Identifiable, Equatable {
    enum Sender {
        case me
        case partner
    }

    let id: String
    let sender: Sender
    var text: String
    var at: Date

    var isPending: Bool { text.isEmpty && tip == nil }

    var tip: Tip?

    init(id: String = UUID().uuidString, sender: Sender, text: String, at: Date = Date(), tip: Tip? = nil) {
        self.id = id
        self.sender = sender
        self.text = text
        self.at = at
        self.tip = tip
    }

    static func pending(id: String) -> CallMessage {
        CallMessage(id: id, sender: .partner, text: "")
    }
}
