import SpriteKit
import WobbyCore

/// Shows everything in the level the seal can touch or meet, and keeps it in step with the world.
final class LevelObjects: SKNode {
    private let nearby = NearbyNodes()
    private let level: Level
    private var collectibles: [Int: SKNode] = [:]
    private var hazards: [(hazard: Hazard, node: SKNode)] = []
    private var boats: [(boat: Boat, node: SKNode, beam: SKNode?)] = []
    private var friends: [(friend: Friend, node: SKNode)] = []
    private var speech: (friend: Int, line: String, bubble: SpeechBubble)?
    private var silenced: Set<Int> = []
    /// Dangers that have already been announced.
    private var warned: Set<Int> = []
    private var corals: [CoralNode] = []
    private var clams: [(item: Int, clam: Clam, shell: SKSpriteNode)] = []
    /// Shy, so they hide in their anemone as soon as someone comes close.
    private var clownfish: [(node: SKNode, isHiding: Bool)] = []

    init(level: Level) {
        self.level = level
        super.init()
        addChild(nearby)
        for (index, item) in level.collectibles.enumerated() {
            let node = Self.node(for: item.kind)
            node.position = CGPoint(item.position)
            node.zPosition = item.kind.shines ? Layer.shining : Layer.things + 2
            node.run(.sequence([.wait(forDuration: Double(index % 7) * 0.13), .bob(by: 9, duration: 0.8)]))
            collectibles[index] = node
            nearby.add(node)
            if let clam = item.clam { addClam(clam, for: index, at: item.position) }
        }
        for (index, place) in level.corals.enumerated() { addCoral(index, at: place) }
        for hazard in level.hazards {
            let node = Self.node(for: hazard)
            node.position = CGPoint(hazard.origin)
            node.zPosition = level.isNight ? Layer.shining : Layer.things + 1
            if level.isNight { addRim(to: node, of: hazard) }
            hazards.append((hazard, node))
            addChild(node)
        }
        for boat in level.boats { addBoat(boat) }
        for solid in level.solids { addSolid(solid) }
        for friend in level.friends { addFriend(friend) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    // MARK: Building

    private static func node(for kind: CollectibleKind) -> SKNode {
        switch kind {
        case .fish(.golden): return SKSpriteNode(art: "fishGolden", height: 46)
        case .fish(.striped): return SKSpriteNode(art: "fishStriped", height: 46)
        case .fish(.glowing):
            return wrapped(
                SKSpriteNode(art: "fishStriped", height: 46), light: .glow(Palette.glow, size: 130, alpha: 0.55)
            )
        case .plankton:
            let shine = SKSpriteNode.glow(Palette.glow, size: 260, alpha: 0.6)
            shine.run(.repeatForever(.sequence([.fadeAlpha(to: 0.35, duration: 0.8), .fadeAlpha(to: 0.7, duration: 0.8)])))
            return wrapped(SKSpriteNode(art: "plankton", height: 104), light: shine)
        case .shell: return glowing(SKSpriteNode(art: "shell", height: 62))
        case .heart: return glowing(SKSpriteNode(art: "heart", height: 62))
        case .star: return glowing(SKSpriteNode(art: "star", height: 84))
        case .camera: return glowing(SKSpriteNode(art: "camera", height: 84))
        case .gift: return glowing(SKSpriteNode(art: "gift", height: 96))
        case .shield: return SKSpriteNode(texture: .bubble, size: CGSize(width: 90, height: 90))
        case .accessory(let accessory):
            return glowing(SKSpriteNode(art: accessory.iconName, height: 90, width: 90))
        case .ball: return glowing(SKSpriteNode(art: "ball", height: 72))
        case .wool(let color): return glowing(SKSpriteNode(art: color.artName, height: 84))
        case .pearl: return glowing(SKSpriteNode(art: "pearl", height: 60))
        }
    }

    /// Adds twinkles, so special things catch the eye.
    private static func glowing(_ sprite: SKSpriteNode) -> SKNode {
        let node = wrapped(sprite)
        for index in 0..<3 {
            let twinkle = SKSpriteNode(texture: .sparkle, size: CGSize(width: 26, height: 26))
            twinkle.position = CGPoint(x: [-42, 40, 8][index], y: [18, 30, -40][index])
            twinkle.zPosition = 1
            twinkle.setScale(0)
            twinkle.run(.sequence([
                .wait(forDuration: Double(index) * 0.5),
                .repeatForever(.sequence([
                    .scale(to: 1, duration: 0.25), .scale(to: 0, duration: 0.25), .wait(forDuration: 1),
                ])),
            ]))
            node.addChild(twinkle)
        }
        return node
    }

    private static func node(for hazard: Hazard) -> SKNode {
        switch hazard.kind {
        case .plasticBag, .sixPackRing, .bottle, .crispPacket:
            let sprite = SKSpriteNode(art: hazard.kind.rawValue, height: 104)
            sprite.run(.wobble(by: 0.25, duration: 1.7))
            return sprite
        case .gelato, .coffeeCup:
            let sprite = SKSpriteNode(art: hazard.kind.rawValue, height: 96)
            sprite.run(.wobble(by: 0.35, duration: 1.1))
            return sprite
        case .iceChunk: return SKSpriteNode(art: "iceChunk", height: 130)
        case .shark:
            let shark = SKSpriteNode(art: "shark", width: 260)
            shark.run(.wobble(by: 0.04, duration: 0.5))
            return shark
        case .jellyfish:
            let jelly = SKSpriteNode(art: "jellyfish", height: 150)
            let size = jelly.xScale
            let squeeze = SKAction.scaleX(to: size * 0.88, y: size * 1.08, duration: 0.7)
            let relax = SKAction.scaleX(to: size * 1.06, y: size * 0.95, duration: 0.7)
            [squeeze, relax].forEach { $0.timingMode = .easeInEaseOut }
            jelly.run(.repeatForever(.sequence([squeeze, relax])))
            return wrapped(jelly)
        case .anglerfish:
            let fish = SKSpriteNode(art: "anglerfish", width: 250)
            fish.run(.wobble(by: 0.03, duration: 1.4))
            return wrapped(fish)
        case .hook:
            let node = SKNode()
            let hook = SKSpriteNode(art: "hook", height: 120)
            hook.position.y = 24
            let line = SKSpriteNode(color: UIColor(white: 1, alpha: 0.75), size: CGSize(width: 3, height: 900))
            line.anchorPoint = CGPoint(x: 0.5, y: 0)
            line.position.y = 80
            node.addChild(line)
            node.addChild(hook)
            return node
        case .hammerhead:
            let shark = SKSpriteNode(art: "hammerhead", width: 300)
            shark.run(.wobble(by: 0.05, duration: 0.45))
            let node = wrapped(shark)
            let mark = FriendlyLabel("!", size: 110, color: Palette.sun)
            mark.name = Self.mark
            mark.position.y = 125
            mark.zPosition = 1
            mark.isHidden = true
            node.addChild(mark)
            return node
        case .shipAnchor:
            let node = wrapped(SKSpriteNode(art: "shipAnchor", height: 150))
            let rope = SKSpriteNode(color: Palette.rope, size: CGSize(width: 7, height: 1))
            rope.name = Self.rope
            rope.anchorPoint = CGPoint(x: 0.5, y: 0)
            rope.position.y = 62
            rope.zPosition = -1
            node.addChild(rope)
            return node
        case .net:
            guard case .box(let half) = hazard.shape else { return SKNode() }
            let net = SKSpriteNode(texture: .art("net"), size: CGSize(width: half.x * 2 + 70, height: half.y * 2 + 60))
            net.run(.wobble(by: 0.02, duration: 1.9))
            return net
        case .propeller:
            guard case .circle(let radius) = hazard.shape else { return SKNode() }
            let node = SKNode()
            let wheel = SKSpriteNode(art: "propeller", height: radius * 2.6)
            wheel.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 0.5)))
            // Squeezed, because the propeller is seen almost from the side.
            let perspective = SKNode()
            perspective.xScale = 0.5
            perspective.addChild(wheel)
            node.addChild(perspective)
            let wash = SKEmitterNode.bubbles(rate: 34, speed: 170)
            wash.emissionAngle = 0
            wash.particleScale = 0.45
            wash.position.x = 20
            node.addChild(wash)
            return node
        }
    }

    /// Names of the parts of a hazard that change while it moves.
    private static let mark = "mark", rope = "rope"

    /// Gives room for lights next to a sprite that moves by itself.
    private static func wrapped(_ sprite: SKSpriteNode, light: SKSpriteNode? = nil) -> SKNode {
        let node = SKNode()
        node.addChild(sprite)
        if let light {
            light.zPosition = -1
            node.addChild(light)
        }
        return node
    }

    /// Dangers never hide: at night each of them is surrounded by light.
    private func addRim(to node: SKNode, of hazard: Hazard) {
        let light: SKSpriteNode
        switch hazard.kind {
        case .jellyfish: light = .glow(Palette.glow, size: 330, alpha: 0.55)
        case .anglerfish:
            light = .glow(Palette.lamp, size: 300, alpha: 0.85)
            light.position = Self.lantern
        case .net: return
        default: light = .glow(.white, size: 230, alpha: 0.3)
        }
        // A sprite's own scale would change the light's size.
        light.xScale /= node.xScale
        light.yScale /= node.yScale
        light.zPosition = -1
        node.addChild(light)
    }

    /// Where the lantern of an anglerfish swimming to the left hangs.
    private static let lantern = CGPoint(x: -105, y: 26)

    private func addBoat(_ boat: Boat) {
        // `lift` raises the middle of the picture above the surface, as far as the boat swims.
        let (width, lift): (CGFloat, CGFloat) = switch boat.kind {
        case .motorboat: (300, 5)
        case .whaler: (560, 55)
        case .vaporetto: (560, 65)
        case .tourBoat: (520, 65)
        case .ferry: (900, 120)
        case .speedboat: (330, 40)
        case .fishingBoat: (360, 95)
        case .excursionBoat: (400, 55)
        case .cruiseShip: (1500, 210)
        case .reefBoat: (560, 85)
        }
        let node = SKNode()
        let hull = SKSpriteNode(art: boat.kind.rawValue, width: width)
        hull.run(.wobble(by: 0.015, duration: 1.5))
        node.addChild(hull)
        node.position = CGPoint(x: boat.origin, y: Level.surfaceY + lift)
        node.zPosition = Layer.boats
        var beam: SKSpriteNode?
        if level.isNight {
            let light = SKSpriteNode.light(
                Palette.lamp, texture: .beam, size: CGSize(width: 520, height: 720), alpha: 0.55
            )
            light.anchorPoint = CGPoint(x: 0.5, y: 1)
            light.position.y = boat.kind == .whaler ? -130 : -45
            light.zPosition = Layer.shining - Layer.boats
            node.addChild(light)
            beam = light
        }
        boats.append((boat, node, beam))
        addChild(node)
    }

    private func addSolid(_ solid: Solid) {
        // Already there as part of the ship.
        guard solid.kind != .hull else { return }
        let sprite = SKSpriteNode(texture: .art(solid.kind.rawValue))
        let half = solid.box.half
        sprite.position = CGPoint(solid.box.center)
        switch solid.kind {
        case .floe, .rock, .stones:
            sprite.size = CGSize(width: half.x * 2 + 40, height: half.y * 2 + 24)
        case .pole, .column:
            sprite.setScale((half.y * 2 + 24) / sprite.size.height)
        case .gondola:
            // Bow and gondolier stick out of the part to lie on.
            sprite.setScale(470 / sprite.size.width)
            sprite.position.x += 45
            sprite.position.y += 84
        case .pier:
            sprite.setScale((half.x * 2 + 30) / sprite.size.width)
        case .hull: break
        }
        sprite.zPosition = Layer.things
        addChild(sprite)
    }

    private func addFriend(_ friend: Friend) {
        let height: CGFloat = switch friend.kind {
        case .robbie: 210
        case .tilda: 190
        case .karlo: 170
        case .walfried: 330
        case .dog: 150
        case .puffin: 150
        case .dugong: 230
        case .clownfish: 96
        case .cleanShark: 330
        // Swims along instead of waiting somewhere.
        case .whaleShark: 0
        }
        let node = SKNode()
        let sprite = SKSpriteNode(art: friend.kind.rawValue, height: height)
        sprite.run(friend.kind == .robbie || friend.kind == .karlo ? .wobble(by: 0.05, duration: 0.6) : .bob(by: 16, duration: 1.7))
        node.addChild(sprite)
        if friend.kind == .robbie {
            let ring = SKSpriteNode(art: "flag", height: 170)
            ring.position = CGPoint(x: 120, y: 10)
            ring.zPosition = -1
            node.addChild(ring)
        }
        if friend.kind == .clownfish {
            sprite.position.y = 62
            let anemone = SKSpriteNode(art: "anemone", height: 200)
            anemone.zPosition = 1
            node.addChild(anemone)
            clownfish.append((sprite, false))
        }
        node.position = CGPoint(friend.position)
        node.zPosition = Layer.things - 1
        node.alpha = friend.appearsAfterCulprit == nil ? 1 : 0
        friends.append((friend, node))
        addChild(node)
    }

    private func addCoral(_ index: Int, at place: Vec2) {
        let coral = CoralNode.bleached(index)
        coral.position = CGPoint(x: place.x, y: place.y - 90)
        // In front of the giants that swim along.
        coral.zPosition = Layer.things - 1.5
        corals.append(coral)
        nearby.add(coral)
    }

    private func addClam(_ clam: Clam, for item: Int, at place: Vec2) {
        let shell = SKSpriteNode(art: "clamClosed", width: 210)
        shell.anchorPoint = CGPoint(x: 0.5, y: 0.04)
        shell.position = CGPoint(x: place.x, y: Level.seabedY - 18)
        shell.zPosition = Layer.things
        clams.append((item, clam, shell))
        nearby.add(shell)
    }

    // MARK: Updating

    func update(_ world: GameWorld) {
        // Those of a caught boat fade out for good.
        for (hazard, node) in hazards where world.isActive(hazard) {
            node.position = CGPoint(hazard.position(at: world.time))
            switch hazard.motion {
            case .still, .sway: break
            case .patrol: node.xScale = abs(node.xScale) * -hazard.motion.heading(at: world.time)
            case .cruise: node.xScale = Self.turnScale(of: hazard.motion, at: world.time)
            case .sink, .calve: node.alpha = hazard.motion.visibility(at: world.time)
            case .lunge:
                node.xScale = -hazard.motion.heading(at: world.time)
                let mark = node.childNode(withName: Self.mark)
                mark?.isHidden = !hazard.motion.isWarning(at: world.time)
                mark?.xScale = node.xScale
            case .plunge: node.childNode(withName: Self.rope)?.yScale = max(Level.surfaceY - node.position.y - 70, 1)
            }
        }
        for (boat, node, beam) in boats {
            beam?.zRotation = 0.3 * sin(world.time * 0.7 + boat.origin)
            // Whoever was caught flees and no longer follows the usual route.
            guard !world.hasCaught(boat.culprit) else { continue }
            node.position.x = boat.x(at: world.time)
            node.xScale = Self.turnScale(of: boat.motion, at: world.time)
        }
        warn(world)
        for (item, clam, shell) in clams { show(clam, shell, item: item, at: world.time) }
        hideClownfish(from: world.position)
        for index in world.collected {
            collectibles.removeValue(forKey: index)?.run(.sequence([
                .group([.scale(by: 1.7, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent(),
            ]))
        }
        for (index, node) in collectibles where !world.isAvailable(index) {
            node.removeFromParent()
            collectibles[index] = nil
        }
        updateSpeech(world)
    }

    /// Announces what is about to happen nearby: falling ice, a darting shark or an anchor.
    private func warn(_ world: GameWorld) {
        for (index, entry) in hazards.enumerated() {
            guard entry.hazard.motion.isWarning(at: world.time), world.isActive(entry.hazard) else {
                warned.remove(index)
                continue
            }
            // Whoever comes closer during the warning gets it too.
            guard abs(entry.node.position.x - world.position.x) < 700, warned.insert(index).inserted else { continue }
            switch entry.hazard.kind {
            case .hammerhead: Sound.shared.play(.alert)
            case .shipAnchor:
                Sound.shared.play(.anchor)
                drop(.burst(.bubble, count: 26, color: .white), from: entry.node, pull: -900)
            default:
                Sound.shared.play(.rumble)
                drop(.burst(.sparkle, count: 14, color: .white), from: entry.node, pull: -500)
            }
        }
    }

    private func drop(_ crumbs: SKEmitterNode, from node: SKNode, pull: CGFloat) {
        crumbs.yAcceleration = pull
        crumbs.position = node.position
        crumbs.zPosition = Layer.effects
        addChild(crumbs)
    }

    private func show(_ clam: Clam, _ shell: SKSpriteNode, item: Int, at time: Double) {
        let isOpen = clam.isOpen(at: time)
        collectibles[item]?.isHidden = !isOpen
        let picture = SKTexture.art(isOpen ? "clamOpen" : "clamClosed")
        guard shell.texture !== picture else { return }
        shell.texture = picture
        let scale = shell.xScale
        shell.size = CGSize(width: 210, height: 210 * picture.size().height / picture.size().width)
        shell.xScale = scale
    }

    private func hideClownfish(from seal: Vec2) {
        for (index, entry) in clownfish.enumerated() {
            guard let home = entry.node.parent else { continue }
            let isScared = hypot(home.position.x - seal.x, home.position.y - seal.y) < 330
            guard isScared != entry.isHiding else { continue }
            clownfish[index].isHiding = isScared
            entry.node.removeAllActions()
            let move = SKAction.moveTo(y: isScared ? -10 : 62, duration: isScared ? 0.15 : 0.9)
            move.timingMode = .easeOut
            entry.node.run(.sequence([.wait(forDuration: isScared ? 0 : 0.8), move, .bob(by: 12, duration: 1)]))
        }
    }

    /// Returns where the coral stands, to celebrate there.
    func reviveCoral(_ index: Int) -> CGPoint {
        corals[index].revive()
        return CGPoint(level.corals[index])
    }

    /// Ships are painted pointing to the left. While one turns it looks narrow, but it never vanishes.
    private static func turnScale(of motion: Motion, at time: Double) -> CGFloat {
        let heading = motion.heading(at: time)
        return heading > 0 ? min(-heading, -0.2) : max(-heading, 0.2)
    }

    /// Everything in the level that gives light right now.
    func lights(in world: GameWorld) -> [Light] {
        var lights: [Light] = []
        for (index, item) in level.collectibles.enumerated() where item.kind == .plankton && world.isAvailable(index) {
            lights.append(Light(position: CGPoint(item.position), radius: 190, strength: 0.8))
        }
        for (hazard, node) in hazards {
            switch hazard.kind {
            case .jellyfish: lights.append(Light(position: node.position, radius: 210, strength: 0.8))
            case .anglerfish:
                lights.append(Light(position: convert(Self.lantern, from: node), radius: 320, strength: 0.95))
            default: break
            }
        }
        for (_, node, beam) in boats where node.parent != nil {
            guard let beam else { continue }
            for (distance, radius) in [(60.0, 150.0), (240, 190), (440, 230)] {
                let place = convert(CGPoint(x: 0, y: -distance), from: beam)
                lights.append(Light(position: place, radius: radius, strength: 0.85))
            }
        }
        for (index, entry) in friends.enumerated() where world.isPresent(entry.friend) {
            let isTalking = speech?.friend == index
            lights.append(Light(
                position: CGPoint(x: entry.node.position.x, y: entry.node.position.y + (isTalking ? 120 : 0)),
                radius: isTalking ? 480 : 280
            ))
        }
        lights.append(Light(position: CGPoint(x: level.goalX + 420, y: Level.surfaceY), radius: 900, strength: 0.9))
        return lights
    }

    /// `view` is the part of the level on the screen.
    func follow(_ view: CGRect) {
        nearby.follow(cameraX: view.midX)
        speech?.bubble.stay(in: view)
    }

    /// The ship flees, takes its net and propeller along, and whoever hid from it comes out.
    func chaseAway(_ culprit: Int) {
        for (boat, node, _) in boats where boat.culprit == culprit {
            if boat.kind == .cruiseShip { turnAround(node); continue }
            if boat.kind == .reefBoat { moor(node); continue }
            let flee = SKAction.moveBy(x: node.xScale < 0 ? 2200 : -2200, y: 0, duration: 4)
            flee.timingMode = .easeIn
            node.run(.sequence([.moveBy(x: 0, y: 30, duration: 0.12), .moveBy(x: 0, y: -30, duration: 0.12), flee, .removeFromParent()]))
        }
        for (hazard, node) in hazards where hazard.culprit == culprit {
            if hazard.kind == .shipAnchor {
                let up = SKAction.moveTo(y: Level.surfaceY, duration: 0.8)
                up.timingMode = .easeIn
                node.childNode(withName: Self.rope)?.run(.scaleY(to: 1, duration: 0.8))
                node.run(up)
            }
            node.run(.sequence([.fadeOut(withDuration: 0.5), .removeFromParent()]))
        }
        for (friend, node) in friends where friend.appearsAfterCulprit == culprit {
            node.position.y -= 160
            let rise = SKAction.moveBy(x: 0, y: 160, duration: 1.4)
            rise.timingMode = .easeOut
            node.run(.group([.fadeIn(withDuration: 0.8), rise]))
        }
    }

    /// The crew is ashamed, pulls up the anchor and ties the boat to a buoy instead.
    private func moor(_ boat: SKNode) {
        boat.run(.sequence([.moveBy(x: 0, y: 30, duration: 0.12), .moveBy(x: 0, y: -30, duration: 0.12)]))
        let buoy = SKSpriteNode(art: "buoy", height: 130)
        buoy.position = CGPoint(x: boat.position.x - 350, y: Level.surfaceY - 160)
        buoy.zPosition = Layer.boats + 1
        let rise = SKAction.moveTo(y: Level.surfaceY + 22, duration: 0.7)
        rise.timingMode = .easeOut
        buoy.run(.sequence([rise, .group([.bob(by: 8, duration: 1.1), .wobble(by: 0.12, duration: 1.3)])]))
        addChild(buoy)
    }

    /// The cruise ship is too big for a quick escape. It toots, turns and leaves slowly.
    private func turnAround(_ ship: SKNode) {
        Sound.shared.play(.horn)
        let turn = SKAction.scaleX(to: -1, duration: 1.1)
        turn.timingMode = .easeInEaseOut
        let leave = SKAction.moveBy(x: 3400, y: 0, duration: 7)
        leave.timingMode = .easeIn
        ship.run(.sequence([turn, leave, .removeFromParent()]))
    }

    /// The ball flies from the seal's nose to the dog, who catches it.
    func throwBall(from start: CGPoint) {
        let dogs = friends.filter { $0.friend.kind == .dog }
        guard let catcher = dogs.min(by: {
            abs($0.node.position.x - start.x) < abs($1.node.position.x - start.x)
        }) else { return }
        let end = catcher.node.position
        let path = CGMutablePath()
        path.move(to: start)
        path.addQuadCurve(to: end, control: CGPoint(x: (start.x + end.x) / 2, y: max(start.y, end.y) + 160))
        let ball = SKSpriteNode(art: "ball", height: 50)
        ball.position = start
        ball.zPosition = Layer.effects
        addChild(ball)
        ball.run(.sequence([
            .follow(path, asOffset: false, orientToPath: false, duration: 0.5),
            .run { dogs.forEach { Self.makeHappy($0.node) } },
            .removeFromParent(),
        ]))
    }

    private static func makeHappy(_ dog: SKNode) {
        dog.removeAllChildren()
        let sprite = SKSpriteNode(art: "dogHappy", height: 170)
        sprite.position.y = 10
        sprite.run(.bob(by: 14, duration: 0.25))
        dog.addChild(sprite)
    }

    private func updateSpeech(_ world: GameWorld) {
        func distance(_ index: Int) -> Double { abs(friends[index].friend.position.x - world.position.x) }
        let nearest = friends.indices
            .filter { world.isPresent(friends[$0].friend) && distance($0) < 430 }
            .min { distance($0) < distance($1) }
        let line = nearest.map { world.line(of: friends[$0].friend) }
        guard nearest != speech?.friend || line != speech?.line else { return }
        speech?.bubble.close()
        speech = nil
        guard let nearest, let line else { return }
        let (friend, node) = friends[nearest]
        // Above the water there is no room for a bubble, so it hangs down from there.
        let isAboveWater = friend.position.y > Level.surfaceY
        let height = node.calculateAccumulatedFrame().height
        let place = CGPoint(
            x: friend.position.x, y: isAboveWater ? Level.surfaceY - 110 : friend.position.y + height / 2 + 30
        )
        let bubble = SpeechBubble(line, at: place, hangsDown: isAboveWater)
        bubble.zPosition = Layer.speech
        addChild(bubble)
        speech = (nearest, line, bubble)
        guard silenced.insert(nearest).inserted else { return }
        switch friend.kind {
        case .walfried: Sound.shared.play(.whale)
        case .dog: Sound.shared.play(.bark)
        case .robbie, .tilda, .karlo, .puffin, .dugong, .clownfish, .cleanShark, .whaleShark: Sound.shared.play(.talk)
        }
    }
}

extension WoolColor {
    var artName: String { "wool" + rawValue.capitalized }

    var displayName: String {
        switch self {
        case .red: "Rote"
        case .white: "Weiße"
        case .blue: "Blaue"
        }
    }
}

extension CollectibleKind {
    /// True for things that can be seen in the dark. Other treasures have to be discovered.
    fileprivate var shines: Bool {
        switch self {
        case .fish(.glowing), .plankton, .star, .camera: true
        default: false
        }
    }
}
