/// What the game remembers, on this device and in iCloud.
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

    /// Adds what another device has reached: the better score counts, and accessories are put together.
    public mutating func merge(_ other: SavedProgress) {
        bestScores.merge(other.bestScores, uniquingKeysWith: max)
        wardrobe.merge(other.wardrobe)
    }
}
