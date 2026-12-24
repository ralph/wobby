import Foundation
import WobbyCore

/// What all scenes share: saved progress, input and the way to the next scene.
final class GameContext {
    let input = InputReader()
    var present: (GameScene) -> Void = { _ in }

    /// Off while testing with things that were never found.
    var savesProgress = true
    var progress: Progress {
        didSet { if savesProgress { progress.save() } }
    }

    init() {
        progress = Progress.load()
    }
}

/// Saved between launches.
struct Progress: Codable, Equatable {
    var seal = SealCharacter.wobby
    var wardrobe = Wardrobe()
    var bestScore = 0
    var isSoundOn = true

    private static let key = "progress"

    static func load() -> Progress {
        guard let data = UserDefaults.standard.data(forKey: key),
              let progress = try? JSONDecoder().decode(Progress.self, from: data)
        else { return Progress() }
        return progress
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}
