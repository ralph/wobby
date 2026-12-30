import SpriteKit
import WobbyCore

enum Palette {
    static let ink = UIColor(red: 0.09, green: 0.17, blue: 0.33, alpha: 1)
    static let deepWater = UIColor(red: 0.03, green: 0.42, blue: 0.60, alpha: 1)
    static let sky = UIColor(red: 0.72, green: 0.90, blue: 0.98, alpha: 1)
    static let skyTop = UIColor(red: 0.42, green: 0.72, blue: 0.94, alpha: 1)
    /// Late afternoon above the lagoon.
    static let warmHaze = UIColor(red: 1.00, green: 0.91, blue: 0.76, alpha: 1)
    /// A clear summer day in the north.
    static let coolHaze = UIColor(red: 0.90, green: 0.96, blue: 0.97, alpha: 1)
    static let sand = UIColor(red: 0.96, green: 0.76, blue: 0.56, alpha: 1)
    static let cream = UIColor(red: 1.00, green: 0.97, blue: 0.90, alpha: 1)
    static let pink = UIColor(red: 0.98, green: 0.45, blue: 0.58, alpha: 1)
    static let sun = UIColor(red: 1.00, green: 0.80, blue: 0.28, alpha: 1)
    static let night = UIColor(red: 0.05, green: 0.08, blue: 0.25, alpha: 1)
    static let nightLow = UIColor(red: 0.16, green: 0.24, blue: 0.48, alpha: 1)
    static let dusk = UIColor(red: 0.42, green: 0.35, blue: 0.66, alpha: 1)
    static let duskLow = UIColor(red: 1.00, green: 0.66, blue: 0.50, alpha: 1)
    /// Multiplied with the turquoise water in the evening.
    static let duskWater = UIColor(red: 1.00, green: 0.72, blue: 0.82, alpha: 1)
    static let duskWaterLow = UIColor(red: 0.95, green: 0.52, blue: 0.86, alpha: 1)
    /// Multiplied with paintings of daylight scenery to make them nightly.
    static let moonlight = UIColor(red: 0.38, green: 0.46, blue: 0.86, alpha: 1)
    static let glow = UIColor(red: 0.50, green: 1.00, blue: 0.85, alpha: 1)
    static let aurora = UIColor(red: 0.10, green: 0.85, blue: 0.35, alpha: 1)
    static let auroraHigh = UIColor(red: 0.45, green: 0.25, blue: 0.80, alpha: 1)
    static let lamp = UIColor(red: 1.00, green: 0.86, blue: 0.50, alpha: 1)
    static let sea = UIColor(red: 0.10, green: 0.62, blue: 0.72, alpha: 1)
    static let rope = UIColor(red: 0.45, green: 0.34, blue: 0.28, alpha: 1)
}

/// Drawing order from back to front.
enum Layer {
    static let sky: CGFloat = -100
    static let water: CGFloat = -90
    static let distance: CGFloat = -80
    static let boats: CGFloat = -40
    static let seabed: CGFloat = -30
    static let things: CGFloat = 0
    static let companion: CGFloat = 8
    /// Behind the seal, so that a bubble never hides the player.
    static let speech: CGFloat = 14
    static let seal: CGFloat = 20
    static let effects: CGFloat = 40
    static let surface: CGFloat = 50
    /// Covers the whole sea at night.
    static let darkness: CGFloat = 60
    /// What shines by itself and must be seen even in the dark. Leaves room for halos behind it.
    static let shining: CGFloat = 62
    static let hud: CGFloat = 100
    static let menu: CGFloat = 200
}

extension UIColor {
    /// What this colour looks like in light of the other one.
    func multiplied(by other: UIColor) -> UIColor {
        var (red, green, blue, alpha): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        var (otherRed, otherGreen, otherBlue): (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        other.getRed(&otherRed, green: &otherGreen, blue: &otherBlue, alpha: nil)
        return UIColor(red: red * otherRed, green: green * otherGreen, blue: blue * otherBlue, alpha: alpha)
    }
}

extension CGPoint {
    init(_ vector: Vec2) { self.init(x: vector.x, y: vector.y) }
}

extension SKTexture {
    private static var cache: [String: SKTexture] = [:]
    private static var loadedSprites: SKTextureAtlas?
    private static let spriteNames = Set(sprites.textureNames)

