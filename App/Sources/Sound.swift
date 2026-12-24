import AVFoundation

/// Plays the bundled music and effects. The mute switch and other apps' audio are respected.
final class Sound {
    enum Effect: String, CaseIterable {
        case fish, shell, treasure, heal, life, power, hurt, pop, sleep, dash, splash
        case camera, checkpoint, talk, whale, tap, win
    }

    static let shared = Sound()

    var isOn = true {
        didSet { isOn ? _ = music?.play() : music?.pause() }
    }

    private let music: AVAudioPlayer?
    /// Several players per effect, so quick repeats overlap instead of cutting each other off.
    private var effects: [Effect: [AVAudioPlayer]] = [:]
    private var next: [Effect: Int] = [:]

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        music = Self.player("music", "m4a")
        music?.numberOfLoops = -1
        music?.volume = 0.45
        for effect in Effect.allCases {
            effects[effect] = (0..<3).compactMap { _ in Self.player(effect.rawValue, "caf") }
        }
    }

    func play(_ effect: Effect) {
        guard isOn, let players = effects[effect], !players.isEmpty else { return }
        let index = next[effect, default: 0]
        next[effect] = (index + 1) % players.count
        players[index].currentTime = 0
        players[index].play()
    }

    private static func player(_ name: String, _ type: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: type),
              let player = try? AVAudioPlayer(contentsOf: url)
        else { return nil }
        player.prepareToPlay()
        return player
    }
}
