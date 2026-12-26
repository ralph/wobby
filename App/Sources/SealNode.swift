import SpriteKit
import WobbyCore

/// A seal that swims: one painting per mood, bent like a wave, plus the accessories she wears.
final class SealNode: SKNode {
    enum Mood: String { case normal = "", happy = "_happy", ouch = "_ouch" }

    let seal: SealCharacter
    private let body: SKSpriteNode
    private var accessories: [(node: SKSpriteNode, fit: AccessoryFit)] = []
    private var ball: SKSpriteNode?
    private var swimPhase = 0.0
    private var mood = Mood.normal
    private var moodUntil = 0.0
    private var clock = 0.0

    private static let columns = 10
    private static let sourcePositions: [SIMD2<Float>] = [Float(0), 1].flatMap { y in
        (0...columns).map { SIMD2(Float($0) / Float(columns), y) }
    }

    init(seal: SealCharacter, width: CGFloat = 230) {
        self.seal = seal
        body = SKSpriteNode(art: seal.rawValue, width: width)
        super.init()
        body.subdivisionLevels = 2
        addChild(body)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    func wear(_ outfit: Set<Accessory>) {
        accessories.forEach { $0.node.removeFromParent() }
        accessories = outfit.map { accessory in
            let fit = AccessoryFit.of(accessory, on: seal)
            let node = SKSpriteNode(art: accessory.artName, width: fit.width * body.size.width)
            node.zPosition = accessory.slot.layer
            node.subdivisionLevels = body.subdivisionLevels
            addChild(node)
            return (node, fit)
        }
        bend(by: 0)
    }

    /// Seals balance a ball on the nose, of course.
    var hasBall: Bool {
        get { ball != nil }
        set {
            guard newValue != hasBall else { return }
            ball?.removeFromParent()
            ball = newValue ? SKSpriteNode(art: "ball", width: AccessoryFit.ball.width * body.size.width) : nil
            guard let ball else { return }
            ball.zPosition = 5
            addChild(ball)
        }
    }

    /// Where the ball is right now, or the seal herself if she has none.
    func ballPosition(in node: SKNode) -> CGPoint { node.convert(ball?.position ?? .zero, from: self) }

    func show(_ mood: Mood, for seconds: TimeInterval) {
        moodUntil = clock + seconds
        setMood(mood)
    }

    /// Advances the swimming motion. `effort` is 0 when resting and 1 at full speed.
    func swim(deltaTime: TimeInterval, effort: Double) {
        clock += deltaTime
        if mood != .normal, clock > moodUntil { setMood(.normal) }
        swimPhase += deltaTime * (2.5 + 9 * effort)
        bend(by: 0.035 + 0.05 * min(effort, 1.4))
    }

    private func setMood(_ mood: Mood) {
        guard mood != self.mood else { return }
        self.mood = mood
        body.texture = .art(seal.rawValue + mood.rawValue)
    }

    /// How far the body is moved up at `x` (0 is the tail, 1 the nose), as a share of its height.
    private func lift(at x: Double, strength: Double) -> Double {
        // Something on the nose may reach a little beyond it.
        let looseness = pow(max(1 - x, 0), 1.6) + 0.12
        return strength * 2.2 * looseness * sin(swimPhase + x * 3.4)
    }

    /// Moves each column of a picture up by a share of the picture's height.
    private static func warp(_ lift: (Double) -> Double) -> SKWarpGeometryGrid {
        SKWarpGeometryGrid(
            columns: columns, rows: 1, sourcePositions: sourcePositions,
            destinationPositions: sourcePositions.map { SIMD2($0.x, $0.y + Float(lift(Double($0.x)))) }
        )
    }

    private func bend(by strength: Double) {
        let size = body.size
        body.warpGeometry = Self.warp { self.lift(at: $0, strength: strength) }
        for (node, fit) in accessories + (ball.map { [($0, .ball)] } ?? []) {
            let x = Double(fit.x)
            let center = lift(at: x, strength: strength)
            node.position = CGPoint(x: (fit.x - 0.5) * size.width, y: (fit.y - 0.5 + center) * size.height)
            if fit.hugsBody {
                node.warpGeometry = Self.warp { share in
                    let along = x + (share - 0.5) * Double(fit.width)
                    return (self.lift(at: along, strength: strength) - center) * size.height / node.size.height
                }
                continue
            }
            let slope = (lift(at: x + 0.05, strength: strength) - lift(at: x - 0.05, strength: strength)) * 10
            node.zRotation = fit.angle + atan(slope * size.height / size.width)
        }
    }
}

extension Slot {
    /// Glasses and hats lie on top of scarves and necklaces.
    fileprivate var layer: CGFloat {
        switch self {
        case .body: 0.5
        case .waist, .flipper: 1
        case .back: 1.5
        case .neck: 2
        case .eyes: 3
        case .head: 4
        }
    }
}
