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
    /// Belongs to the dog, who would love to have it back.
    case ball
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
    case gelato, coffeeCup

    var damage: Int { self == .propeller ? 2 : 1 }
}

/// Movement as a pure function of time, so a hazard's position never depends on the frame rate.
public enum Motion: Equatable, Sendable {
    case still
    /// Swings around the starting point.
    case sway(by: Vec2, period: Double, phase: Double)
    /// Swims back and forth between the starting point and `distance` to the right of it.
    case patrol(distance: Double, period: Double, phase: Double)
    /// Drives back and forth like a ship, turning around at both ends. `trailing` is how far behind the middle
    /// of the ship something hangs, so that a propeller always stays at the stern.
    case cruise(distance: Double, period: Double, phase: Double, trailing: Double)
    /// Sinks by `depth`, lies on the ground for a moment, vanishes and starts again at the top.
    case sink(depth: Double, period: Double, phase: Double)

    /// Share of a `sink` period that is spent falling.
    private static let fallingShare = 0.86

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
        case .cruise(let distance, let period, let phase, let trailing):
            let angle = 2 * Double.pi * (time / period + phase)
            return Vec2(distance * (1 - cos(angle)) / 2 - trailing * heading(at: time), 0)
        case .sink(let depth, let period, let phase):
            let share = Self.cycle(time, period, phase)
            return Vec2(28 * sin(share * 4 * Double.pi), -depth * min(share / Self.fallingShare, 1))
        }
    }

    /// Where a ship points: -1 is left, 1 is right, and values between belong to the turn.
    public func heading(at time: Double) -> Double {
        guard case .cruise(_, let period, let phase, _) = self else { return -1 }
        return min(max(5 * sin(2 * Double.pi * (time / period + phase)), -1), 1)
    }

    /// 1 for everything but sunken things, which fade away on the ground.
    public func visibility(at time: Double) -> Double {
        guard case .sink(_, let period, let phase) = self else { return 1 }
        return min((1 - Self.cycle(time, period, phase)) / (1 - Self.fallingShare), 1)
    }

    /// Progress within the current period, from 0 to 1.
    private static func cycle(_ time: Double, _ period: Double, _ phase: Double) -> Double {
        let cycles = time / period + phase
        return cycles - cycles.rounded(.down)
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
    /// Number of the culprit this hazard belongs to. It vanishes together with that ship.
    public let culprit: Int?

    public func position(at time: Double) -> Vec2 { origin + motion.offset(at: time) }
}

/// Raw values double as the names of their pictures.
public enum BoatKind: String, Sendable {
    case motorboat, whaler
    case vaporetto, tourBoat, ferry, speedboat

    /// Up to no good. A photo chases these away.
    var isCulprit: Bool {
        switch self {
        case .whaler, .tourBoat, .speedboat: true
        case .motorboat, .vaporetto, .ferry: false
        }
    }

    /// Where the propeller hangs while the ship points to the left: behind its middle and below the surface.
    fileprivate var stern: (behind: Double, below: Double, radius: Double) {
        switch self {
        case .motorboat: (135, 70, 40)
        case .whaler: (235, 105, 40)
        case .vaporetto: (262, 52, 40)
        case .tourBoat: (225, 72, 40)
        case .ferry: (425, 72, 60)
        case .speedboat: (155, 42, 36)
        }
    }
}

/// A ship on the surface. Only its propeller, a separate hazard, can hurt.
public struct Boat: Equatable, Sendable {
    public let kind: BoatKind
    public let origin: Double
    public let motion: Motion
    /// Its number if a photo can catch it, nil for everybody who behaves.
    public let culprit: Int?

    public func x(at time: Double) -> Double { origin + motion.offset(at: time).x }
}

public enum SolidKind: String, Sendable {
    case floe, rock, stones
    case gondola, pole, column

    /// Seals can lie on top of it.
    var isRestingPlace: Bool { self == .floe || self == .gondola }
}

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

public enum FriendKind: String, Sendable { case robbie, tilda, karlo, walfried, dog }

public struct Friend: Equatable, Sendable {
    public let kind: FriendKind
    public let position: Vec2
    public let line: String
    /// Said instead once the dog has the ball back.
    public let thanks: String?
    /// Only shows up once this culprit has been chased away.
    public let appearsAfterCulprit: Int?
}

public struct Zone: Equatable, Sendable {
    public let name: String
    public let startX: Double
    public var isKelpForest = false
    /// How dark it is, from 0 (day) to 1 (nothing visible without light).
    public var darkness = 0.0
}

/// The part of the world a level lies in. Decides what the scenery looks like.
public enum Place: Sendable { case arctic, venice }

public struct Level: Sendable {
    public static let seabedY = 110.0
    public static let surfaceY = 860.0
    public static let topY = 1240.0

    public var place = Place.arctic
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

    public init(place: Place = .arctic, length: Double, start: Vec2, goalX: Double) {
        self.place = place
        self.length = length
        self.start = start
        self.goalX = goalX
    }

