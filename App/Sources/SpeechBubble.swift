import SpriteKit

final class SpeechBubble: SKNode {
    /// The tail ends just below `position`, or just above it for a bubble that hangs down.
    init(_ text: String, hangsDown: Bool = false) {
        let label = FriendlyLabel(text, size: 27, color: Palette.ink, outline: nil, maxWidth: 380)
        let size = CGSize(width: label.frame.width + 56, height: label.frame.height + 44)
        super.init()
        let box = CGRect(x: -size.width / 2, y: hangsDown ? -size.height : 0, width: size.width, height: size.height)
        let path = CGMutablePath()
        path.addRoundedRect(in: box, cornerWidth: 28, cornerHeight: 28)
        let tail = CGMutablePath()
        let up: CGFloat = hangsDown ? -1 : 1
        tail.addLines(between: [CGPoint(x: -16, y: 2 * up), CGPoint(x: -4, y: -26 * up), CGPoint(x: 18, y: 2 * up)])
        tail.closeSubpath()
        let shape = SKShapeNode(path: path.union(tail))
        shape.fillColor = Palette.cream
        shape.strokeColor = Palette.ink
        shape.lineWidth = 5
        addChild(shape)
        label.position.y = box.midY
        label.zPosition = 1
        addChild(label)
        setScale(0.1)
        run(.sequence([.scale(to: 1.06, duration: 0.15), .scale(to: 1, duration: 0.08)]))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    func close() {
        run(.sequence([.group([.scale(to: 0.1, duration: 0.15), .fadeOut(withDuration: 0.15)]), .removeFromParent()]))
    }
}
