import AVFoundation

/// Plays the bundled music and effects. The mute switch and other apps' audio are respected.
final class Sound {
    nonisolated enum Effect: String, CaseIterable {
        case fish, shell, treasure, heal, life, power, hurt, pop, sleep, dash, splash
        case camera, checkpoint, talk, whale, bark, rumble, horn, coral, alert, anchor, tap, win
    }

    static let shared = Sound()
    private let players = Players()

    var isOn = true {
        didSet { updateMusic() }
    }

    /// Starts or stops the music. Also needed after calls and other interruptions, which silence it.
    func updateMusic() {
        Task { [players, isOn] in await players.playMusic(isOn) }
    }

    func play(_ effect: Effect) {
        guard isOn else { return }
        Task { [players] in await players.play(effect) }
    }
}

/// Loading and starting sounds takes many milliseconds. An actor keeps that away from the picture.
private actor Players {
    private var music: AVAudioPlayer?
    /// Several players per effect, so quick repeats overlap instead of cutting each other off.
    private var effects: [Sound.Effect: [AVAudioPlayer]] = [:]
    private var next: [Sound.Effect: Int] = [:]

    func playMusic(_ isOn: Bool) {
        loadIfNeeded()
        if isOn { music?.play() } else { music?.pause() }
    }

    func play(_ effect: Sound.Effect) {
        loadIfNeeded()
        guard let players = effects[effect], !players.isEmpty else { return }
        let index = next[effect, default: 0]
        next[effect] = (index + 1) % players.count
        players[index].currentTime = 0
        players[index].play()
    }

    private func loadIfNeeded() {
        guard effects.isEmpty else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        music = player("music", "m4a")
        music?.numberOfLoops = -1
        music?.volume = 0.45
        for effect in Sound.Effect.allCases {
            effects[effect] = (0..<3).compactMap { _ in player(effect.rawValue, "caf") }
        }
    }

    private func player(_ name: String, _ type: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: type),
              let player = try? AVAudioPlayer(contentsOf: url)
        else { return nil }
        player.prepareToPlay()
        return player
    }
}
