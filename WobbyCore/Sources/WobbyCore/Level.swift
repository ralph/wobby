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
    /// The puffin knits a pullover from one of each colour.
    case wool(WoolColor)
    case pearl

    /// Without it a whole part of the level is lost.
    var isKey: Bool {
        switch self {
        case .camera, .ball, .wool: true
        default: false
        }
    }
}

public enum WoolColor: String, CaseIterable, Sendable { case red, white, blue }

public struct Collectible: Equatable, Sendable {
    public let kind: CollectibleKind
    public let position: Vec2
    /// The giant clam it lies in, if any. Only an open clam lets go of it.
    public var clam: Clam?
}

/// A giant clam that slowly opens and closes.
public struct Clam: Equatable, Sendable {
    public let period: Double
    public let phase: Double

    public func isOpen(at time: Double) -> Bool { cycle(time, period, phase) < 0.6 }
}

/// Raw values of kinds double as the names of their pictures.
public enum HazardKind: String, Sendable {
    case plasticBag, sixPackRing, bottle, crispPacket
    case hook, net, shark, propeller
    case jellyfish, anglerfish
    case gelato, coffeeCup
    case iceChunk
    case hammerhead, shipAnchor

    var damage: Int { self == .propeller ? 2 : 1 }
}

/// Movement as a pure function of time, so a hazard's position never depends on the frame rate.
public enum Motion: Equatable, Sendable {
    case still
    /// Swings around the starting point.
    case sway(by: Vec2, period: Double, phase: Double)
    /// Swims back and forth between the starting point and `distance` to the right of it.
    case patrol(distance: Double, period: Double, phase: Double)
    /// Drives back and forth like a ship, turning around at both ends.
    case cruise(distance: Double, period: Double, phase: Double)
    /// Sinks by `depth`, lies on the ground for a moment, vanishes and starts again at the top.
    case sink(depth: Double, period: Double, phase: Double)
    /// Breaks off a glacier `height` above the starting point, dives `depth` deep, floats up again and melts.
    case calve(height: Double, depth: Double, period: Double, phase: Double)
    /// Lies in wait, darts `distance` ahead (to the left if negative) and swims back slowly.
    case lunge(distance: Double, period: Double, phase: Double)
    /// Hangs still, drops `depth` deep, lies there for a while and is pulled up again.
    case plunge(depth: Double, period: Double, phase: Double)

    /// Share of a `sink` period that is spent falling.
    private static let fallingShare = 0.86
    /// When, within a `calve` period, the ice falls, reaches its deepest point, floats and melts.
    private enum Calving { static let falls = 0.34, deepest = 0.46, floats = 0.68, melts = 0.86 }
    /// When, within a `lunge` period, the shark takes aim, darts and turns back.
    private enum Lunging { static let aims = 0.16, darts = 0.34, turns = 0.47 }
    /// When, within a `plunge` period, the anchor rattles, falls, lies on the ground and is pulled up.
    private enum Plunging { static let rattles = 0.12, falls = 0.32, lies = 0.42, rises = 0.62 }

    public func offset(at time: Double) -> Vec2 {
        switch self {
        case .still:
            return .zero
        case .sway(let amplitude, let period, let phase):
            let angle = Self.angle(time, period, phase)
            return Vec2(amplitude.x * sin(angle), amplitude.y * sin(angle * 0.8 + 1))
        case .patrol(let distance, let period, let phase):
            let angle = Self.angle(time, period, phase)
            return Vec2(distance * (1 - cos(angle)) / 2, 22 * sin(angle * 2))
        case .cruise(let distance, let period, let phase):
            return Vec2(distance * (1 - cos(Self.angle(time, period, phase))) / 2, 0)
        case .sink(let depth, let period, let phase):
            let share = cycle(time, period, phase)
            return Vec2(28 * sin(share * 4 * Double.pi), -depth * min(share / Self.fallingShare, 1))
        case .calve(let height, let depth, let period, let phase):
            let share = cycle(time, period, phase)
            if share < Calving.falls { return Vec2(5 * sin(share * 400), height) }
            if share < Calving.deepest {
                let fall = (share - Calving.falls) / (Calving.deepest - Calving.falls)
                return Vec2(0, height - (height + depth) * fall * fall)
            }
            let rise = min((share - Calving.deepest) / (Calving.floats - Calving.deepest), 1)
            return Vec2(0, -depth * (1 - rise) * (1 - rise))
        case .lunge(let distance, let period, let phase):
            let share = cycle(time, period, phase)
            let bob = 8 * sin(share * 4 * Double.pi)
            if share < Lunging.darts { return Vec2(0, bob) }
            if share < Lunging.turns {
                return Vec2(distance * Self.eased((share - Lunging.darts) / (Lunging.turns - Lunging.darts)), bob)
            }
            return Vec2(distance * (1 - Self.eased((share - Lunging.turns) / (1 - Lunging.turns))), bob)
        case .plunge(let depth, let period, let phase):
            let share = cycle(time, period, phase)
            if share < Plunging.falls { return .zero }
            if share < Plunging.lies {
                let fall = (share - Plunging.falls) / (Plunging.lies - Plunging.falls)
                return Vec2(0, -depth * fall * fall)
            }
            return Vec2(0, -depth * (1 - Self.eased(max(share - Plunging.rises, 0) / (1 - Plunging.rises))))
        }
    }

