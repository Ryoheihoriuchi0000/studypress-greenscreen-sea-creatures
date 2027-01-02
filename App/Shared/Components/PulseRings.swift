import SwiftUI

struct PulseRings: View {
    @State private var animating = false

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(Color.utaAccent.opacity(0.45), lineWidth: 1.5)
                    .frame(width: 96, height: 96)
                    .scaleEffect(animating ? 2.6 : 0.85)
                    .opacity(animating ? 0 : 0.9)
                    .animation(
                        .easeOut(duration: 2.6)
                            .repeatForever(autoreverses: false)
                            .delay(Double(i) * 0.87),
                        value: animating
                    )
            }

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.utaAccent, Color.utaAccentDim],
                        center: .center,
                        startRadius: 2,
                        endRadius: 60
                    )
                )
                .frame(width: 84, height: 84)
                .overlay(
                    Image(systemName: "waveform")
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(Color.utaTextPrimary)
                )
                .shadow(color: Color.utaAccent.opacity(0.5), radius: 24)
        }
        .frame(width: 250, height: 250)
        .onAppear { animating = true }
    }
}
