import AVFoundation

/// Reads a word or a sentence aloud with the voice built into iOS.
/// Loading a voice can take very long, so everything runs on its own queue and never holds up the screen.
final class Speech: @unchecked Sendable {
    static let shared = Speech()
    private let queue = DispatchQueue(label: "speech", qos: .userInitiated)
    private var synth: AVSpeechSynthesizer?       // only touched on the queue
    private var voice: AVSpeechSynthesisVoice?    // only touched on the queue
    private let dings = DispatchQueue(label: "ding", qos: .userInteractive)  // of its own: an answer is heard at once, also while the voice is loading
    private var right: AVAudioPlayer?, wrong: AVAudioPlayer?  // only touched on it
    private let lock = NSLock()
    private var latest = 0

    /// Loads the voice before the first word needs it.
    private init() {
        dings.async { [self] in
            Self.session()
            right = Self.load("right"); wrong = Self.load("wrong")
        }
        queue.async { [self] in
            Self.session()
            voice = AVSpeechSynthesisVoice(language: "en-US")
            synth = AVSpeechSynthesizer()
        }
    }
    private static func session() { try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .mixWithOthers) }
    private static func load(_ n: String) -> AVAudioPlayer? {
        let p = Bundle.main.url(forResource: n, withExtension: "wav").flatMap { try? AVAudioPlayer(contentsOf: $0) }
        p?.prepareToPlay()
        return p
    }
    /// The sound of an answer. It is played the same way as the voice, so the volume buttons change both; a system sound would follow the volume of the ringer.
    func ding(_ ok: Bool) {
        dings.async { [self] in
            guard let p = ok ? right : wrong else { return }
            p.currentTime = 0; p.play()
        }
    }
    private func next() -> Int { lock.withLock { latest += 1; return latest } }
    private func isLatest(_ n: Int) -> Bool { lock.withLock { latest == n } }

    func say(_ text: String) {
        let n = next()
        queue.async { [self] in
            guard isLatest(n) else { return }  // a newer word was asked for while the voice was loading
            synth?.stopSpeaking(at: .immediate)
            let u = AVSpeechUtterance(string: text.replacingOccurrences(of: "*", with: ""))
            u.voice = voice
            u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
            synth?.speak(u)
        }
    }
    func stop() {
        _ = next()
        queue.async { [self] in _ = synth?.stopSpeaking(at: .immediate) }
    }
}
