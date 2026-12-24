import SpriteKit
import WobbyCore

/// Everything that is only there to look nice: sky, water, sea floor, plants and light.
final class SceneryNode: SKNode {
    private let level: Level
    /// Layers that follow the camera partly, which creates depth.
    private var parallax: [(node: SKNode, factor: CGFloat, tileWidth: CGFloat)] = []
    private let backdrop = SKNode()
    private let nearby = NearbyNodes()

    private static let plants = ["kelp", "seaweed", "coralPink", "coralTube", "coralBrain", "coralFan"]

    init(level: Level) {
        self.level = level
        super.init()
        addChild(backdrop)
        addChild(nearby)
        addBackdrop()
        addDistantWater()
        addClouds()
        addSeabed()
        addPlants()
        addSurface()
        addCurrents()
        addParty()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    /// Moves the layers. Repeating layers jump by whole tiles so they never end.
    func follow(cameraX: CGFloat) {
        backdrop.position.x = cameraX
        nearby.follow(cameraX: cameraX)
        for layer in parallax {
            let shift = cameraX * layer.factor
            let tilesPassed = ((cameraX - shift) / layer.tileWidth).rounded(.down)
            layer.node.position.x = shift + tilesPassed * layer.tileWidth
        }
    }

    private func addBackdrop() {
        let surface = Level.surfaceY
        let sky = SKSpriteNode(texture: .verticalGradient("sky", from: Palette.skyTop, to: Palette.sky))
        sky.size = CGSize(width: 6000, height: 520)
        sky.anchorPoint = CGPoint(x: 0.5, y: 0)
        sky.position.y = surface
        let highSky = SKSpriteNode(color: Palette.skyTop, size: CGSize(width: 6000, height: 2000))
        highSky.anchorPoint = CGPoint(x: 0.5, y: 0)
        highSky.position.y = surface + 519
        let deepSand = SKSpriteNode(color: Palette.sand, size: CGSize(width: 6000, height: 2000))
        deepSand.anchorPoint = CGPoint(x: 0.5, y: 1)
        deepSand.position.y = -55
        for node in [sky, highSky, deepSand] {
            node.zPosition = Layer.sky
            backdrop.addChild(node)
        }
    }

    /// Lays mirrored pairs of the texture side by side, so that every seam matches.
    private func addTiles(_ name: String, height: CGFloat, bottom: CGFloat, factor: CGFloat, z: CGFloat) {
        let texture = SKTexture.art(name)
        let width = texture.size().width * height / texture.size().height
        let strip = SKNode()
        for index in -4..<6 {
            let tile = SKSpriteNode(texture: texture, size: CGSize(width: width + 1, height: height))
            tile.anchorPoint = CGPoint(x: 0.5, y: 0)
            tile.position = CGPoint(x: (CGFloat(index) + 0.5) * width, y: bottom)
            if !index.isMultiple(of: 2) { tile.xScale = -1 }
            strip.addChild(tile)
        }
        strip.zPosition = z
        addChild(strip)
        parallax.append((strip, factor, width * 2))
    }

    private func addDistantWater() {
        addTiles("bg_far", height: Level.surfaceY + 40, bottom: -40, factor: 0.7, z: Layer.water)
    }

    private func addSeabed() {
        addTiles("seabed", height: 260, bottom: -80, factor: 0, z: Layer.seabed)
    }

    private func addClouds() {
        let sky = SKNode()
        let width: CGFloat = 2600
        for repeatIndex in -1...2 {
            for index in 0..<4 {
                let cloud = SKSpriteNode(art: "cloud\(index)", height: [110, 130, 90, 120][index])
                cloud.position = CGPoint(
                    x: CGFloat(repeatIndex) * width + CGFloat(index) * 650,
                    y: Level.surfaceY + [250, 330, 200, 290][index]
                )
                cloud.alpha = 0.95
                sky.addChild(cloud)
            }
        }
        sky.zPosition = Layer.sky + 1
        addChild(sky)
        parallax.append((sky, 0.85, width))
    }

    private func addPlants() {
        // A fixed seed: the sea floor looks the same every time.
        var random = SeededRandom(seed: 7)
        var x = 120.0
        while x < level.length {
            let name = Self.plants[Int.random(in: 0..<Self.plants.count, using: &random)]
            let isKelpForest = level.zone(at: x).map { level.zones[$0].isKelpForest } ?? false
            let art = isKelpForest && Bool.random(using: &random) ? "kelp" : name
            let height = Double.random(in: art == "kelp" ? 200...360 : 90...170, using: &random)
            let plant = SKSpriteNode(art: art, height: height)
            plant.anchorPoint = CGPoint(x: 0.5, y: 0.04)
            plant.position = CGPoint(x: x, y: Level.seabedY - Double.random(in: 15...60, using: &random))
            plant.zPosition = Layer.seabed + 1
            if Bool.random(using: &random) { plant.xScale *= -1 }
            if art == "kelp" || art == "seaweed" {
                plant.run(.sequence([
                    .wait(forDuration: Double.random(in: 0...2, using: &random)),
                    .wobble(by: 0.05, duration: Double.random(in: 1.8...2.8, using: &random)),
                ]))
            }
            nearby.add(plant)
            x += Double.random(in: isKelpForest ? 90...200 : 170...380, using: &random)
        }
    }

    private func addSurface() {
        let width: CGFloat = 480
        let foam = SKTexture.drawn("foam", size: CGSize(width: width, height: 60)) { context in
            func wave(_ offset: CGFloat, _ height: CGFloat) -> CGMutablePath {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: 0, y: offset))
                for x in stride(from: CGFloat(0), through: width, by: 4) {
                    path.addLine(to: CGPoint(x: x, y: offset + sin(x / width * 4 * .pi) * height))
                }
                return path
            }
            let water = wave(18, 7)
            water.addLine(to: CGPoint(x: width, y: 60))
            water.addLine(to: CGPoint(x: 0, y: 60))
            context.addPath(water)
            context.setFillColor(UIColor(red: 0.55, green: 0.93, blue: 0.92, alpha: 0.35).cgColor)
            context.fillPath()
            context.setLineCap(.round)
            context.addPath(wave(18, 7))
            context.setStrokeColor(UIColor.white.cgColor)
            context.setLineWidth(9)
            context.strokePath()
            context.addPath(wave(36, 5))
            context.setStrokeColor(UIColor(white: 1, alpha: 0.4).cgColor)
            context.setLineWidth(4)
            context.strokePath()
        }
        let strip = SKNode()
        for index in -8..<10 {
            let tile = SKSpriteNode(texture: foam, size: CGSize(width: width + 0.5, height: 60))
            tile.position.x = (CGFloat(index) + 0.5) * width
            strip.addChild(tile)
        }
        let drift = SKAction.moveBy(x: -width, y: 0, duration: 7)
        strip.run(.repeatForever(.sequence([drift, .moveBy(x: width, y: 0, duration: 0)])))
        let holder = SKNode()
        holder.position.y = Level.surfaceY - 10
        holder.zPosition = Layer.surface
        holder.run(.bob(by: 6, duration: 1.6))
        holder.addChild(strip)
        addChild(holder)
        parallax.append((holder, 0, width))
    }

    private func addCurrents() {
        for current in level.currents {
            let streaks = SKEmitterNode()
            streaks.particleTexture = .bubble
            streaks.particleBirthRate = current.box.half.x / 20
            streaks.particleLifetime = 2.4
            streaks.particlePositionRange = CGVector(dx: current.box.half.x * 2, dy: current.box.half.y * 2)
            streaks.particleSpeed = 620
            streaks.particleSpeedRange = 200
            streaks.particleScale = 0.35
            streaks.particleScaleRange = 0.25
            streaks.particleAlpha = 0.7
            streaks.particleAlphaSpeed = -0.28
            streaks.position = CGPoint(current.box.center)
            streaks.zPosition = Layer.things - 1
            streaks.advanceSimulationTime(2.4)
            nearby.add(streaks)
            for index in 0..<Int(current.box.half.x * 2 / 420) {
                let ring = SKSpriteNode(art: "lifeRing", height: 210)
                ring.xScale *= 0.42
                ring.alpha = 0.9
                ring.position = CGPoint(
                    x: current.box.center.x - current.box.half.x + 210 + Double(index) * 420,
                    y: current.box.center.y + (index.isMultiple(of: 2) ? 150 : -150)
                )
                ring.zPosition = Layer.things - 2
                ring.run(.bob(by: 16, duration: 1.2))
                nearby.add(ring)
            }
        }
    }

    private func addParty() {
        let party = SKSpriteNode(art: "party", width: 760)
        party.position = CGPoint(x: level.goalX + 420, y: Level.surfaceY + 145)
        party.zPosition = Layer.things - 3
        addChild(party)
    }
}

/// Small repeatable random number generator (SplitMix64).
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
