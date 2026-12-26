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

    /// Reads the entries of the iCloud store. Anything unreadable counts as not there.
    public init(entries: [String: Any] = [:]) {
        for (key, value) in entries {
            guard let dot = key.firstIndex(of: ".") else { continue }
            let name = String(key[key.index(after: dot)...])
            switch key[..<dot] {
            case "owned": owned.insert(name)
            case "score": bestScores[name] = value as? Int
            case "outfit": outfits[name] = (value as? [String]).map(Set.init)
            default: break
            }
        }
    }

    /// One entry for each thing. iCloud keeps only the last value written to an entry, so with a single entry for
    /// everything, two devices writing at the same time would push each other's finds out.
    public var entries: [String: Any] {
        var entries: [String: Any] = [:]
        for name in owned { entries["owned." + name] = true }
        for (name, score) in bestScores { entries["score." + name] = score }
        for (name, outfit) in outfits { entries["outfit." + name] = outfit.sorted() }
        return entries
    }

    /// The entries that are new or different compared to `other`.
    public func entries(changedSince other: SharedProgress) -> [String: Any] {
        entries.filter { key, _ in
            let name = String(key.drop { $0 != "." }.dropFirst())
            return switch key.prefix(while: { $0 != "." }) {
            case "owned": !other.owned.contains(name)
            case "score": other.bestScores[name] != bestScores[name]
            default: other.outfits[name] != outfits[name]
            }
        }
    }

    /// Adds what this device has. `redressed` are the seals (by raw value) whose player has just changed their clothes;
    /// only their outfits are replaced. Otherwise two devices with different outfits would overwrite each other forever.
    public mutating func add(_ progress: SavedProgress, redressed: Set<String> = []) {
        owned.formUnion(progress.wardrobe.owned.map(\.rawValue))
        bestScores.merge(progress.bestScores, uniquingKeysWith: max)
        for (seal, outfit) in progress.wardrobe.outfits where outfits[seal] == nil || redressed.contains(seal) {
            outfits[seal] = Set(outfit.map(\.rawValue))
        }
    }
}
