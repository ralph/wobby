import Foundation

/// What the player wants in one frame, no matter which device it came from.
public struct PlayerInput: Equatable, Sendable {
    /// Direction with a length between 0 and 1.
    public var move: Vec2
    /// True only in the frame in which the button goes down.
    public var dash: Bool
    /// True only in the frame in which the button goes down.
    public var photo: Bool

    public init(move: Vec2 = .zero, dash: Bool = false, photo: Bool = false) {
        self.move = move
        self.dash = dash
        self.photo = photo
    }
}

public enum PhotoTarget: Equatable, Sendable { case culprit(Int), friend(FriendKind), nothing }

/// Things that happened during a step. The app turns them into sound, animation and text.
public enum GameEvent: Equatable, Sendable {
    case collected(CollectibleKind, at: Vec2)
    case accessoryFound(Accessory)
    case giftBonus
    case healed
    case extraLife
    case hurt(by: HazardKind)
    case shieldPopped
    case lifeLost
    case respawned
    case gameOver
    case checkpoint(Int)
    case zoneEntered(Int)
    case dashed
    case leftWater
    case enteredWater
    case photo(PhotoTarget)
    case ballReturned
    /// A bleached coral has its colours back.
    case coralRevived(Int)
    /// Enough corals are colourful for the dugong.
    case reefRevived
    /// A friend got everything that was missing and says thank you with something to wear.
    case thanked(with: Accessory)
    case finished
}

public enum Phase: Equatable, Sendable {
    case playing
    /// A life was lost; the seal rests until `until` and then continues at the last checkpoint.
    case resting(until: Double)
    case gameOver
    case finished
}

/// The complete state of one run through a level.
///
/// It is a value type on purpose: copying it gives a cheap "what if", which `AutoPilot` uses to look ahead.
public struct GameWorld: Sendable {
    public enum Rules {
        public static let maxHearts = 3
        public static let startLives = 3
        public static let fishPerHeart = 10
        public static let shellsPerLife = 10
        public static let fishPoints = 10
        public static let shellPoints = 50
        public static let accessoryPoints = 100
        public static let giftPoints = 200
        public static let culpritPoints = 500
        public static let friendPoints = 50
        public static let ballPoints = 300
        public static let pearlPoints = 100
        public static let coralPoints = 20
        public static let sealRadius = 42.0
        static let pickupRadius = 82.0
        static let swimSpeed = 310.0
        static let starFactor = 1.35
        static let tangledFactor = 0.45
        static let dashSpeed = 740.0
        static let dashDuration = 0.28
        static let dashCooldown = 0.9
        /// How long after a dash its speed still carries the seal out of the water.
        static let dashSwing = 0.4
        static let gravity = 1300.0
        static let turnDelay = 0.07
        static let safeTimeAfterHit = 2.0
        static let tangledTime = 1.2
        static let starTime = 6.0
        static let glowTime = 10.0
        /// How far the seal's own light reaches at night, and with plankton.
        static let lightRadius = 340.0
        static let glowingLightRadius = 620.0
        static let headlampFactor = 1.25
        static let restTime = 1.8
        static let photoRange = 640.0
        /// How close the seal has to come before the dog catches the ball or the puffin takes the wool.
        static let throwRange = 420.0
        /// How close to a bleached coral the seal has to swim.
        static let coralRange = 215.0
        /// How far the seal swims before the whale shark is beside her.
        static let whaleSharkDelay = 700.0
    }

    public let level: Level

    public private(set) var phase = Phase.playing
    public private(set) var time = 0.0
    public private(set) var position: Vec2
    public private(set) var velocity = Vec2.zero
    public private(set) var facesRight = true
    /// Lying on an ice floe.
    public private(set) var isGrounded = false