    public var culpritCount: Int { boats.count { $0.culprit != nil } }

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
            culprit: nil
        ))
    }

    public mutating func addHook(_ x: Double, _ y: Double, travel: Double = 110, period: Double = 5) {
        hazards.append(Hazard(
            kind: .hook, origin: Vec2(x, y), shape: .circle(radius: 26),
            motion: .sway(by: Vec2(0, travel), period: period, phase: (x / 900).truncatingRemainder(dividingBy: 1)),
            culprit: nil
        ))
    }

    /// A net hanging from the surface down to `bottomY`.
    public mutating func addNet(_ x: Double, bottomY: Double, culprit: Int? = nil) {
        let half = (Level.surfaceY - bottomY) / 2
        hazards.append(Hazard(
            kind: .net, origin: Vec2(x, bottomY + half), shape: .box(half: Vec2(70, half - 12)),
            motion: .still, culprit: culprit
        ))
    }

    public mutating func addShark(_ x: Double, _ y: Double, distance: Double, period: Double, phase: Double = 0) {
        hazards.append(Hazard(
            kind: .shark, origin: Vec2(x, y), shape: .box(half: Vec2(88, 30)),
            motion: .patrol(distance: distance, period: period, phase: phase), culprit: nil
        ))
    }

    /// Bobs up and down. The tentacles count too, so the outline is taller than wide.
    public mutating func addJellyfish(_ x: Double, _ y: Double, travel: Double = 90, period: Double = 6) {
        hazards.append(Hazard(
            kind: .jellyfish, origin: Vec2(x, y), shape: .box(half: Vec2(34, 46)),
            motion: .sway(by: Vec2(16, travel), period: period, phase: (x / 800).truncatingRemainder(dividingBy: 1)),
            culprit: nil
        ))
    }

    /// Patrols slowly just above the sea floor. Only the body hurts, the lantern in front of it does not.
    public mutating func addAnglerfish(
        _ x: Double, _ y: Double = Level.seabedY + 105, distance: Double, period: Double = 14, phase: Double = 0
    ) {
        hazards.append(Hazard(
            kind: .anglerfish, origin: Vec2(x, y), shape: .box(half: Vec2(62, 38)),
            motion: .patrol(distance: distance, period: period, phase: phase), culprit: nil
        ))
    }

    /// A ship that stays where it is, or with a `distance` drives back and forth between `x` and `x + distance`.
    public mutating func addBoat(
        _ kind: BoatKind, _ x: Double, distance: Double = 0, period: Double = 1, phase: Double = 0
    ) {
        let culprit = kind.isCulprit ? culpritCount : nil
        func motion(trailing: Double) -> Motion {
            distance == 0 ? .still : .cruise(distance: distance, period: period, phase: phase, trailing: trailing)
        }
        boats.append(Boat(kind: kind, origin: x, motion: motion(trailing: 0), culprit: culprit))
        let stern = kind.stern
        let sternX = distance == 0 ? x + stern.behind : x
        hazards.append(Hazard(
            kind: .propeller, origin: Vec2(sternX, Level.surfaceY - stern.below), shape: .circle(radius: stern.radius),
            motion: motion(trailing: stern.behind), culprit: culprit
        ))
    }

    /// A crowded boat whose passengers drop things all the time, until they are caught doing it.
    public mutating func addTourBoat(_ x: Double) {
        let culprit = culpritCount
        addBoat(.tourBoat, x)
        let hands = Level.surfaceY + 60
        for (index, kind) in [HazardKind.gelato, .coffeeCup, .crispPacket].enumerated() {
            hazards.append(Hazard(
                kind: kind, origin: Vec2(x - 200 + Double(index) * 170, hands), shape: .circle(radius: 32),
                motion: .sink(depth: hands - Level.seabedY - 30, period: 7.5, phase: Double(index) * 0.37),
                culprit: culprit
            ))
        }
    }

    /// A moored gondola. The seal can jump on and rest between bow and gondolier.
    public mutating func addGondola(_ x: Double) {
        solids.append(Solid(kind: .gondola, box: Box(center: Vec2(x, Level.surfaceY + 4), half: Vec2(165, 34))))
    }

    /// A mooring pole standing on the sea floor.
    public mutating func addPole(_ x: Double, height: Double) { addPillar(.pole, x, height: height, halfWidth: height * 0.07) }

    /// A sunken marble column.
    public mutating func addColumn(_ x: Double, height: Double) {
        addPillar(.column, x, height: height, halfWidth: height * 0.1)
    }

    private mutating func addPillar(_ kind: SolidKind, _ x: Double, height: Double, halfWidth: Double) {
        solids.append(Solid(kind: kind, box: Box(
            center: Vec2(x, Level.seabedY + height / 2 - 10), half: Vec2(halfWidth, height / 2)
        )))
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
        _ kind: FriendKind, _ x: Double, _ y: Double, says line: String, thanks: String? = nil,
        afterCulprit culprit: Int? = nil
    ) {
        friends.append(Friend(
            kind: kind, position: Vec2(x, y), line: line, thanks: thanks, appearsAfterCulprit: culprit
        ))
    }

    /// A place to respawn, with Robbie waiting on the sea floor.
    public mutating func addCheckpoint(_ x: Double, robbieSays line: String) {
        checkpoints.append(Vec2(x, 420))
        addFriend(.robbie, x, Level.seabedY + 70, says: line)
    }
}
