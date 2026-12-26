import Foundation
import WobbyCore

/// The progress all devices of a player share, in the player's own iCloud storage.
/// Without iCloud or internet it simply stays empty or catches up later.
final class CloudSave {
    /// Called when another device has changed something.
    var onChange: () -> Void = {}

    private static let key = "progress"
    private let store = NSUbiquitousKeyValueStore.default

    init() {
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: store, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onChange() }
        }
        store.synchronize()
    }

    var saved: SharedProgress { SharedProgress(propertyList: store.dictionary(forKey: Self.key) ?? [:]) }

    func add(_ progress: SavedProgress, replacingOutfits: Bool) {
        let before = saved
        var after = before
        after.add(progress, replacingOutfits: replacingOutfits)
        if after != before { store.set(after.propertyList, forKey: Self.key) }
    }
}
