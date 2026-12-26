import Foundation
import WobbyCore

/// The progress all devices of a player share, in the player's own iCloud storage.
/// Without iCloud or internet it simply stays empty or catches up later.
final class CloudSave {
    /// Called when another device has changed something.
    var onChange: () -> Void = {}

    private let store = NSUbiquitousKeyValueStore.default

    init() {
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: store, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onChange() }
        }
        store.synchronize()
    }

    var saved: SharedProgress { SharedProgress(entries: store.dictionaryRepresentation) }

    func add(_ progress: SavedProgress, redressed: Set<String> = []) {
        let before = saved
        var after = before
        after.add(progress, redressed: redressed)
        for (key, value) in after.entries(changedSince: before) { store.set(value, forKey: key) }
    }
}