    public private(set) var hearts = Rules.maxHearts
    public private(set) var lives: Int
    public private(set) var score = 0
    public private(set) var fish = 0
    public private(set) var shells = 0
    public private(set) var hasCamera = false
    public private(set) var hasShield = false
    /// Balanced on the nose until the dog is near.
    public private(set) var hasBall = false
    /// Wool on its way to the puffin.
    public private(set) var wool: Set<WoolColor> = []
    /// Friends who got what they were missing.
    public private(set) var happyFriends: Set<FriendKind> = []
    public private(set) var collected: Set<Int> = []
    /// Corals that are colourful again.
    public private(set) var revivedCorals: Set<Int> = []
    public private(set) var caughtCulprits: Set<Int> = []
    public private(set) var photographedFriends: Set<FriendKind> = []
    public private(set) var checkpoint: Int?
    public private(set) var zone: Int?
    public private(set) var wardrobe: Wardrobe

    private var starUntil = 0.0
    private var glowUntil = 0.0
    private var safeUntil = 0.0
    private var tangledUntil = 0.0
    private var dashUntil = 0.0
    private var nextDash = 0.0
    private var wantsToTurnSince: Double?

    public init(level: Level, wardrobe: Wardrobe = Wardrobe(), lives: Int = Rules.startLives) {
        self.level = level
        self.wardrobe = wardrobe
        self.lives = lives
        position = level.start
    }

    // MARK: Derived state

    /// False once the run is over, one way or the other.
    public var isRunning: Bool { phase != .gameOver && phase != .finished }
    public var isInAir: Bool { position.y > Level.surfaceY && !isGrounded }
    public var hasStar: Bool { time < starUntil }
    /// Plankton lights up the surroundings.
    public var isGlowing: Bool { time < glowUntil }

    /// How far the seal can see in the dark.
    public func lightRadius(wearing outfit: Set<Accessory>) -> Double {
        (isGlowing ? Rules.glowingLightRadius : Rules.lightRadius)
            * (outfit.contains(.headlamp) ? Rules.headlampFactor : 1)
    }

    public var isSafe: Bool { time < safeUntil }
    public var isTangled: Bool { time < tangledUntil }
    public var isDashing: Bool { time < dashUntil }

    public func isActive(_ hazard: Hazard) -> Bool {
        !hasCaught(hazard.culprit)
    }

    /// False for everybody who behaves.
    public func hasCaught(_ culprit: Int?) -> Bool { culprit.map(caughtCulprits.contains) ?? false }

    /// False for what was collected already, and for spare cameras once there is one.
    public func isAvailable(_ collectible: Int) -> Bool {
        !collected.contains(collectible) && !(hasCamera && level.collectibles[collectible].kind == .camera)
    }

    public func isPresent(_ friend: Friend) -> Bool {
        friend.appearsAfterCulprit == nil || hasCaught(friend.appearsAfterCulprit)
    }

    /// What a friend has to say right now.
    public func line(of friend: Friend) -> String {
        happyFriends.contains(friend.kind) ? friend.thanks ?? friend.line : friend.line
    }

    /// What a photo taken right now would show.
    public var photoTarget: PhotoTarget {
        guard hasCamera else { return .nothing }
        func distance(_ boat: Boat) -> Double { abs(boat.x(at: time) - position.x) }
        let culprits = level.boats.filter { boat in
            boat.culprit != nil && !hasCaught(boat.culprit) && distance(boat) < Rules.photoRange
        }
        if let culprit = culprits.min(by: { distance($0) < distance($1) })?.culprit {
            return .culprit(culprit)
        }
        let friend = level.friends.first {
            isPresent($0) && !photographedFriends.contains($0.kind)
                && $0.position.distance(to: position) < Rules.photoRange * 0.6
        }
        if let friend { return .friend(friend.kind) }
        // The whale shark needs a moment to catch up before it can be in the picture.
        let isRiding = [0, Rules.whaleSharkDelay].allSatisfy {
            level.feature(\.escort, at: position.x - $0) == .whaleShark
        }
        return isRiding && !photographedFriends.contains(.whaleShark) ? .friend(.whaleShark) : .nothing
    }

    /// 1 to 3 starfish, depending on how much of the level was discovered.
    public var rating: Int {
        let treasures = level.collectibles.count {
            switch $0.kind {
            case .fish, .shell: true
            default: false
            }
        }
        let share = Double(fish + shells + caughtCulprits.count * 5)
            / Double(max(treasures + level.culpritCount * 5, 1))
        return share >= 0.75 ? 3 : share >= 0.4 ? 2 : 1
    }

