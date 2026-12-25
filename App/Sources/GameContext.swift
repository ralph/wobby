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
    /// Best result per level, by its raw value. Only finished levels have one.
    var bestScores: [String: Int] = [:]
    var isSoundOn = true

    private static let key = "progress"

    init() {}

    /// Missing values keep their defaults, so progress saved by an older version is never lost.
    init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        seal = try saved.decodeIfPresent(SealCharacter.self, forKey: .seal) ?? seal
        wardrobe = try saved.decodeIfPresent(Wardrobe.self, forKey: .wardrobe) ?? wardrobe
        isSoundOn = try saved.decodeIfPresent(Bool.self, forKey: .isSoundOn) ?? isSoundOn
        if let scores = try saved.decodeIfPresent([String: Int].self, forKey: .bestScores) {
            bestScores = scores
        } else {
            // The first version knew one level and one score.
            let old = try decoder.container(keyedBy: OldKeys.self)
            if let score = try old.decodeIfPresent(Int.self, forKey: .bestScore), score > 0 {
                bestScores[LevelID.wayToTheParty.rawValue] = score
            }
        }
    }

    private enum OldKeys: String, CodingKey { case bestScore }

    func isOpen(_ level: LevelID) -> Bool {
        level.isOpen(finished: Set(bestScores.keys.compactMap(LevelID.init)))
    }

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
