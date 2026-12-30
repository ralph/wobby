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
public enum Slot: Sendable { case head, eyes, neck, flipper, waist, body, back }

public enum Accessory: String, Codable, CaseIterable, Sendable {
    case crown, bow, flowerWreath, sailorHat, headlamp, gondolierHat
    case sunglasses, heartGlasses, carnivalMask
    case pearlNecklace, shellNecklace, scarf
    case rainbowBracelet, sparkleBracelet
    case tutu
    case norwegianSweater
    case divingMask, sharkFin, mermaidTail

    public var slot: Slot {
        switch self {
        case .crown, .bow, .flowerWreath, .sailorHat, .headlamp, .gondolierHat: .head
        case .sunglasses, .heartGlasses, .carnivalMask, .divingMask: .eyes
        case .pearlNecklace, .shellNecklace, .scarf: .neck
        case .rainbowBracelet, .sparkleBracelet: .flipper
        case .tutu, .mermaidTail: .waist
        case .norwegianSweater: .body
        case .sharkFin: .back
        }
    }

    public var displayName: String {
        switch self {
        case .crown: "Krönchen"
        case .bow: "Schleife"
        case .flowerWreath: "Blumenkranz"
        case .sailorHat: "Matrosenmütze"
        case .headlamp: "Stirnlampe"
        case .gondolierHat: "Gondoliere-Hut"
        case .sunglasses: "Sonnenbrille"
        case .heartGlasses: "Herzbrille"
        case .carnivalMask: "Karnevalsmaske"
        case .pearlNecklace: "Perlenkette"
        case .shellNecklace: "Muschelkette"
        case .scarf: "Schal"
        case .rainbowBracelet: "Regenbogen-Armband"
        case .sparkleBracelet: "Glitzer-Armband"
        case .tutu: "Röckchen"
        case .norwegianSweater: "Norwegerpullover"
        case .divingMask: "Taucherbrille"
        case .sharkFin: "Haiflosse"
        case .mermaidTail: "Meerjungfrauenflosse"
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
        if outfit(of: seal).contains(accessory) {
            outfits[seal.rawValue]?.remove(accessory)
        } else {
            wear(accessory, on: seal)
        }
    }

    /// Puts it on, in place of whatever else is worn there.
    public mutating func wear(_ accessory: Accessory, on seal: SealCharacter) {
        guard owned.contains(accessory) else { return }
        outfits[seal.rawValue] = outfit(of: seal).filter { $0.slot != accessory.slot }.union([accessory])
    }

    /// Adds everything found on another device, and the outfits of seals that were never dressed here.
    mutating func merge(_ other: Wardrobe) {
        owned.formUnion(other.owned)
        outfits.merge(other.outfits) { own, _ in own }
    }
}