    // MARK: Simulation

    /// Moves the world forward. Long pauses are cut to 1/30 s so nothing can jump through anything.
    public mutating func step(_ deltaTime: Double, input: PlayerInput) -> [GameEvent] {
        var events: [GameEvent] = []
        let dt = min(max(deltaTime, 0), 1.0 / 30)
        time += dt

        switch phase {
        case .finished, .gameOver:
            return events
        case .resting(let until):
            if time >= until { respawn(&events) }
            return events
        case .playing:
            break
        }

        if input.photo { takePhoto(&events) }
        move(dt, input: input, events: &events)
        collect(&events)
        reviveCorals(&events)
        checkHazards(&events)
        checkProgress(&events)
        return events
    }

    private mutating func move(_ dt: Double, input: PlayerInput, events: inout [GameEvent]) {
        let wish = input.move.limited(to: 1)
        let wasAboveSurface = position.y > Level.surfaceY
        turnAround(towards: wish)

        if input.dash, time >= nextDash, !isInAir, !isTangled {
            startDash(towards: wish)
            events.append(.dashed)
        }

        if isInAir {
            velocity.y -= Rules.gravity * dt
            velocity.x += wish.x * 500 * dt
        } else if isGrounded {
            velocity.y -= Rules.gravity * dt
            velocity.x += (wish.x * 260 - velocity.x) * min(dt * 5, 1)
        } else if !isDashing {
            var speed = Rules.swimSpeed
            if hasStar { speed *= Rules.starFactor }
            if isTangled { speed *= Rules.tangledFactor }
            velocity += (wish * speed - velocity) * min(dt * 5, 1)
        }

        var drift = Vec2.zero
        if !wasAboveSurface {
            for current in level.currents where current.box.contains(position) { drift += current.push }
        }
        position += (velocity + drift) * dt
        isGrounded = false
        resolveSolids()
        keepInsideLevel(cameFromWater: !wasAboveSurface)

        let isAboveSurface = position.y > Level.surfaceY
        if isAboveSurface != wasAboveSurface { events.append(isAboveSurface ? .leftWater : .enteredWater) }
    }

    /// Turning swings the camera and the friend around too, so the player has to mean it: clearly sideways,
    /// and longer than a stick needs to spring back to its centre.
    private mutating func turnAround(towards wish: Vec2) {
        let isMeant = abs(wish.x) > 0.35 && abs(wish.x) > abs(wish.y) * 0.5 && (wish.x > 0) != facesRight
        guard isMeant else { return wantsToTurnSince = nil }
        let since = wantsToTurnSince ?? time
        wantsToTurnSince = since
        if time - since >= Rules.turnDelay {
            facesRight.toggle()
            wantsToTurnSince = nil
        }
    }

    private mutating func startDash(towards wish: Vec2) {
        let forward = Vec2(facesRight ? 1 : -1, 0)
        var direction = wish.length > 0.2 ? wish.normalized : forward
        // From an ice floe the only useful dash is a jump.
        if isGrounded { direction = Vec2(direction.x * 0.6, 0.8) }
        velocity = direction * Rules.dashSpeed
        dashUntil = time + Rules.dashDuration
        nextDash = time + Rules.dashCooldown
        isGrounded = false
    }

    private mutating func resolveSolids() {
        for solid in level.solids
        where abs(solid.box.center.x - position.x) < solid.box.half.x + 100 && !hasCaught(solid.culprit) {
            let closest = solid.box.closestPoint(to: position)
            let gap = position - closest
            guard gap.length < Rules.sealRadius else { continue }
            // Centre inside the box: leave through the nearer horizontal face.
            let normal = gap.length > 0.001 ? gap.normalized : Vec2(0, position.y >= solid.box.center.y ? 1 : -1)
            let exit = gap.length > 0.001
                ? closest
                : Vec2(position.x, solid.box.center.y + normal.y * solid.box.half.y)
            position = exit + normal * Rules.sealRadius
            let speedIntoSolid = velocity.x * normal.x + velocity.y * normal.y
            if speedIntoSolid < 0 { velocity += normal * -speedIntoSolid }
            if solid.kind.isRestingPlace, normal.y > 0.7, position.y > Level.surfaceY { isGrounded = true }
        }
    }

