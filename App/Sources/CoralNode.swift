import SpriteKit

/// A coral that is bleached until a seal swims by.
final class CoralNode: SKSpriteNode {
    /// How bleached it is: 1 is white as chalk, 0 shows the painting as it is.
    private static let pale = "a_pale"
    private static let bleach: SKShader = {
        let shader = SKShader(source: """
        void main() {
            vec4 color = texture2D(u_texture, v_tex_coord);
            float grey = dot(color.rgb, vec3(0.3, 0.55, 0.15)) / max(color.a, 0.01);
            float chalk = 0.36 + 0.6 * smoothstep(0.12, 0.62, grey);
            gl_FragColor = vec4(mix(color.rgb, vec3(chalk * color.a), a_pale), color.a) * v_color_mix.a;
        }
        """)
        shader.attributes = [SKAttribute(name: pale, type: .float)]
        return shader
    }()

    static func bleached(_ index: Int) -> CoralNode {
        // Steps that never put the same coral twice in a row.
        let texture = SKTexture.art("reefCoral\(index * 3 % 8)")
        let coral = CoralNode(texture: texture)
        coral.setScale(min(185 / texture.size().height, 230 / texture.size().width))
        coral.anchorPoint = CGPoint(x: 0.5, y: 0.06)
        coral.shader = bleach
        coral.setValue(SKAttributeValue(float: 1), forAttribute: pale)
        return coral
    }

    /// Plop! The colours come back, and from now on the coral sways a little.
    func revive() {
        let duration = 0.45
        let colour = SKAction.customAction(withDuration: duration) { node, time in
            let share = Float(1 - time / duration)
            (node as? SKSpriteNode)?.setValue(SKAttributeValue(float: share), forAttribute: Self.pale)
        }
        let (width, height) = (xScale, yScale)
        let plop = SKAction.sequence([
            .scaleX(to: width * 1.22, y: height * 0.8, duration: 0.09),
            .scaleX(to: width * 0.88, y: height * 1.24, duration: 0.13),
            .scaleX(to: width, y: height, duration: 0.2),
        ])
        run(.sequence([
            .group([colour, plop]),
            .run { [weak self] in self?.shader = nil },
            .wobble(by: 0.025, duration: 1.6),
        ]))
    }
}