    /// Where something points: -1 is left, 1 is right. Fish turn at once, ships take their time in between.
    public func heading(at time: Double) -> Double {
        switch self {
        case .still, .sway, .sink, .calve, .plunge: -1
        case .patrol(_, let period, let phase): sin(Self.angle(time, period, phase)) > 0 ? 1 : -1
        case .cruise(_, let period, let phase): min(max(5 * sin(Self.angle(time, period, phase)), -1), 1)
        case .lunge(let distance, let period, let phase):
            (cycle(time, period, phase) < Lunging.turns) == (distance > 0) ? 1 : -1
        }
    }

    /// 1 for everything but sunken things, which fade away on the ground, and melting ice.
    public func visibility(at time: Double) -> Double {
        switch self {
        case .still, .sway, .patrol, .cruise, .lunge, .plunge: 1
        case .sink(_, let period, let phase):
            min((1 - cycle(time, period, phase)) / (1 - Self.fallingShare), 1)
        case .calve(_, _, let period, let phase):
            min((1 - cycle(time, period, phase)) / (1 - Calving.melts), 1)
        }
    }

    /// True right before something sudden: while ice rumbles, a shark takes aim or an anchor chain rattles.
    public func isWarning(at time: Double) -> Bool {
        switch self {
        case .still, .sway, .patrol, .cruise, .sink: false
        case .calve(_, _, let period, let phase): cycle(time, period, phase) < Calving.falls
        case .lunge(_, let period, let phase):
            (Lunging.aims..<Lunging.darts).contains(cycle(time, period, phase))
        case .plunge(_, let period, let phase):
            (Plunging.rattles..<Plunging.falls).contains(cycle(time, period, phase))
        }
    }

    /// Starts and ends gently.
    private static func eased(_ share: Double) -> Double { share * share * (3 - 2 * share) }

    private static func angle(_ time: Double, _ period: Double, _ phase: Double) -> Double {
        2 * Double.pi * (time / period + phase)
    }
}

/// Progress within the current period, from 0 to 1.
private func cycle(_ time: Double, _ period: Double, _ phase: Double) -> Double {
    let cycles = time / period + phase
    return cycles - cycles.rounded(.down)
}

public struct Hazard: Equatable, Sendable {
    public let kind: HazardKind
    public let origin: Vec2
    public let shape: Shape
    public let motion: Motion
    /// Number of the culprit this hazard belongs to. It vanishes together with that ship.
    public let culprit: Int?
    /// How far it hangs behind `origin`, seen in the direction of travel. Keeps propellers at the stern.
    public var trailing = 0.0

    public func position(at time: Double) -> Vec2 {
        origin + motion.offset(at: time) - Vec2(trailing * motion.heading(at: time), 0)
    }
}

/// Raw values double as the names of their pictures.
public enum BoatKind: String, Sendable {
    case motorboat, whaler
    case vaporetto, tourBoat, ferry, speedboat
    case fishingBoat, excursionBoat, cruiseShip
    case reefBoat

