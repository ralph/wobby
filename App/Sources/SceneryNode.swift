import SpriteKit
import WobbyCore

/// Everything that is only there to look nice: sky, water, sea floor, plants and light.
final class SceneryNode: SKNode {
    private let level: Level
    /// Layers that follow the camera partly, which creates depth.
    private var parallax: [(node: SKNode, factor: CGFloat, tileWidth: CGFloat)] = []
    private let backdrop = SKNode()
    private let nearby = NearbyNodes()
    /// Only at night: the last daylight and, near the goal, the northern lights.
    private var sunset: SKNode?
    private var aurora: SKNode?

    private static let plants = ["kelp", "seaweed", "coralPink", "coralTube", "coralBrain", "coralFan"]
    private static let venetianPlants = [
        "seagrass", "sponges", "seagrass", "seaweed", "amphora", "ruin", "lion", "anemonePot", "lostMask", "arch",
    ]

    init(level: Level) {
        self.level = level
        super.init()
        addChild(backdrop)
        addChild(nearby)
        addBackdrop()
        addDistantWater()
        addClouds()
        if level.place == .venice { addSkyline() }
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
        show(sunset, alpha: 1 - min(max((cameraX - 1200) / 2600, 0), 1))
        show(aurora, alpha: min(max((cameraX - level.goalX + 3200) / 1600, 0), 1))
        for layer in parallax {
            let shift = cameraX * layer.factor
            let tilesPassed = ((cameraX - shift) / layer.tileWidth).rounded(.down)
            layer.node.position.x = shift + tilesPassed * layer.tileWidth
        }
    }

    /// Takes an invisible part of the sky out of the scene, so that it costs nothing.
    private func show(_ sky: SKNode?, alpha: CGFloat) {
        guard let sky else { return }
        sky.alpha = alpha
        if alpha > 0, sky.parent == nil { backdrop.addChild(sky) }
        if alpha <= 0, sky.parent != nil { sky.removeFromParent() }
    }

    private func addBackdrop() {
        let sky = if level.isNight {
            addSky("skyNight", from: Palette.night, to: Palette.nightLow)
        } else if level.place == .venice {
            addSky("skyVenice", from: Palette.skyTop, to: Palette.warmHaze)
        } else {
            addSky("sky", from: Palette.skyTop, to: Palette.sky)
        }
        if level.isNight { addNightSky(behind: sky) }
        let deepSand = SKSpriteNode(color: Palette.sand, size: CGSize(width: 6000, height: 2000))
        deepSand.anchorPoint = CGPoint(x: 0.5, y: 1)
        deepSand.position.y = -55
        deepSand.zPosition = Layer.sky
        backdrop.addChild(deepSand)
        if level.isNight { deepSand.color = deepSand.color.multiplied(by: Palette.moonlight) }
    }

    /// Adds a sky that goes on in its upper colour as far as anyone can jump.
    private func addSky(_ name: String, from top: UIColor, to bottom: UIColor) -> SKNode {
        let sky = SKNode()
        let low = SKSpriteNode(texture: .verticalGradient(name, from: top, to: bottom))
        low.size = CGSize(width: 6000, height: 520)
        low.anchorPoint = CGPoint(x: 0.5, y: 0)
        let high = SKSpriteNode(color: top, size: CGSize(width: 6000, height: 2000))
        high.anchorPoint = CGPoint(x: 0.5, y: 0)
        high.position.y = 519
        [low, high].forEach(sky.addChild)
        sky.position.y = Level.surfaceY
        sky.zPosition = Layer.sky
        backdrop.addChild(sky)
        return sky
    }

