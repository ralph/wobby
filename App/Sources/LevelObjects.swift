import SpriteKit
import WobbyCore

/// Shows everything in the level the seal can touch or meet, and keeps it in step with the world.
final class LevelObjects: SKNode {
    private let nearby = NearbyNodes()
    private let level: Level
    private var collectibles: [Int: SKNode] = [:]
    private var hazards: [(hazard: Hazard, node: SKNode)] = []
    private var boats: [(boat: Boat, node: SKNode)] = []
    private var friends: [(friend: Friend, node: SKNode)] = []
    private var speech: (friend: Int, bubble: SpeechBubble)?
    private var silenced: Set<Int> = []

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
        }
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
            let node = SKNode()
            node.addChild(SKSpriteNode.glow(Palette.glow, size: 130, alpha: 0.55))
            let fish = SKSpriteNode(art: "fishStriped", height: 46)
            fish.zPosition = 1
            node.addChild(fish)
            return node
        case .plankton:
            let node = SKNode()
            let shine = SKSpriteNode.glow(Palette.glow, size: 260, alpha: 0.6)
            shine.run(.repeatForever(.sequence([.fadeAlpha(to: 0.35, duration: 0.8), .fadeAlpha(to: 0.7, duration: 0.8)])))
            node.addChild(shine)
            let plankton = SKSpriteNode(art: "plankton", height: 104)
            plankton.zPosition = 1
            node.addChild(plankton)
            return node
        case .shell: return glowing(SKSpriteNode(art: "shell", height: 62))
        case .heart: return glowing(SKSpriteNode(art: "heart", height: 62))
        case .star: return glowing(SKSpriteNode(art: "star", height: 84))
        case .camera: return glowing(SKSpriteNode(art: "camera", height: 84))
        case .gift: return glowing(SKSpriteNode(art: "gift", height: 96))
        case .shield: return SKSpriteNode(texture: .bubble, size: CGSize(width: 90, height: 90))
        case .accessory(let accessory):
            return glowing(SKSpriteNode(art: accessory.iconName, height: 90, width: 90))
        }
    }

    /// Adds twinkles, so special things catch the eye.
    private static func glowing(_ sprite: SKSpriteNode) -> SKNode {
        let node = SKNode()
        node.addChild(sprite)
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
        case .net:
            guard case .box(let half) = hazard.shape else { return SKNode() }
            let net = SKSpriteNode(texture: .art("net"), size: CGSize(width: half.x * 2 + 70, height: half.y * 2 + 60))
            net.run(.wobble(by: 0.02, duration: 1.9))
            return net
        case .propeller:
            let node = SKNode()
            let wheel = SKSpriteNode(art: "propeller", height: 104)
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

    /// Gives room for lights next to a sprite that moves by itself.
    private static func wrapped(_ sprite: SKSpriteNode) -> SKNode {
        let node = SKNode()
        node.addChild(sprite)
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
        let isWhaler = boat.whaler != nil
        let node = SKNode()
        let hull = SKSpriteNode(art: isWhaler ? "whaler" : "motorboat", width: isWhaler ? 560 : 300)
        hull.run(.wobble(by: 0.015, duration: 1.5))
        node.addChild(hull)
        node.position = CGPoint(x: boat.x, y: Level.surfaceY + (isWhaler ? 55 : 5))
        node.zPosition = Layer.boats
        if level.isNight {
            let beam = SKSpriteNode(texture: .beam, size: CGSize(width: 520, height: 720))
            beam.name = "beam"
            beam.anchorPoint = CGPoint(x: 0.5, y: 1)
            beam.color = Palette.lamp
            beam.colorBlendFactor = 1
            beam.blendMode = .add
            beam.alpha = 0.55
            beam.position.y = isWhaler ? -130 : -45
            beam.zPosition = Layer.shining - Layer.boats
            node.addChild(beam)
        }
        boats.append((boat, node))
        addChild(node)
    }

    private func addSolid(_ solid: Solid) {
        let sprite = SKSpriteNode(texture: .art(solid.kind.rawValue))
        let half = solid.box.half
        sprite.size = CGSize(width: half.x * 2 + 40, height: half.y * 2 + 24)
        sprite.position = CGPoint(solid.box.center)
        sprite.zPosition = Layer.things
        addChild(sprite)
    }

    private func addFriend(_ friend: Friend) {
        let height: CGFloat = switch friend.kind {
        case .robbie: 210
        case .tilda: 190
        case .karlo: 170
        case .walfried: 330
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
        node.position = CGPoint(friend.position)
        node.zPosition = Layer.things - 1
        node.alpha = friend.appearsAfterWhaler == nil ? 1 : 0
        friends.append((friend, node))
        addChild(node)
    }

    // MARK: Updating

    func update(_ world: GameWorld) {
        for (hazard, node) in hazards {
            node.position = CGPoint(hazard.position(at: world.time))
            if hazard.kind == .shark || hazard.kind == .anglerfish {
                node.xScale = abs(node.xScale) * (hazard.motion.movesRight(at: world.time) ? -1 : 1)
            }
        }
        for index in world.collected {
            collectibles.removeValue(forKey: index)?.run(.sequence([
                .group([.scale(by: 1.7, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent(),
            ]))
        }
        for (index, node) in collectibles where !world.isAvailable(index) {
            node.removeFromParent()
            collectibles[index] = nil
        }
        for (boat, node) in boats {
            node.childNode(withName: "beam")?.zRotation = 0.3 * sin(world.time * 0.7 + boat.x)
        }
        updateSpeech(world)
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
                let place = CGPoint(x: node.position.x + Self.lantern.x * node.xScale, y: node.position.y + Self.lantern.y)
                lights.append(Light(position: place, radius: 320, strength: 0.95))
            default: break
            }
        }
        for (_, node) in boats where node.parent != nil {
            guard let beam = node.childNode(withName: "beam") else { continue }
            for (distance, radius) in [(60.0, 150.0), (240, 190), (440, 230)] {
                lights.append(Light(
                    position: CGPoint(
                        x: node.position.x + sin(beam.zRotation) * distance,
                        y: node.position.y + beam.position.y - cos(beam.zRotation) * distance
                    ),
                    radius: radius, strength: 0.85
                ))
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

    func follow(cameraX: CGFloat) { nearby.follow(cameraX: cameraX) }

    /// The ship flees, takes its net and propeller along, and whoever hid from it comes out.
    func chaseAway(_ whaler: Int) {
        for (boat, node) in boats where boat.whaler == whaler {
            let flee = SKAction.moveBy(x: -2200, y: 0, duration: 4)
            flee.timingMode = .easeIn
            node.run(.sequence([.moveBy(x: 0, y: 30, duration: 0.12), .moveBy(x: 0, y: -30, duration: 0.12), flee, .removeFromParent()]))
        }
        for (hazard, node) in hazards where hazard.whaler == whaler {
            node.run(.sequence([.fadeOut(withDuration: 0.5), .removeFromParent()]))
        }
        for (friend, node) in friends where friend.appearsAfterWhaler == whaler {
            node.position.y -= 160
            let rise = SKAction.moveBy(x: 0, y: 160, duration: 1.4)
            rise.timingMode = .easeOut
            node.run(.group([.fadeIn(withDuration: 0.8), rise]))
        }
    }

    private func updateSpeech(_ world: GameWorld) {
        func distance(_ index: Int) -> Double { abs(friends[index].friend.position.x - world.position.x) }
        let nearest = friends.indices
            .filter { world.isPresent(friends[$0].friend) && distance($0) < 430 }
            .min { distance($0) < distance($1) }
        guard nearest != speech?.friend else { return }
        speech?.bubble.close()
        speech = nil
        guard let nearest else { return }
        let (friend, node) = friends[nearest]
        let bubble = SpeechBubble(friend.line)
        let height = node.calculateAccumulatedFrame().height
        bubble.position = CGPoint(x: friend.position.x, y: friend.position.y + height / 2 + 30)
        bubble.zPosition = Layer.speech
        addChild(bubble)
        speech = (nearest, bubble)
        if silenced.insert(nearest).inserted { Sound.shared.play(friend.kind == .walfried ? .whale : .talk) }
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