    private mutating func keepInsideLevel(cameFromWater: Bool) {
        let radius = Rules.sealRadius
        if position.x < radius { position.x = radius; velocity.x = max(velocity.x, 0) }
        if position.x > level.length - radius { position.x = level.length - radius; velocity.x = min(velocity.x, 0) }
        if position.y < Level.seabedY + radius { position.y = Level.seabedY + radius; velocity.y = max(velocity.y, 0) }
        if position.y > Level.topY { position.y = Level.topY; velocity.y = min(velocity.y, 0) }
        // Without a dash the seal only peeks out of the water. Speed alone does not tell, a star makes fast too.
        let hasSwing = velocity.y >= Rules.dashSpeed * 0.5 && time < dashUntil + Rules.dashSwing
        if cameFromWater, position.y > Level.surfaceY, !hasSwing {
            position.y = Level.surfaceY
            velocity.y = min(velocity.y, 0)
        }
    }

    // MARK: Collecting

    private mutating func collect(_ events: inout [GameEvent]) {
        for (index, item) in level.collectibles.enumerated()
        where abs(item.position.x - position.x) < Rules.pickupRadius && isAvailable(index) {
            guard item.position.distance(to: position) < Rules.pickupRadius, item.clam?.isOpen(at: time) ?? true
            else { continue }
            collected.insert(index)
            events.append(.collected(item.kind, at: item.position))
            apply(item.kind, index: index, events: &events)
        }
    }

    private mutating func apply(_ kind: CollectibleKind, index: Int, events: inout [GameEvent]) {
        switch kind {
        case .fish:
            score += Rules.fishPoints
            fish += 1
            if fish.isMultiple(of: Rules.fishPerHeart) { heal(&events) }
        case .shell:
            score += Rules.shellPoints
            shells += 1
            if shells.isMultiple(of: Rules.shellsPerLife) {
                lives += 1
                events.append(.extraLife)
            }
        case .heart:
            heal(&events)
        case .shield:
            hasShield = true
        case .star:
            starUntil = time + Rules.starTime
        case .camera:
            hasCamera = true
        case .plankton:
            glowUntil = time + Rules.glowTime
        case .accessory(let accessory):
            find(accessory, events: &events)
        case .gift:
            openGift(index: index, events: &events)
        case .ball:
            hasBall = true
        case .wool(let color):
            wool.insert(color)
        case .pearl:
            score += Rules.pearlPoints
        }
    }

    private mutating func reviveCorals(_ events: inout [GameEvent]) {
        for (index, coral) in level.corals.enumerated()
        where coral.distance(to: position) < Rules.coralRange && revivedCorals.insert(index).inserted {
            score += Rules.coralPoints
            events.append(.coralRevived(index))
            if revivedCorals.count == level.coralGoal { events.append(.reefRevived) }
        }
    }

    private mutating func heal(_ events: inout [GameEvent]) {
        guard hearts < Rules.maxHearts else { return }
        hearts += 1
        events.append(.healed)
    }

    private mutating func find(_ accessory: Accessory, events: inout [GameEvent]) {
        score += Rules.accessoryPoints
        if wardrobe.unlock(accessory) { events.append(.accessoryFound(accessory)) }
    }

    /// Holds a missing accessory, but never one that has its own place in this or another level.
    private mutating func openGift(index: Int, events: inout [GameEvent]) {
        let placed = LevelID.allCases.reduce(level.placedAccessories) { $0.union($1.level.placedAccessories) }
        let missing = Accessory.allCases.filter { !wardrobe.owned.contains($0) && !placed.contains($0) }
        if missing.isEmpty {
            score += Rules.giftPoints
            events.append(.giftBonus)
        } else {
            // Depends on when and where it is opened: a surprise for players, repeatable for tests.
            let surprise = Int(time * 60) + index
            find(missing[surprise % missing.count], events: &events)
        }
    }

