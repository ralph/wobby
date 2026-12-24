public enum SealCharacter: String, Codable, CaseIterable, Sendable {
    case wobby, marieke

    public var displayName: String {
        switch self {
        case .wobby: "Wobby"
        case .marieke: "Marieke"
        }
    }

    public var friend: SealCharacter { self == .wobby ? .marieke : .wobby }
}

/// Where on the seal an accessory is worn. Only one accessory fits per slot.
public enum Slot: String, Codable, CaseIterable, Sendable {
    case head, eyes, neck, flipper, waist

    public var displayName: String {
        switch self {
        case .head: "Kopf"
        case .eyes: "Augen"
        case .neck: "Hals"
        case .flipper: "Flosse"
        case .waist: "Hüfte"
        }
    }
}

public enum Accessory: String, Codable, CaseIterable, Sendable {
    case crown, bow, flowerWreath, sailorHat
    case sunglasses, heartGlasses
    case pearlNecklace, shellNecklace, scarf
    case rainbowBracelet, sparkleBracelet
    case tutu

    public var slot: Slot {
        switch self {
        case .crown, .bow, .flowerWreath, .sailorHat: .head
        case .sunglasses, .heartGlasses: .eyes
        case .pearlNecklace, .shellNecklace, .scarf: .neck
        case .rainbowBracelet, .sparkleBracelet: .flipper
        case .tutu: .waist
        }
    }

    public var displayName: String {
        switch self {
        case .crown: "Krönchen"
        case .bow: "Schleife"
        case .flowerWreath: "Blumenkranz"
        case .sailorHat: "Matrosenmütze"
        case .sunglasses: "Sonnenbrille"
        case .heartGlasses: "Herzbrille"
        case .pearlNecklace: "Perlenkette"
        case .shellNecklace: "Muschelkette"
        case .scarf: "Schal"
        case .rainbowBracelet: "Regenbogen-Armband"
        case .sparkleBracelet: "Glitzer-Armband"
        case .tutu: "Röckchen"
        }
    }
}

/// Everything found so far, and what each seal is wearing.
public struct Wardrobe: Codable, Equatable, Sendable {
    public private(set) var owned: Set<Accessory> = []
    private var outfits: [String: Set<Accessory>] = [:]

    public init() {}

    public func outfit(of seal: SealCharacter) -> Set<Accessory> {
        outfits[seal.rawValue] ?? []
    }

    /// Adds a new accessory. Returns false if it was already there.
    @discardableResult
    public mutating func unlock(_ accessory: Accessory) -> Bool {
        owned.insert(accessory).inserted
    }

    /// Puts the accessory on, or takes it off if the seal already wears it.
    public mutating func toggle(_ accessory: Accessory, on seal: SealCharacter) {
        guard owned.contains(accessory) else { return }
        var outfit = outfit(of: seal)
        if outfit.remove(accessory) == nil {
            outfit = outfit.filter { $0.slot != accessory.slot }
            outfit.insert(accessory)
        }
        outfits[seal.rawValue] = outfit
    }
}