    /// Opening the atlas unpacks all of its pictures at once and blocks whoever does it. Normally
    /// `preloadSprites` was faster.
    private static var sprites: SKTextureAtlas {
        if let loadedSprites { return loadedSprites }
        let atlas = SKTextureAtlas(named: "Sprites")
        loadedSprites = atlas
        return atlas
    }

    /// Loads all sprites in the background, so that neither the start of the app nor that of a level stutters.
    static func preloadSprites() {
        guard loadedSprites == nil else { return }
        Task {
            let atlas = await openSprites()
            // Somebody may have needed a sprite in the meantime.
            if loadedSprites == nil { loadedSprites = atlas }
        }
    }

    /// Not `preloadTextureAtlasesNamed`: that one unpacks everything twice and needs 150 MB more for a moment.
    @concurrent private nonisolated static func openSprites() async -> sending SKTextureAtlas {
        SKTextureAtlas(named: "Sprites")
    }

    static func preload(_ names: [String]) {
        SKTexture.preload(names.map(art)) { @Sendable in }
    }

    static func art(_ name: String) -> SKTexture {
        if let texture = cache[name] { return texture }
        guard spriteNames.contains(name) else { return picture(name) }
        let texture = sprites.textureNamed(name)
        cache[name] = texture
        return texture
    }

    /// A big picture that is not one of the sprites and does not have to wait for them.
    static func picture(_ name: String) -> SKTexture {
        if let texture = cache[name] { return texture }
        let texture = SKTexture(imageNamed: name)
        cache[name] = texture
        return texture
    }

    /// Draws a texture once and reuses it afterwards.
    static func drawn(_ name: String, size: CGSize, _ draw: @escaping (CGContext) -> Void) -> SKTexture {
        if let texture = cache[name] { return texture }
        let image = UIGraphicsImageRenderer(size: size).image { draw($0.cgContext) }
        let texture = SKTexture(image: image)
        cache[name] = texture
        return texture
    }

    private static func gradient(from first: UIColor, to last: UIColor) -> CGGradient? {
        CGGradient(colorsSpace: nil, colors: [first.cgColor, last.cgColor] as CFArray, locations: nil)
    }

