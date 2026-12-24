import SpriteKit
import WobbyCore

enum Palette {
    static let ink = UIColor(red: 0.09, green: 0.17, blue: 0.33, alpha: 1)
    static let deepWater = UIColor(red: 0.03, green: 0.42, blue: 0.60, alpha: 1)
    static let sky = UIColor(red: 0.72, green: 0.90, blue: 0.98, alpha: 1)
    static let skyTop = UIColor(red: 0.42, green: 0.72, blue: 0.94, alpha: 1)
    static let sand = UIColor(red: 0.96, green: 0.76, blue: 0.56, alpha: 1)
    static let cream = UIColor(red: 1.00, green: 0.97, blue: 0.90, alpha: 1)
    static let pink = UIColor(red: 0.98, green: 0.45, blue: 0.58, alpha: 1)
    static let sun = UIColor(red: 1.00, green: 0.80, blue: 0.28, alpha: 1)
    static let sea = UIColor(red: 0.10, green: 0.62, blue: 0.72, alpha: 1)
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
    static let hud: CGFloat = 100
    static let menu: CGFloat = 200
}

extension CGPoint {
    init(_ vector: Vec2) { self.init(x: vector.x, y: vector.y) }
}

extension SKTexture {
    private static var cache: [String: SKTexture] = [:]

    static func art(_ name: String) -> SKTexture {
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

    static func verticalGradient(_ name: String, from top: UIColor, to bottom: UIColor) -> SKTexture {
        drawn(name, size: CGSize(width: 4, height: 256)) { context in
            let colors = [top.cgColor, bottom.cgColor] as CFArray
            guard let gradient = CGGradient(colorsSpace: nil, colors: colors, locations: nil) else { return }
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

extension SKSpriteNode {
    /// A sprite scaled to the given height, or to the given width.
    convenience init(art name: String, height: CGFloat? = nil, width: CGFloat? = nil) {
        let texture = SKTexture.art(name)
        self.init(texture: texture)
        let natural = texture.size()
        if let height { setScale(height / natural.height) } else if let width { setScale(width / natural.width) }
    }
}

extension SKLabelNode {
    /// Rounded, friendly text with an outline that stays readable on any background.
    convenience init(
        friendly text: String, size: CGFloat, color: UIColor = .white, outline: UIColor? = Palette.ink,
        maxWidth: CGFloat? = nil
    ) {
        self.init()
        setFriendly(text, size: size, color: color, outline: outline)
        horizontalAlignmentMode = .center
        verticalAlignmentMode = .center
        if let maxWidth {
            numberOfLines = 0
            preferredMaxLayoutWidth = maxWidth
        }
    }

    func setFriendly(_ text: String, size: CGFloat, color: UIColor = .white, outline: UIColor? = Palette.ink) {
        let base = UIFont.systemFont(ofSize: size, weight: outline == nil ? .bold : .black)
        let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: color, .paragraphStyle: paragraph,
        ]
        if let outline {
            attributes[.strokeColor] = outline
            attributes[.strokeWidth] = -5
        }
        attributedText = NSAttributedString(string: text, attributes: attributes)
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

extension SKEmitterNode {
    /// A one-time burst that removes itself.
    static func burst(_ texture: SKTexture, count: Int, color: UIColor? = nil, speed: CGFloat = 220) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = texture
        emitter.numParticlesToEmit = count
        emitter.particleBirthRate = CGFloat(count) * 12
        emitter.particleLifetime = 0.7
        emitter.particleLifetimeRange = 0.4
        emitter.emissionAngleRange = .pi * 2
        emitter.particleSpeed = speed
        emitter.particleSpeedRange = speed * 0.7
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