    /// Up to no good. A photo chases these away.
    var isCulprit: Bool {
        switch self {
        case .whaler, .tourBoat, .speedboat, .excursionBoat, .cruiseShip, .reefBoat: true
        case .motorboat, .vaporetto, .ferry, .fishingBoat: false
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
        case .fishingBoat: (150, 62, 36)
        case .excursionBoat: (165, 40, 36)
        case .cruiseShip: (775, 150, 64)
        case .reefBoat: (215, 66, 40)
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
    case pier
    /// The part of a cruise ship that is in the way. The ship itself is drawn as a boat.
    case hull

    /// Seals can lie on top of it.
    var isRestingPlace: Bool { self == .floe || self == .gondola || self == .pier }
}

/// Something the seal bumps into without being hurt.
public struct Solid: Equatable, Sendable {
    public let kind: SolidKind
    public let box: Box
    /// Number of the ship it belongs to. It leaves together with that ship.
    public var culprit: Int?
}

/// Water that pushes everything inside it along.
public struct Current: Equatable, Sendable {
    public let box: Box
    public let push: Vec2
    /// Falls into the sea from above.
    public var isWaterfall = false
}

public enum FriendKind: String, Sendable {
    case robbie, tilda, karlo, walfried, dog, puffin
    case dugong, clownfish
    /// Holds still with its mouth open, because the cleaner fish are at work.
    case cleanShark
    /// Too big to stay in one place. It swims along, see `Escort`.
    case whaleShark

    /// What it gives the seal as a thank-you.
    var present: Accessory? {
        switch self {
        case .puffin: .norwegianSweater
        case .dugong: .mermaidTail
        default: nil
        }
    }
}

/// Who swims along with the seal for a while. Raw values double as the names of the pictures.
public enum Escort: String, Sendable { case salmon, hatchlings = "hatchling", whaleShark }

/// Plants that grow densely in some zones. Raw values double as the names of the pictures.
public enum Thicket: String, Sendable { case kelp, seagrass }

public struct Friend: Equatable, Sendable {
    public let kind: FriendKind
    public let position: Vec2
    public let line: String
    /// Said instead once the friend got what was missing: the dog the ball, the puffin the wool, the dugong colours.
    public let thanks: String?
    /// Only shows up once this culprit has been chased away.
    public let appearsAfterCulprit: Int?
}

public struct Zone: Equatable, Sendable {
    public let name: String
    public let startX: Double
    public var thicket: Thicket?
    public var escort: Escort?
    /// How dark it is, from 0 (day) to 1 (nothing visible without light).
    public var darkness = 0.0
}

/// The part of the world a level lies in. Decides what the scenery looks like.
public enum Place: Sendable { case arctic, venice, fjord, reef }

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
    /// Bleached corals. They get their colours back when a seal swims by.
    public var corals: [Vec2] = []

    public init(place: Place = .arctic, length: Double, start: Vec2, goalX: Double) {
        self.place = place
        self.length = length
        self.start = start
        self.goalX = goalX
    }

    public var culpritCount: Int { boats.count { $0.culprit != nil } }

    public func zone(at x: Double) -> Int? { zones.lastIndex { $0.startX <= x } }

    /// What is special about the zone at `x`, like its thicket.
    public func feature<Feature>(_ feature: KeyPath<Zone, Feature?>, at x: Double) -> Feature? {
        zone(at: x).flatMap { zones[$0][keyPath: feature] }
    }

    /// How many corals have to be colourful before the dugong is happy.
    public var coralGoal: Int { Int((Double(corals.count) * 0.7).rounded(.up)) }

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

    /// Accessories that have their own place in the level: lying openly, or given by a friend.
    var placedAccessories: Set<Accessory> {
        Set(friends.compactMap(\.kind.present)).union(collectibles.compactMap { item in
            if case .accessory(let accessory) = item.kind { accessory } else { nil }
        })
    }
}

// MARK: - Building blocks for level designers

extension Level {
    public mutating func add(_ kind: CollectibleKind, _ x: Double, _ y: Double) {
        collectibles.append(Collectible(kind: kind, position: Vec2(x, y)))
    }

    /// A treasure inside a giant clam on the sea floor.
    public mutating func addClam(_ kind: CollectibleKind, _ x: Double, period: Double = 5, phase: Double = 0) {
        collectibles.append(Collectible(
            kind: kind, position: Vec2(x, Level.seabedY + 92), clam: Clam(period: period, phase: phase)
        ))
    }

