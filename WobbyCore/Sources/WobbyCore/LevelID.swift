/// The levels in the order in which they are played.
public enum LevelID: String, CaseIterable, Sendable {
    case wayToTheParty, lanternNight

    public var level: Level {
        switch self {
        case .wayToTheParty: .wayToTheParty
        case .lanternNight: .lanternNight
        }
    }

    public var displayName: String {
        switch self {
        case .wayToTheParty: "Der Weg zum Fest"
        case .lanternNight: "Die Laternennacht"
        }
    }

    /// The level that has to be finished first.
    public var previous: LevelID? {
        switch self {
        case .wayToTheParty: nil
        case .lanternNight: .wayToTheParty
        }
    }
}
