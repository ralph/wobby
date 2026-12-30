import SpriteKit

/// A coral that is bleached until a seal swims by.
final class CoralNode: SKNode {
    /// Lies on top of the colourful painting.
    private let pale: SKSpriteNode

    init(index: Int) {
        // Steps that never put the same coral twice in a row.
        let name = "reefCoral\(index * 3 % 8)"
        let sprites = [name, name + "_pale"].map { SKSpriteNode(art: $0, height: 185, width: 230) }
        pale = sprites[1]
        super.init()
        for sprite in sprites {
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0.06)
            addChild(sprite)
        }
        pale.zPosition = 0.1
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    /// Plop! The colours come back, and from now on the coral sways a little.
    func revive() {
        pale.run(.sequence([.fadeOut(withDuration: 0.45), .removeFromParent()]))
        run(.sequence([
            .scaleX(to: 1.22, y: 0.8, duration: 0.09),
            .scaleX(to: 0.88, y: 1.24, duration: 0.13),
            .scale(to: 1, duration: 0.2),
            .wobble(by: 0.025, duration: 1.6),
        ]))
    }
}
