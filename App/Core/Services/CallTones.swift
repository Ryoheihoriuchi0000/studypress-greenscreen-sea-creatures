import AVFoundation

enum CallTone {
    case ringback
    case ringtone
    case searching

    enum Voice { case bell, soft }

    var notes: [(Double, Double, Double)] {
        switch self {
        case .ringback:
            return [(Note.e5, 0.00, 0.45),
                    (Note.a5, 0.18, 0.75)]
        case .ringtone:
            return [(Note.e5,  0.00, 0.30), (Note.fs5, 0.13, 0.30), (Note.a5, 0.26, 0.55),
                    (Note.e5,  0.62, 0.30), (Note.fs5, 0.75, 0.30), (Note.a5, 0.88, 0.75)]
        case .searching:
            return [(Note.a3,  0.00, 1.7),
                    (Note.cs4, 0.55, 1.6),
                    (Note.e4,  1.10, 1.7)]
        }
    }

    var loop: Double {
        switch self {
        case .ringback:  return 2.4
        case .ringtone:  return 2.2
        case .searching: return 3.6
        }
    }

    var peak: Float {
        switch self {
        case .ringback:  return 0.24
        case .ringtone:  return 0.28
        case .searching: return 0.12
        }
    }

    var voice: Voice {
        self == .searching ? .soft : .bell
    }

    enum Note {
        static let a3  = 220.00
        static let cs4 = 277.18
        static let e4  = 329.63
        static let e5  = 659.25
        static let fs5 = 739.99
        static let a5  = 880.00
    }
}

@MainActor
final class CallTones {
    static let shared = CallTones()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var isWired = false
    private var playing: CallTone?

    private init() {}

    var current: CallTone? { playing }

    func play(_ tone: CallTone) {
        guard playing != tone else { return }
        stop()
        guard let buffer = Self.makeBuffer(for: tone) else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            if !isWired {
                engine.attach(player)
                engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
                isWired = true
            }
            try engine.start()
            player.scheduleBuffer(buffer, at: nil, options: .loops)
            player.play()
            playing = tone
        } catch {
            stop()
        }
    }

    func stop() {
        guard playing != nil else { return }
        playing = nil
        player.stop()
        engine.stop()
    }

    static func cycleDuration(of tone: CallTone) -> Double { tone.loop }

    static func audibleDuration(of tone: CallTone) -> Double {
        let end = tone.notes.map { $0.1 + $0.2 }.max() ?? 0
        return min(end, tone.loop)
    }

    // MARK: - 波形づくり

    private static func harmonics(for voice: CallTone.Voice) -> [Float] {
        switch voice {
        case .bell: return [1.00, 0.45, 0.22, 0.10]
        case .soft: return [1.00, 0.30, 0.08]
        }
    }

    private static func attack(for voice: CallTone.Voice) -> Double {
        switch voice {
        case .bell: return 0.006   // 弾いた瞬間に鳴る
        case .soft: return 0.350   // ふわりと膨らむ
        }
    }

    private static func makeBuffer(for tone: CallTone) -> AVAudioPCMBuffer? {
        let rate: Double = 44_100
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else {
            return nil
        }
        let total = Int(tone.loop * rate)
        guard total > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(total)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(total)

        for i in 0..<total { channel[i] = 0 }

        let partials = harmonics(for: tone.voice)
        let atk = attack(for: tone.voice)

        for (freq, start, duration) in tone.notes {
            let from = Int(start * rate)
            let count = Int(duration * rate)
            let decay = 4.6 / duration

            for n in 0..<count {
                let idx = from + n
                guard idx < total else { break }
                let t = Double(n) / rate

                let envelope = Float(t < atk ? t / atk : 1)

                var sample: Float = 0
                for (h, weight) in partials.enumerated() {
                    let k = Double(h + 1)
                    let level = Float(exp(-t * decay * pow(k, 0.8)))
                    sample += weight * level * sinf(Float(2 * .pi * freq * k * t))
                }
                channel[idx] += envelope * sample
            }
        }

        var maxAbs: Float = 0
        for i in 0..<total { maxAbs = max(maxAbs, abs(channel[i])) }
        guard maxAbs > 0 else { return buffer }
        let gain = tone.peak / maxAbs
        for i in 0..<total { channel[i] *= gain }

        return buffer
    }
}
