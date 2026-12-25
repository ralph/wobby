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

    /// What the result card says at the party.
    public var finishTitle: String {
        switch self {
        case .wayToTheParty: "Das Fest kann beginnen!"
        case .lanternNight: "Das Laternenfest beginnt!"
        }
    }

    /// The level that has to be finished first.
    public var previous: LevelID? { Self.allCases.last { $0.number < number } }
    public var next: LevelID? { Self.allCases.first { $0.number > number } }

    public func isOpen(finished: Set<LevelID>) -> Bool { previous.map(finished.contains) ?? true }

    private var number: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}
