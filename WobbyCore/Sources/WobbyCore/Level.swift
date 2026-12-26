import Foundation

public enum FishVariant: Equatable, Sendable {
    case golden, striped
    /// Shines by itself, visible even in the dark.
    case glowing
}

public enum CollectibleKind: Equatable, Sendable {
    case fish(FishVariant)
    case shell
    case heart
    case shield
    case star
    case camera
    /// Makes the light around the seal bigger for a while.
    case plankton
    case accessory(Accessory)
    case gift
}

public struct Collectible: Equatable, Sendable {
    public let kind: CollectibleKind
    public let position: Vec2
}

/// Raw values of kinds double as the names of their pictures.
public enum HazardKind: String, Sendable {
    case plasticBag, sixPackRing, bottle, crispPacket
    case hook, net, shark, propeller
    case jellyfish, anglerfish

    var damage: Int { self == .propeller ? 2 : 1 }
}

/// Movement as a pure function of time, so a hazard's position never depends on the frame rate.
public enum Motion: Equatable, Sendable {
    case still
    /// Swings around the starting point.
    case sway(by: Vec2, period: Double, phase: Double)
    /// Swims back and forth between the starting point and `distance` to the right of it.
    case patrol(distance: Double, period: Double, phase: Double)

    public func offset(at time: Double) -> Vec2 {
        switch self {
        case .still:
            return .zero
        case .sway(let amplitude, let period, let phase):
            let angle = 2 * Double.pi * (time / period + phase)
            return Vec2(amplitude.x * sin(angle), amplitude.y * sin(angle * 0.8 + 1))
        case .patrol(let distance, let period, let phase):
            let angle = 2 * Double.pi * (time / period + phase)
            return Vec2(distance * (1 - cos(angle)) / 2, 22 * sin(angle * 2))
        }
    }

    /// True while a patrolling hazard swims to the right.
    public func movesRight(at time: Double) -> Bool {
        guard case .patrol(_, let period, let phase) = self else { return false }
        return sin(2 * Double.pi * (time / period + phase)) > 0
    }
}

public struct Hazard: Equatable, Sendable {
    public let kind: HazardKind
    public let origin: Vec2
    public let shape: Shape
    public let motion: Motion
    /// Index of the whaler this hazard belongs to. It vanishes together with that ship.
    public let whaler: Int?

    public func position(at time: Double) -> Vec2 { origin + motion.offset(at: time) }
}

public enum BoatKind: Equatable, Sendable { case motorboat, whaler }

/// A ship on the surface. Only its propeller, a separate hazard, can hurt.
public struct Boat: Equatable, Sendable {
    public let x: Double
    /// Its number if it is a whaler, nil for a harmless motorboat.
    public let whaler: Int?
}

public enum SolidKind: String, Sendable { case floe, rock, stones }

/// Something the seal bumps into without being hurt.
public struct Solid: Equatable, Sendable {
    public let kind: SolidKind
    public let box: Box
}

/// Water that pushes everything inside it along.
public struct Current: Equatable, Sendable {
    public let box: Box
    public let push: Vec2
}

public enum FriendKind: String, Sendable { case robbie, tilda, karlo, walfried }

public struct Friend: Equatable, Sendable {
    public let kind: FriendKind
    public let position: Vec2
    public let line: String
    /// Only shows up once this whaler has been chased away.
    public let appearsAfterWhaler: Int?
}

public struct Zone: Equatable, Sendable {
    public let name: String
    public let startX: Double
    public var isKelpForest = false
    /// How dark it is, from 0 (day) to 1 (nothing visible without light).
    public var darkness = 0.0
}

public struct Level: Sendable {
    public static let seabedY = 110.0
    public static let surfaceY = 860.0
    public static let topY = 1240.0

    public var length: Double
    public var start: Vec2
    public var goalX: Double
    public var zones: [Zone] = []
    public var collectibles: [Collectible] = []
    public var hazards: [Hazard] = []
    public var boats: [Boat] = []
    public var solids: [Solid] = []
    public var currents: [Current] = []
    public var friends: [Friend] = []
    public var checkpoints: [Vec2] = []

    public init(length: Double, start: Vec2, goalX: Double) {
        self.length = length
        self.start = start
        self.goalX = goalX
    }

    public var whalerCount: Int { boats.count { $0.whaler != nil } }

    public func zone(at x: Double) -> Int? { zones.lastIndex { $0.startX <= x } }

    /// A level with darkness anywhere is a night level, with stars, lamps and lanterns.
    public var isNight: Bool { zones.contains { $0.darkness > 0 } }

    /// Fades from one zone to the next instead of switching.
    public func darkness(at x: Double) -> Double {
        let fade = 900.0
        guard let index = zone(at: x) else { return zones.first?.darkness ?? 0 }
        let previous = index > 0 ? zones[index - 1].darkness : zones[index].darkness
        let share = min((x - zones[index].startX) / fade, 1)
        return previous + (zones[index].darkness - previous) * share
    }