    /// A bleached coral, standing on the sea floor or with `foot` on a rock.
    public mutating func addCoral(_ x: Double, foot: Double = Level.seabedY) {
        corals.append(Vec2(x, foot + 80))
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

    /// Lies in wait at `x` and darts `distance` ahead, to the left if negative.
    public mutating func addHammerhead(
        _ x: Double, _ y: Double, distance: Double, period: Double = 7, phase: Double = 0
    ) {
        hazards.append(Hazard(
            kind: .hammerhead, origin: Vec2(x, y), shape: .box(half: Vec2(96, 34)),
            motion: .lunge(distance: distance, period: period, phase: phase), culprit: nil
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
        let motion = distance == 0 ? Motion.still : .cruise(distance: distance, period: period, phase: phase)
        boats.append(Boat(kind: kind, origin: x, motion: motion, culprit: culprit))
        let stern = kind.stern
        hazards.append(Hazard(
            kind: .propeller, origin: Vec2(x, Level.surfaceY - stern.below), shape: .circle(radius: stern.radius),
            motion: motion, culprit: culprit, trailing: stern.behind
        ))
    }

    /// A crowded boat whose passengers drop things all the time, until they are caught doing it.
    public mutating func addTourBoat(_ x: Double) {
        let culprit = culpritCount
        addBoat(.tourBoat, x)
        addDroppings([(.gelato, x - 200), (.coffeeCup, x - 30), (.crispPacket, x + 140)], from: 60, culprit: culprit)
    }

    /// Throws its anchor into the corals again and again, until it is caught doing it.
    public mutating func addReefBoat(_ x: Double, period: Double = 7, phase: Double = 0) {
        let culprit = culpritCount
        addBoat(.reefBoat, x)
        let hanging = Level.surfaceY - 80
        hazards.append(Hazard(
            kind: .shipAnchor, origin: Vec2(x - 235, hanging), shape: .circle(radius: 46),
            motion: .plunge(depth: hanging - Level.seabedY - 45, period: period, phase: phase), culprit: culprit
        ))
    }

    /// Far too big for the fjord. The hull is in the way, so one has to dive below it, and litter falls at both ends.
    public mutating func addCruiseShip(_ x: Double) {
        let culprit = culpritCount
        addBoat(.cruiseShip, x)
        // Reaches higher than any jump.
        let bottom = Level.surfaceY - 210, top = Level.topY + 100
        solids.append(Solid(
            kind: .hull, box: Box(center: Vec2(x + 50, (bottom + top) / 2), half: Vec2(660, (top - bottom) / 2)),
            culprit: culprit
        ))
        addDroppings(
            [(.coffeeCup, x - 900), (.plasticBag, x - 780), (.crispPacket, x + 900)], from: 230, culprit: culprit
        )
    }

    /// Things that passengers let fall again and again from `height` above the surface.
    private mutating func addDroppings(_ things: [(kind: HazardKind, x: Double)], from height: Double, culprit: Int) {
        let hands = Level.surfaceY + height
        for (index, thing) in things.enumerated() {
            hazards.append(Hazard(
                kind: thing.kind, origin: Vec2(thing.x, hands), shape: .circle(radius: 32),
                motion: .sink(depth: hands - Level.seabedY - 30, period: 7.5, phase: Double(index) * 0.37),
                culprit: culprit
            ))
        }
    }

    /// Ice that breaks off the glacier at `x` again and again.
    public mutating func addIceChunk(_ x: Double, period: Double = 8, phase: Double = 0) {
        hazards.append(Hazard(
            kind: .iceChunk, origin: Vec2(x, Level.surfaceY - 10), shape: .circle(radius: 52),
            motion: .calve(height: 300, depth: 260, period: period, phase: phase), culprit: nil
        ))
    }

    /// Carries everybody along to the right.
    public mutating func addStream(_ x: Double, _ y: Double, halfWidth: Double) {
        currents.append(Current(box: Box(center: Vec2(x, y), half: Vec2(halfWidth, 260)), push: Vec2(330, 0)))
    }

    /// Pushes down everybody who swims through it near the surface.
    public mutating func addWaterfall(_ x: Double) {
        currents.append(Current(
            box: Box(center: Vec2(x, Level.surfaceY - 180), half: Vec2(55, 180)), push: Vec2(0, -270), isWaterfall: true
        ))
    }

    /// A floating jetty to lie on.
    public mutating func addPier(_ x: Double) {
        solids.append(Solid(kind: .pier, box: Box(center: Vec2(x, Level.surfaceY + 4), half: Vec2(230, 30))))
    }

    /// A moored gondola. The seal can jump on and rest between bow and gondolier.
    public mutating func addGondola(_ x: Double) {
        solids.append(Solid(kind: .gondola, box: Box(center: Vec2(x, Level.surfaceY + 4), half: Vec2(165, 34))))
    }

    /// A mooring pole standing on the sea floor.
    public mutating func addPole(_ x: Double, height: Double) { addStanding(.pole, x, height: height, halfWidth: height * 0.07) }

    /// A sunken marble column.
    public mutating func addColumn(_ x: Double, height: Double) {
        addStanding(.column, x, height: height, halfWidth: height * 0.1)
    }

    /// Something solid on the sea floor, sunk in a little.
    private mutating func addStanding(_ kind: SolidKind, _ x: Double, height: Double, halfWidth: Double) {
        solids.append(Solid(kind: kind, box: Box(
            center: Vec2(x, Level.seabedY + height / 2 - 10), half: Vec2(halfWidth, height / 2)
        )))
    }

    public mutating func addFloe(_ x: Double, halfWidth: Double = 170) {
        solids.append(Solid(kind: .floe, box: Box(center: Vec2(x, Level.surfaceY + 2), half: Vec2(halfWidth, 38))))
    }

    public mutating func addRock(_ x: Double, height: Double, kind: SolidKind = .rock) {
        addStanding(kind, x, height: height, halfWidth: height * 0.55)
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
