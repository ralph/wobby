import Foundation
import WobbyCore

/// What all scenes share: saved progress, input and the way to the next scene.
final class GameContext {
    let input = InputReader()
    var present: (GameScene) -> Void = { _ in }
    /// Called when another device of the player has brought something new.
    var progressArrived: () -> Void = {}

    /// Off while testing with things that were never found.
    var savesProgress = true
    var progress: SavedProgress {
        didSet {
            guard savesProgress, progress != oldValue else { return }
            progress.save()
            cloud.add(progress, redressed: isMerging ? [] : progress.wardrobe.redressed(since: oldValue.wardrobe))
        }
    }

    private let cloud = CloudSave()
    private var isMerging = false

    init() {
        progress = SavedProgress.load()
        mergeCloud()
        cloud.onChange = { [weak self] in self?.mergeCloud() }
    }

    private func mergeCloud() {
        guard savesProgress else { return }
        var merged = progress
        merged.merge(cloud.saved)
        // The cloud may lack something too, for example at the first start with iCloud.
        cloud.add(merged)
        guard merged != progress else { return }
        isMerging = true
        progress = merged
        isMerging = false
        progressArrived()
    }
}

/// Saved between launches.
extension SavedProgress {
    private static let key = "progress"

    static func load() -> SavedProgress {
        guard let data = UserDefaults.standard.data(forKey: key),
              let progress = try? JSONDecoder().decode(SavedProgress.self, from: data)
        else { return SavedProgress() }
        return progress
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}
