/// The levels in the order in which they are played.
public enum LevelID: String, CaseIterable, Sendable {
    case wayToTheParty, lanternNight, venice, norway, reef

    public var level: Level {
        switch self {
        case .wayToTheParty: .wayToTheParty
        case .lanternNight: .lanternNight
        case .venice: .venice
        case .norway: .norway
        case .reef: .reef
        }
    }

    public var displayName: String {
        switch self {
        case .wayToTheParty: "Der Weg zum Fest"
        case .lanternNight: "Die Laternennacht"
        case .venice: "Ciao, Venedig!"
        case .norway: "Hei, Norwegen!"
        case .reef: "G’day, Great Barrier Reef!"
        }
    }

    /// What the result card says at the party.
    public var finishTitle: String {
        switch self {
        case .wayToTheParty: "Das Fest kann beginnen!"
        case .lanternNight: "Das Laternenfest beginnt!"
        case .venice: "Eis für alle!"
        case .norway: "Fest am Fjord!"
        case .reef: "Das Korallenfest beginnt!"
        }
    }

    /// Tells what the camera is for.
    public var photoHint: String {
        switch self {
        case .wayToTheParty, .lanternNight: "Knips die Walfänger!"
        case .venice, .norway: "Knips Müllwerfer und Raser!"
        case .reef: "Knips die Ankerwerfer!"
        }
    }

    /// What photos have achieved, for the result card.
    public var catchSummary: String {
        switch self {
        case .wayToTheParty, .lanternNight: "Walfänger vertrieben"
        case .venice, .norway, .reef: "Übeltäter erwischt"
        }
    }

    /// The level that has to be finished first.
    public var previous: LevelID? { Self.allCases.last { $0.number < number } }
    public var next: LevelID? { Self.allCases.first { $0.number > number } }

    public func isOpen(finished: Set<LevelID>) -> Bool { previous.map(finished.contains) ?? true }

    private var number: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}
