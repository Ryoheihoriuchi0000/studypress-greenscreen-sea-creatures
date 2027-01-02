import SwiftUI

struct TypingDots: View {
    @State private var phase = 0

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color.utaTextSecondary)
                    .frame(width: 7, height: 7)
                    .opacity(phase == i ? 1.0 : 0.35)
                    .scaleEffect(phase == i ? 1.15 : 1.0)
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(320))
                withAnimation(.easeInOut(duration: 0.28)) {
                    phase = (phase + 1) % 3
                }
            }
        }
        .accessibilityLabel("相手が打っています")
    }
}