    // MARK: Hazards

    private mutating func checkHazards(_ events: inout [GameEvent]) {
        guard !isSafe, !hasStar else { return }
        for hazard in level.hazards where isActive(hazard) {
            let hazardPosition = hazard.position(at: time)
            // Half gone counts as gone: nobody gets hurt by what can hardly be seen.
            guard abs(hazardPosition.x - position.x) < 300, hazard.motion.visibility(at: time) > 0.5 else { continue }
            guard hazard.shape.touches(circleAt: position, radius: Rules.sealRadius, position: hazardPosition)
            else { continue }
            hit(by: hazard, at: hazardPosition, events: &events)
            return
        }
    }

    private mutating func hit(by hazard: Hazard, at hazardPosition: Vec2, events: inout [GameEvent]) {
        safeUntil = time + Rules.safeTimeAfterHit
        if hasShield {
            hasShield = false
            events.append(.shieldPopped)
            return
        }
        hearts -= hazard.kind.damage
        events.append(.hurt(by: hazard.kind))
        if hazard.kind == .net {
            tangledUntil = time + Rules.tangledTime
            velocity = velocity * 0.2
        } else {
            velocity = (position - hazardPosition).normalized * 420
        }
        guard hearts <= 0 else { return }
        hearts = 0
        lives -= 1
        if lives > 0 {
            phase = .resting(until: time + Rules.restTime)
            events.append(.lifeLost)
        } else {
            phase = .gameOver
            events.append(.gameOver)
        }
    }

    private mutating func respawn(_ events: inout [GameEvent]) {
        phase = .playing
        hearts = Rules.maxHearts
        position = checkpoint.map { level.checkpoints[$0] } ?? level.start
        velocity = .zero
        facesRight = true
        wantsToTurnSince = nil
        isGrounded = false
        dashUntil = 0
        tangledUntil = 0
        safeUntil = time + Rules.safeTimeAfterHit
        events.append(.respawned)
    }

    // MARK: Photos and progress

    private mutating func takePhoto(_ events: inout [GameEvent]) {
        guard hasCamera else { return }
        let target = photoTarget
        switch target {
        case .culprit(let culprit):
            caughtCulprits.insert(culprit)
            score += Rules.culpritPoints
        case .friend(let friend):
            photographedFriends.insert(friend)
            score += Rules.friendPoints
        case .nothing:
            break
        }
        events.append(.photo(target))
    }

    /// Close enough to hand something over.
    private func isNear(_ kind: FriendKind) -> Bool {
        phase == .playing && level.friends.contains {
            $0.kind == kind && abs($0.position.x - position.x) < Rules.throwRange
        }
    }

    /// A friend who got everything gives its present, once and only to someone nearby.
    private mutating func receivePresent(from friend: FriendKind, events: inout [GameEvent]) {
        guard let present = friend.present, isNear(friend), happyFriends.insert(friend).inserted else { return }
        find(present, events: &events)
        events.append(.thanked(with: present))
    }

    private mutating func checkProgress(_ events: inout [GameEvent]) {
        if let reached = level.checkpoints.lastIndex(where: { $0.x <= position.x }), reached > checkpoint ?? -1 {
            checkpoint = reached
            events.append(.checkpoint(reached))
        }
        if let current = level.zone(at: position.x), current > zone ?? -1 {
            zone = current
            events.append(.zoneEntered(current))
        }
        if hasBall, isNear(.dog) {
            hasBall = false
            happyFriends.insert(.dog)
            score += Rules.ballPoints
            events.append(.ballReturned)
        }
        if wool.count == WoolColor.allCases.count { receivePresent(from: .puffin, events: &events) }
        if revivedCorals.count >= level.coralGoal { receivePresent(from: .dugong, events: &events) }
        if phase == .playing, position.x >= level.goalX {
            phase = .finished
            events.append(.finished)
        }
    }
}
