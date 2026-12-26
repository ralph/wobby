/// What the game remembers on this device.
public struct SavedProgress: Codable, Equatable, Sendable {
    public var seal = SealCharacter.wobby
    public var wardrobe = Wardrobe()
    /// Best result per level, by its raw value. Only finished levels have one.
    public var bestScores: [String: Int] = [:]
    public var isSoundOn = true

    public init() {}

    /// Missing values keep their defaults, so progress saved by an older version is never lost.
    public init(from decoder: Decoder) throws {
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

    public func isOpen(_ level: LevelID) -> Bool {
        level.isOpen(finished: Set(bestScores.keys.compactMap(LevelID.init)))
    }

    /// Takes over what other devices have found and reached. Nothing already here gets lost, and a seal that
    /// has been dressed on this device keeps her outfit.
    public mutating func merge(_ shared: SharedProgress) {
        bestScores.merge(shared.bestScores, uniquingKeysWith: max)
        wardrobe.merge(
            owned: Set(shared.owned.compactMap(Accessory.init)),
            outfits: shared.outfits.mapValues { Set($0.compactMap(Accessory.init)) }
        )
    }
}

/// What all devices of a player have in common. Which seal is played and whether sound is on stays with each device.
///
/// Holds plain names, so a device with an older version passes on what it doesn't know yet.
public struct SharedProgress: Equatable, Sendable {
    public private(set) var owned: Set<String> = []
    public private(set) var bestScores: [String: Int] = [:]
    public private(set) var outfits: [String: Set<String>] = [:]

    /// Reads a property list. Anything missing or unreadable counts as not there.
    public init(propertyList: [String: Any] = [:]) {
        owned = Set(propertyList["owned"] as? [String] ?? [])
        bestScores = propertyList["bestScores"] as? [String: Int] ?? [:]
        outfits = (propertyList["outfits"] as? [String: [String]] ?? [:]).mapValues(Set.init)
    }

    public var propertyList: [String: Any] {
        ["owned": owned.sorted(), "bestScores": bestScores, "outfits": outfits.mapValues { $0.sorted() }]
    }

    /// Adds what this device has. Only a player changing clothes may replace an outfit: if merging did it too,
    /// two devices with different outfits would overwrite each other forever.
    public mutating func add(_ progress: SavedProgress, replacingOutfits: Bool) {
        owned.formUnion(progress.wardrobe.owned.map(\.rawValue))
        bestScores.merge(progress.bestScores, uniquingKeysWith: max)
        outfits.merge(progress.wardrobe.outfits.mapValues { Set($0.map(\.rawValue)) }) { shared, own in
            replacingOutfits ? own : shared
        }
    }
}
