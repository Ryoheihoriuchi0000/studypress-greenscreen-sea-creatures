import SwiftUI

/// Where a ring of today is: not there yet, in the air since then, or lying still.
@MainActor @Observable
final class Toss {
    enum Step { case away, air(Date), rest }
    var step = Step.away
    static let long = 1.4  // seconds until it lies still

    /// Thrown in each time the page is opened. With "視差効果を減らす" it just lies there.
    func play(still: Bool) async {
        if still { step = .rest; return }
        step = .away
        await Film.shared.load()
        guard !Task.isCancelled else { return }
        step = .air(.now)
        try? await Task.sleep(for: .seconds(Self.long))
        step = Task.isCancelled ? .away : .rest
    }
    /// How high it is above the place where it comes to rest: it falls, and springs up three times, lower each time.
    nonisolated static func height(_ t: Double, touch: Double, top: Double) -> Double {
        if t < touch { return top * (1 - (t / touch) * (t / touch)) }
        var t = t - touch
        for (long, up) in [(0.30, 26.0), (0.18, 9.0), (0.10, 3.0)] {
            if t < long { return 4 * up * (t / long) * (1 - t / long) }
            t -= long
        }
        return 0
    }
}

/// The pictures of the falling rings (ios/tools/bake/toss.py), 60 for a second. The place on the screen is reckoned here.
@MainActor
final class Film {
    static let shared = Film()
    private(set) var pictures: [String: [CGImage]] = [:]
    static let count = 84, columns = 12
    func load() async {
        guard pictures.isEmpty else { return }
        pictures = await Task.detached(priority: .userInitiated) {
            var o: [String: [CGImage]] = [:]
            for n in ["day", "barback", "barfront"] {
                // Unpacked once as a whole, so that no picture has to wait for it.
                guard let c = UIImage(named: "toss_" + n)?.preparingForDisplay()?.cgImage else { continue }
                let z = c.width / Self.columns
                o[n] = (0 ..< Self.count).compactMap { c.cropping(to: CGRect(x: $0 % Self.columns * z, y: $0 / Self.columns * z, width: z, height: z)) }
            }
            return o
        }.value
    }
}

/// One ring, or the half of it behind or before a column. "rest" is the picture of it lying still.
struct Ring: View {
    let toss: Toss, film: String, rest: String
    let size: CGFloat, still: CGFloat  // the sides of the pictures
    let place: (Double) -> (x: CGFloat, y: CGFloat, scale: CGFloat)  // for the time since it was thrown
    var body: some View {
        Group {
            switch toss.step {
            case .away: Color.clear
            case .rest: Image(rest).resizable().interpolation(.high).frame(width: still, height: still)
            case .air(let start):
                TimelineView(.animation) { c in
                    let t = max(0, c.date.timeIntervalSince(start)), p = place(t), all = Film.shared.pictures[film] ?? []
                    if let i = all.isEmpty ? nil : all[min(all.count - 1, Int(t * 60))] {
                        Image(decorative: i, scale: 3).resizable().interpolation(.high).frame(width: size, height: size).scaleEffect(p.scale).offset(x: p.x, y: p.y).opacity(min(1, t / 0.06))
                    }
                }
            }
        }
        .frame(width: still, height: still).allowsHitTesting(false).accessibilityHidden(true)
    }
    /// Seen from above: it comes from the upper right and gets smaller on its way down.
    static func date(_ toss: Toss) -> Ring {
        Ring(toss: toss, film: "day", rest: "ring_day", size: 68, still: 52) { t in
            let way = max(0, 1 - t / 0.42), h = Toss.height(t, touch: 0.42, top: 150)
            return (90 * way, -190 * way, 1 + h / 90)
        }
    }
    /// Seen from the side: over the top of the column, then down along it.
    static func foot(_ toss: Toss, _ half: String, tall: CGFloat) -> Ring {
        Ring(toss: toss, film: "bar" + half, rest: "ring_bar_" + half, size: 44, still: 40) { t in
            (70 * max(0, 1 - t / 0.375), -0.9135 * Toss.height(t, touch: 0.5, top: tall + 140) * (t < 0.5 ? 1 : 0.6), 1)
        }
    }
}

/// Where today's date is in the month.
struct TodayPlace: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}
