import SwiftUI

struct MessageBubble: View {
    let text: String
    let isMine: Bool
    let at: Date
    var isPending: Bool = false
    let maxBubbleWidth: CGFloat
    var color: BubbleColor? = nil

    var body: some View {
        HStack {
            if isMine { Spacer(minLength: 0) }

            VStack(alignment: isMine ? .trailing : .leading, spacing: 4) {
                Group {
                    if isPending {
                        TypingDots()
                    } else {
                        Text(text)
                            .font(.utaBody(15))
                            .foregroundStyle(Color.utaTextPrimary)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(fill)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .frame(maxWidth: maxBubbleWidth, alignment: isMine ? .trailing : .leading)
                .fixedSize(horizontal: false, vertical: true)

                if !isPending {
                    Text(Self.timeFormatter.string(from: at))
                        .font(.utaBody(10))
                        .foregroundStyle(Color.utaTextMuted)
                        .transition(.opacity)
                }
            }

            if !isMine { Spacer(minLength: 0) }
        }
    }

    private var fill: AnyShapeStyle {
        if let color { return AnyShapeStyle(color.gradient) }
        return AnyShapeStyle(isMine ? Color.utaAccent : Color.utaSurface)
    }

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ja_JP")
        df.dateFormat = "HH:mm"
        return df
    }()
}
