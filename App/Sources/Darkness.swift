import SpriteKit

/// Something that pushes the dark back.
struct Light {
    var position: CGPoint
    var radius: CGFloat
    var strength: CGFloat = 1
}

/// Covers the screen with night and leaves soft holes where lights are.
///
/// One shader draws darkness and all lights at once. SpriteKit's own lights would cost a pass per light.
final class Darkness: SKSpriteNode {
    private static let maximumLights = 12
    private static let night = (red: 0.02, green: 0.04, blue: 0.17)

    private let lights = (0..<maximumLights).map { SKUniform(name: "u_light\($0)", vectorFloat4: .zero) }
    private let strength = SKUniform(name: "u_strength", float: 0)
    private let aspect = SKUniform(name: "u_aspect", float: 1)
    /// Height of the water line. The sky above has its own night colours and is darkened less.
    private let surface = SKUniform(name: "u_surface", float: 1)

    init() {
        super.init(texture: nil, color: .black, size: .zero)
        let holes = lights.map { light in
            let name = light.name
            return "if (\(name).w > 0.0) dark *= 1.0 - \(name).w * (1.0 - smoothstep(\(name).z * 0.3, max(\(name).z, 0.001), "
                + "distance(place, \(name).xy)));"
        }
        let source = """
        void main() {
            vec2 place = v_tex_coord * vec2(u_aspect, 1.0);
            float dark = u_strength;
            \(holes.joined(separator: "\n    "))
            dark *= mix(1.0, 0.3, smoothstep(u_surface - 0.006, u_surface + 0.006, place.y));
            gl_FragColor = vec4(vec3(\(Self.night.red), \(Self.night.green), \(Self.night.blue)) * dark, dark);
        }
        """
        shader = SKShader(source: source, uniforms: lights + [strength, aspect, surface])
        zPosition = Layer.darkness
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    /// All positions are in the level; `center` is what the camera looks at.
    func show(_ all: [Light], strength: Double, center: CGPoint, surfaceY: CGFloat) {
        guard size.height > 0 else { return }
        let height = size.height
        self.strength.floatValue = Float(strength)
        aspect.floatValue = Float(size.width / height)
        surface.floatValue = Float((surfaceY - center.y) / height + 0.5)
        // The lights that matter most are those whose edge is closest to the middle of the screen.
        let nearest = all
            .map { (light: $0, gap: hypot($0.position.x - center.x, $0.position.y - center.y) - $0.radius) }
            .filter { $0.gap < hypot(size.width, height) / 2 }
            .sorted { $0.gap < $1.gap }
        for (index, uniform) in lights.enumerated() {
            guard index < nearest.count else {
                uniform.vectorFloat4Value = .zero
                continue
            }
            let light = nearest[index].light
            uniform.vectorFloat4Value = SIMD4(
                Float((light.position.x - center.x + size.width / 2) / height),
                Float((light.position.y - center.y) / height + 0.5),
                Float(light.radius / height), Float(light.strength)
            )
        }
    }
}