    /// Accessories lying openly in the level, where everybody can see them.
    var openAccessories: Set<Accessory> {
        Set(collectibles.compactMap { item in
            if case .accessory(let accessory) = item.kind { accessory } else { nil }
        })
    }
}

// MARK: - Building blocks for level designers

extension Level {
    public mutating func add(_ kind: CollectibleKind, _ x: Double, _ y: Double) {
        collectibles.append(Collectible(kind: kind, position: Vec2(x, y)))
    }

    /// A row of fish. `arc` lifts the middle of the row, which makes jumps and dives.
    public mutating func addFish(
        _ variant: FishVariant = .golden, from start: Vec2, to end: Vec2, count: Int, arc: Double = 0
    ) {
        for index in 0..<count {
            let t = count > 1 ? Double(index) / Double(count - 1) : 0
            let point = start + (end - start) * t
            add(.fish(variant), point.x, point.y + arc * 4 * t * (1 - t))
        }
    }

    public mutating func addLitter(
        _ kind: HazardKind, _ x: Double, _ y: Double, sway: Vec2 = Vec2(40, 50), period: Double = 6
    ) {
        hazards.append(Hazard(
            kind: kind, origin: Vec2(x, y), shape: .circle(radius: 34),
            motion: .sway(by: sway, period: period, phase: (x / 700).truncatingRemainder(dividingBy: 1)),
            whaler: nil
        ))
    }

    public mutating func addHook(_ x: Double, _ y: Double, travel: Double = 110, period: Double = 5) {
        hazards.append(Hazard(
            kind: .hook, origin: Vec2(x, y), shape: .circle(radius: 26),
            motion: .sway(by: Vec2(0, travel), period: period, phase: (x / 900).truncatingRemainder(dividingBy: 1)),
            whaler: nil
        ))
    }

    /// A net hanging from the surface down to `bottomY`.
    public mutating func addNet(_ x: Double, bottomY: Double, whaler: Int? = nil) {
        let half = (Level.surfaceY - bottomY) / 2
        hazards.append(Hazard(
            kind: .net, origin: Vec2(x, bottomY + half), shape: .box(half: Vec2(70, half - 12)),
            motion: .still, whaler: whaler
        ))
    }

    public mutating func addShark(_ x: Double, _ y: Double, distance: Double, period: Double, phase: Double = 0) {
        hazards.append(Hazard(
            kind: .shark, origin: Vec2(x, y), shape: .box(half: Vec2(88, 30)),
            motion: .patrol(distance: distance, period: period, phase: phase), whaler: nil
        ))
    }

    /// Bobs up and down. The tentacles count too, so the outline is taller than wide.
    public mutating func addJellyfish(_ x: Double, _ y: Double, travel: Double = 90, period: Double = 6) {
        hazards.append(Hazard(
            kind: .jellyfish, origin: Vec2(x, y), shape: .box(half: Vec2(34, 46)),
            motion: .sway(by: Vec2(16, travel), period: period, phase: (x / 800).truncatingRemainder(dividingBy: 1)),
            whaler: nil
        ))
    }

    /// Patrols slowly just above the sea floor. Only the body hurts, the lantern in front of it does not.
    public mutating func addAnglerfish(
        _ x: Double, _ y: Double = Level.seabedY + 105, distance: Double, period: Double = 14, phase: Double = 0
    ) {
        hazards.append(Hazard(
            kind: .anglerfish, origin: Vec2(x, y), shape: .box(half: Vec2(62, 38)),
            motion: .patrol(distance: distance, period: period, phase: phase), whaler: nil
        ))
    }

    public mutating func addBoat(_ kind: BoatKind, _ x: Double) {
        let whaler = kind == .whaler ? whalerCount : nil
        boats.append(Boat(x: x, whaler: whaler))
        let stern = kind == .whaler ? Vec2(x + 235, Level.surfaceY - 105) : Vec2(x + 135, Level.surfaceY - 70)
        hazards.append(Hazard(
            kind: .propeller, origin: stern, shape: .circle(radius: 40), motion: .still, whaler: whaler
        ))
    }

    public mutating func addFloe(_ x: Double, halfWidth: Double = 170) {
        solids.append(Solid(kind: .floe, box: Box(center: Vec2(x, Level.surfaceY + 2), half: Vec2(halfWidth, 38))))
    }

    public mutating func addRock(_ x: Double, height: Double, kind: SolidKind = .rock) {
        solids.append(Solid(kind: kind, box: Box(
            center: Vec2(x, Level.seabedY + height / 2 - 10), half: Vec2(height * 0.55, height / 2)
        )))
    }

    public mutating func addFriend(
        _ kind: FriendKind, _ x: Double, _ y: Double, says line: String, afterWhaler whaler: Int? = nil
    ) {
        friends.append(Friend(kind: kind, position: Vec2(x, y), line: line, appearsAfterWhaler: whaler))
    }

    /// A place to respawn, with Robbie waiting on the sea floor.
    public mutating func addCheckpoint(_ x: Double, robbieSays line: String) {
        checkpoints.append(Vec2(x, 420))
        addFriend(.robbie, x, Level.seabedY + 70, says: line)
    }
}
