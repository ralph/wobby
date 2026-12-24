import SpriteKit
import WobbyCore

/// Shows everything in the level the seal can touch or meet, and keeps it in step with the world.
final class LevelObjects: SKNode {
    private let level: Level
    private var collectibles: [Int: SKNode] = [:]
    private var hazards: [(hazard: Hazard, node: SKNode)] = []
    private var boats: [(boat: Boat, node: SKNode)] = []
    private var friends: [(friend: Friend, node: SKNode)] = []
    private var chasedWhalers: Set<Int> = []
    private var speech: (friend: Int, bubble: SpeechBubble)?
    private var silenced: Set<Int> = []

    init(level: Level) {
        self.level = level
        super.init()
        for (index, item) in level.collectibles.enumerated() {
            let node = Self.node(for: item.kind)
            node.position = CGPoint(item.position)
            node.zPosition = Layer.things + 2
            node.run(.sequence([.wait(forDuration: Double(index % 7) * 0.13), .bob(by: 9, duration: 0.8)]))
            collectibles[index] = node
            addChild(node)
        }
        for hazard in level.hazards {
            let node = Self.node(for: hazard)
            node.position = CGPoint(hazard.origin)
            node.zPosition = Layer.things + 1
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
        case .shell: return glowing(SKSpriteNode(art: "shell", height: 62))
        case .heart: return glowing(SKSpriteNode(art: "heart", height: 62))
        case .star: return glowing(SKSpriteNode(art: "star", height: 84))
        case .camera: return glowing(SKSpriteNode(art: "camera", height: 84))
        case .gift: return glowing(SKSpriteNode(art: "gift", height: 96))
        case .shield: return SKSpriteNode(texture: .bubble, size: CGSize(width: 90, height: 90))
        case .accessory(let accessory):
            let size = SKTexture.art(accessory.iconName).size()
            return glowing(SKSpriteNode(art: accessory.iconName, height: 90 * size.height / max(size.width, size.height)))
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
            let names: [HazardKind: String] = [
                .plasticBag: "plasticBag", .sixPackRing: "sixPackRing", .bottle: "bottle", .crispPacket: "crispPacket",
            ]
            let sprite = SKSpriteNode(art: names[hazard.kind] ?? "plasticBag", height: 104)
            sprite.run(.wobble(by: 0.25, duration: 1.7))
            return sprite
        case .shark:
            let shark = SKSpriteNode(art: "shark", width: 260)
            shark.run(.wobble(by: 0.04, duration: 0.5))
            return shark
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

    private func addBoat(_ boat: Boat) {
        let isWhaler = boat.kind == .whaler
        let node = SKNode()
        let hull = SKSpriteNode(art: isWhaler ? "whaler" : "motorboat", width: isWhaler ? 560 : 300)
        hull.run(.wobble(by: 0.015, duration: 1.5))
        node.addChild(hull)
        node.position = CGPoint(x: boat.x, y: Level.surfaceY + (isWhaler ? 55 : 5))
        node.zPosition = Layer.boats
        boats.append((boat, node))
        addChild(node)
    }

    private func addSolid(_ solid: Solid) {
        let names: [SolidKind: String] = [.floe: "floe", .rock: "rock", .stones: "stones"]
        let sprite = SKSpriteNode(texture: .art(names[solid.kind] ?? "rock"))
        let half = solid.box.half
        sprite.size = CGSize(width: half.x * 2 + 40, height: half.y * 2 + 24)
        sprite.position = CGPoint(solid.box.center)
        sprite.zPosition = Layer.things
        addChild(sprite)
    }

    private func addFriend(_ friend: Friend) {
        let (name, height): (String, CGFloat) = switch friend.kind {
        case .robbie: ("robbie", 210)
        case .tilda: ("tilda", 190)
        case .karlo: ("karlo", 170)
        case .walfried: ("walfried", 330)
        }
        let node = SKNode()
        let sprite = SKSpriteNode(art: name, height: height)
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
            if hazard.kind == .shark {
                node.xScale = abs(node.xScale) * (hazard.motion.movesRight(at: world.time) ? -1 : 1)
            }
        }
        for index in world.collected {
            collectibles.removeValue(forKey: index)?.run(.sequence([
                .group([.scale(by: 1.7, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent(),
            ]))
        }
        for whaler in world.chasedWhalers.subtracting(chasedWhalers) { chaseAway(whaler) }
        chasedWhalers = world.chasedWhalers
        updateSpeech(world)
    }

    private func chaseAway(_ whaler: Int) {
        for (boat, node) in boats where boat.whaler == whaler {
            let flee = SKAction.moveBy(x: -2200, y: 0, duration: 4)
            flee.timingMode = .easeIn
            node.run(.sequence([.moveBy(x: 0, y: 30, duration: 0.12), .moveBy(x: 0, y: -30, duration: 0.12), flee, .removeFromParent()]))
        }
        for (hazard, node) in hazards where hazard.whaler == whaler {
            node.run(.sequence([.fadeOut(withDuration: 0.5), .hide()]))
        }
        for (friend, node) in friends where friend.appearsAfterWhaler == whaler {
            node.position.y -= 160
            let rise = SKAction.moveBy(x: 0, y: 160, duration: 1.4)
            rise.timingMode = .easeOut
            node.run(.group([.fadeIn(withDuration: 0.8), rise]))
        }
    }

    private func updateSpeech(_ world: GameWorld) {
        let seal = world.position
        let nearest = level.friends.indices
            .filter { world.isPresent(level.friends[$0]) && abs(level.friends[$0].position.x - seal.x) < 430 }
            .min { abs(level.friends[$0].position.x - seal.x) < abs(level.friends[$1].position.x - seal.x) }
        guard nearest != speech?.friend else { return }
        speech?.bubble.close()
        speech = nil
        guard let nearest else { return }
        let friend = level.friends[nearest]
        let bubble = SpeechBubble(friend.line)
        let height = friends[nearest].node.calculateAccumulatedFrame().height
        bubble.position = CGPoint(x: friend.position.x, y: friend.position.y + height / 2 + 30)
        bubble.zPosition = Layer.speech
        addChild(bubble)
        speech = (nearest, bubble)
        if silenced.insert(nearest).inserted { Sound.shared.play(friend.kind == .walfried ? .whale : .talk) }
    }
}