    /// Fills downwards with a colour that fades out.
    static func fade(_ color: UIColor, from top: CGFloat, to bottom: CGFloat, in context: CGContext) {
        guard let gradient = gradient(from: color, to: color.withAlphaComponent(0)) else { return }
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: top), end: CGPoint(x: 0, y: bottom), options: [])
    }

    static func verticalGradient(_ name: String, from top: UIColor, to bottom: UIColor) -> SKTexture {
        drawn(name, size: CGSize(width: 4, height: 256)) { context in
            guard let gradient = gradient(from: top, to: bottom) else { return }
            context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 256), options: [])
        }
    }

    static var bubble: SKTexture {
        drawn("bubble", size: CGSize(width: 40, height: 40)) { context in
            context.setFillColor(UIColor(white: 1, alpha: 0.22).cgColor)
            context.fillEllipse(in: CGRect(x: 2, y: 2, width: 36, height: 36))
            context.setStrokeColor(UIColor(white: 1, alpha: 0.85).cgColor)
            context.setLineWidth(2.5)
            context.strokeEllipse(in: CGRect(x: 2, y: 2, width: 36, height: 36))
            context.setFillColor(UIColor(white: 1, alpha: 0.95).cgColor)
            context.fillEllipse(in: CGRect(x: 10, y: 9, width: 8, height: 7))
        }
    }

    /// Soft round light, brightest in the middle.
    static var glow: SKTexture {
        drawn("glow", size: CGSize(width: 128, height: 128)) { context in
            guard let gradient = gradient(from: UIColor(white: 1, alpha: 0.9), to: UIColor(white: 1, alpha: 0)) else { return }
            let center = CGPoint(x: 64, y: 64)
            context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: 64, options: [])
        }
    }

    /// Light of a lamp at the top that widens and fades on its way down.
    static var beam: SKTexture {
        drawn("beam", size: CGSize(width: 256, height: 256)) { context in
            context.move(to: CGPoint(x: 112, y: 0))
            context.addLine(to: CGPoint(x: 144, y: 0))
            context.addLine(to: CGPoint(x: 256, y: 256))
            context.addLine(to: CGPoint(x: 0, y: 256))
            context.clip()
            guard let gradient = gradient(from: UIColor(white: 1, alpha: 0.6), to: UIColor(white: 1, alpha: 0)) else { return }
            context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 256), options: [])
        }
    }

    static var coralEgg: SKTexture {
        drawn("coralEgg", size: CGSize(width: 24, height: 24)) { context in
            context.setFillColor(UIColor(red: 1, green: 0.55, blue: 0.68, alpha: 1).cgColor)
            context.fillEllipse(in: CGRect(x: 2, y: 2, width: 20, height: 20))
            context.setFillColor(UIColor(red: 1, green: 0.85, blue: 0.88, alpha: 1).cgColor)
            context.fillEllipse(in: CGRect(x: 6, y: 5, width: 8, height: 7))
        }
    }

    static var sparkle: SKTexture {
        drawn("sparkle", size: CGSize(width: 32, height: 32)) { context in
            context.setFillColor(UIColor.white.cgColor)
            context.move(to: CGPoint(x: 16, y: 0))
            for (x, y, cx, cy) in [(32, 16, 18, 14), (16, 32, 18, 18), (0, 16, 14, 18), (16, 0, 14, 14)] {
                context.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
            }
            context.fillPath()
        }
    }
}

extension SKNode {
    /// The nodes side by side, centred.
    static func row(of nodes: [SKNode], spacing: CGFloat) -> SKNode {
        let row = SKNode()
        for (index, node) in nodes.enumerated() {
            node.position.x = (CGFloat(index) - CGFloat(nodes.count - 1) / 2) * spacing
            row.addChild(node)
        }
        return row
    }
}

extension SKSpriteNode {
    /// Light that is added to whatever lies behind it.
    static func light(_ color: UIColor, texture: SKTexture = .glow, size: CGSize, alpha: CGFloat) -> SKSpriteNode {
        let node = SKSpriteNode(texture: texture, size: size)
        node.color = color
        node.colorBlendFactor = 1
        node.blendMode = .add
        node.alpha = alpha
        return node
    }

    /// Round light.
    static func glow(_ color: UIColor, size: CGFloat, alpha: CGFloat) -> SKSpriteNode {
        light(color, size: CGSize(width: size, height: size), alpha: alpha)
    }

    /// A sprite with the given height or width. With both, it fits inside that box.
    convenience init(art name: String, height: CGFloat = .infinity, width: CGFloat = .infinity) {
        let texture = SKTexture.art(name)
        self.init(texture: texture)
        let natural = texture.size()
        setScale(min(height / natural.height, width / natural.width))
    }

    /// Turns the picture into a pale shadow of itself, for things not earned yet.
    var isSilhouette: Bool {
        get { colorBlendFactor == 1 }
        set {
            color = Palette.ink
            colorBlendFactor = newValue ? 1 : 0
            alpha = newValue ? 0.3 : 1
        }
    }
}

/// Rounded, friendly text with an outline that stays readable on any background.
final class FriendlyLabel: SKLabelNode {
    private let attributes: [NSAttributedString.Key: Any]

    var string: String {
        didSet { if string != oldValue { show() } }
    }

