import Foundation
import WobbyCore

/// What all scenes share: saved progress, input and the way to the next scene.
final class GameContext {
    let input = InputReader()
    var present: (GameScene) -> Void = { _ in }

    /// Off while testing with things that were never found.
    var savesProgress = true
    var progress: SavedProgress {
        didSet { if savesProgress, progress != oldValue { progress.save() } }
    }

    init() {
        progress = SavedProgress.load()
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.mergeCloud() }
        }
        NSUbiquitousKeyValueStore.default.synchronize()
        mergeCloud()
        // A new device has nothing to add yet and must not replace what iCloud is about to deliver.
        if progress != SavedProgress() { progress.save() }
    }

    /// Adds what the player's other devices have saved in iCloud.
    private func mergeCloud() {
        if let cloud = SavedProgress.loadFromCloud() { progress.merge(cloud) }
    }
}

/// Saved between launches, and in the player's iCloud for their other devices. Without iCloud that part does nothing.
extension SavedProgress {
    private static let key = "progress"

    static func load() -> SavedProgress {
        UserDefaults.standard.data(forKey: key).flatMap(decoded) ?? SavedProgress()
    }

    static func loadFromCloud() -> SavedProgress? {
        NSUbiquitousKeyValueStore.default.data(forKey: key).flatMap(decoded)
    }

    private static func decoded(_ data: Data) -> SavedProgress? {
        try? JSONDecoder().decode(SavedProgress.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
        NSUbiquitousKeyValueStore.default.set(data, forKey: Self.key)
    }
}