    /// Stars, moon and northern lights, and in front of them the sunset, which fades on the way.
    private func addNightSky(behind sky: SKNode) {
        var random = SeededRandom(seed: 3)
        for _ in 0..<70 {
            let size = CGFloat.random(in: 5...15, using: &random)
            let star = SKSpriteNode(texture: .sparkle, size: CGSize(width: size, height: size))
            star.position = CGPoint(
                x: .random(in: -1100...1100, using: &random), y: .random(in: 70...800, using: &random)
            )
            let dim = SKAction.fadeAlpha(to: 0.25, duration: .random(in: 0.8...2.2, using: &random))
            star.run(.repeatForever(.sequence([dim, .fadeAlpha(to: 1, duration: 0.9)])))
            star.zPosition = 0.1
            sky.addChild(star)
        }
        let moon = SKSpriteNode(art: "moon", height: 150)
        moon.position = CGPoint(x: 330, y: 290)
        moon.zPosition = 0.3
        let shine = SKSpriteNode.glow(Palette.lamp, size: 420, alpha: 0.35)
        shine.position = moon.position
        shine.zPosition = 0.2
        [shine, moon].forEach(sky.addChild)

        let aurora = SKNode()
        // Two waving curtains made of narrow, tall lights. The lower one is visible even while swimming.
        for (color, height) in [(Palette.aurora, 190.0), (Palette.auroraHigh, 400)] {
            for step in 0..<22 {
                let size = CGSize(width: 240, height: .random(in: 300...460, using: &random))
                let ray = SKSpriteNode.light(color, size: size, alpha: 0.5)
                ray.position = CGPoint(x: Double(step) * 94 - 1000, y: height + sin(Double(step) * 0.65 + height) * 55)
                ray.run(.sequence([
                    .wait(forDuration: Double(step) * 0.25), .bob(by: 42, duration: 2.6),
                ]))
                aurora.addChild(ray)
            }
        }
        aurora.position.y = Level.surfaceY
        aurora.zPosition = Layer.sky + 0.4
        self.aurora = aurora
        let sunset = addSky("skyDusk", from: Palette.dusk, to: Palette.duskLow)
        sunset.zPosition = Layer.sky + 0.6
        self.sunset = sunset
    }

    /// Lays pairs of tiles side by side. Without a second picture the first one is mirrored, so that every seam
    /// matches.
    private func addTiles(
        _ name: String, _ second: String? = nil, height: CGFloat, bottom: CGFloat, factor: CGFloat, z: CGFloat
    ) {
        let texture = SKTexture.art(name)
        let width = texture.size().width * height / texture.size().height
        let strip = SKNode()
        for index in -4..<6 {
            let isSecond = !index.isMultiple(of: 2)
            let picture = isSecond ? second.map(SKTexture.art) ?? texture : texture
            let tile = SKSpriteNode(texture: picture, size: CGSize(width: width + 1, height: height))
            tile.anchorPoint = CGPoint(x: 0.5, y: 0)
            tile.position = CGPoint(x: (CGFloat(index) + 0.5) * width, y: bottom)
            if isSecond, second == nil { tile.xScale = -1 }
            moonlit(tile)
            strip.addChild(tile)
        }
        strip.zPosition = z
        addChild(strip)
        parallax.append((strip, factor, width * 2))
    }

    /// Paintings show daylight. At night they need cooler colours, or every lamp would look like the sun.
    private func moonlit(_ sprite: SKSpriteNode) {
        guard level.isNight else { return }
        sprite.color = Palette.moonlight
        sprite.colorBlendFactor = 1
    }

    private func addDistantWater() {
        let picture = level.place == .venice ? "bg_lagoon" : "bg_far"
        addTiles(picture, height: Level.surfaceY + 40, bottom: -40, factor: 0.7, z: Layer.water)
    }

    /// Venice on the horizon. It is far away and passes slowly.
    private func addSkyline() {
        addTiles(
            "skylineA", "skylineB", height: 440, bottom: Level.surfaceY - 14, factor: 0.8, z: Layer.sky + 1.5
        )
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
                cloud.alpha = level.isNight ? 0.5 : 0.95
                moonlit(cloud)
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
        let plants = level.place == .venice ? Self.venetianPlants : Self.plants
        while x < level.length {
            let name = plants[Int.random(in: 0..<plants.count, using: &random)]
            let isKelpForest = level.zone(at: x).map { level.zones[$0].isKelpForest } ?? false
            let art = isKelpForest && Bool.random(using: &random) ? "kelp" : name
            let height = Double.random(in: art == "kelp" ? 200...360 : 90...170, using: &random)
            let plant = SKSpriteNode(art: art, height: height)
            plant.anchorPoint = CGPoint(x: 0.5, y: 0.04)
            plant.position = CGPoint(x: x, y: Level.seabedY - Double.random(in: 15...60, using: &random))
            plant.zPosition = Layer.seabed + 1
            moonlit(plant)
            if Bool.random(using: &random) { plant.xScale *= -1 }
            if ["kelp", "seaweed", "seagrass"].contains(art) {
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
        let picture = level.place == .venice ? "islandVenice" : level.isNight ? "lanternParty" : "party"
        let party = SKSpriteNode(art: picture, width: 760)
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