    init(
        _ string: String, size: CGFloat, color: UIColor = .white, outline: UIColor? = Palette.ink,
        maxWidth: CGFloat? = nil
    ) {
        let base = UIFont.systemFont(ofSize: size, weight: outline == nil ? .bold : .black)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        var attributes: [NSAttributedString.Key: Any] = [
            .font: base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base,
            .foregroundColor: color,
            .paragraphStyle: paragraph,
        ]
        if let outline {
            attributes[.strokeColor] = outline
            attributes[.strokeWidth] = -5
        }
        self.attributes = attributes
        self.string = string
        super.init()
        horizontalAlignmentMode = .center
        verticalAlignmentMode = .center
        if let maxWidth {
            numberOfLines = 0
            preferredMaxLayoutWidth = maxWidth
        }
        show()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    private func show() {
        attributedText = NSAttributedString(string: string, attributes: attributes)
    }
}

extension SKAction {
    static func bob(by height: CGFloat, duration: TimeInterval) -> SKAction {
        let up = SKAction.moveBy(x: 0, y: height, duration: duration)
        up.timingMode = .easeInEaseOut
        return .repeatForever(.sequence([up, up.reversed()]))
    }

    static func wobble(by angle: CGFloat, duration: TimeInterval) -> SKAction {
        let left = SKAction.rotate(toAngle: angle, duration: duration)
        let right = SKAction.rotate(toAngle: -angle, duration: duration)
        left.timingMode = .easeInEaseOut
        right.timingMode = .easeInEaseOut
        return .repeatForever(.sequence([left, right]))
    }
}

/// Holds things that never leave their place, and keeps only those near the camera in the scene.
/// Whatever is far away neither moves nor sparkles, which saves work on older devices.
final class NearbyNodes: SKNode {
    private var chunks: [Int: SKNode] = [:]
    private static let chunkWidth = 1500.0
    /// Far enough for half a screen plus half of the widest thing, the current.
    private static let reach = 2400.0

    func add(_ node: SKNode) {
        let index = Int(node.position.x / Self.chunkWidth)
        let chunk = chunks[index] ?? SKNode()
        chunks[index] = chunk
        chunk.addChild(node)
    }

    func follow(cameraX: CGFloat) {
        for (index, chunk) in chunks {
            let start = Double(index) * Self.chunkWidth
            let isNear = cameraX > start - Self.reach && cameraX < start + Self.chunkWidth + Self.reach
            if isNear, chunk.parent == nil { addChild(chunk) }
            if !isNear, chunk.parent != nil { chunk.removeFromParent() }
        }
    }
}

extension SKEmitterNode {
    /// A one-time burst that removes itself.
    static func burst(_ texture: SKTexture, count: Int, color: UIColor? = nil) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = texture
        emitter.numParticlesToEmit = count
        emitter.particleBirthRate = CGFloat(count) * 12
        emitter.particleLifetime = 0.7
        emitter.particleLifetimeRange = 0.4
        emitter.emissionAngleRange = .pi * 2
        emitter.particleSpeed = 220
        emitter.particleSpeedRange = 150
        emitter.particleScale = 0.7
        emitter.particleScaleRange = 0.5
        emitter.particleScaleSpeed = -0.6
        emitter.particleAlphaSpeed = -1.1
        emitter.particleRotationRange = .pi
        if let color {
            emitter.particleColor = color
            emitter.particleColorBlendFactor = 1
        }
        emitter.run(.sequence([.wait(forDuration: 1.6), .removeFromParent()]))
        return emitter
    }

    static func bubbles(rate: CGFloat, speed: CGFloat = 90) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = .bubble
        emitter.particleBirthRate = rate
        emitter.particleLifetime = 1.8
        emitter.particleLifetimeRange = 0.8
        emitter.emissionAngle = .pi / 2
        emitter.emissionAngleRange = 0.7
        emitter.particleSpeed = speed
        emitter.particleSpeedRange = speed * 0.5
        emitter.particleScale = 0.3
        emitter.particleScaleRange = 0.3
        emitter.particleAlpha = 0.8
        emitter.particleAlphaSpeed = -0.4
        return emitter
    }
}
