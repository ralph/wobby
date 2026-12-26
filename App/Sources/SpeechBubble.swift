import SpriteKit

final class SpeechBubble: SKNode {
    /// The bubble without its tail, relative to `position`.
    private let box: CGRect
    /// Where the bubble belongs. It only leaves this place to stay on the screen.
    private let home: CGPoint

    /// The tail ends just below `place`, or just above it for a bubble that hangs down.
    init(_ text: String, at place: CGPoint, hangsDown: Bool) {
        let label = FriendlyLabel(text, size: 27, color: Palette.ink, outline: nil, maxWidth: 380)
        let size = CGSize(width: label.frame.width + 56, height: label.frame.height + 44)
        box = CGRect(x: -size.width / 2, y: hangsDown ? -size.height : 0, width: size.width, height: size.height)
        home = place
        super.init()
        position = place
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

    /// Friends on the sea floor can be heard near the surface too, and the other way round.
    func stay(in view: CGRect) {
        let room = view.insetBy(dx: 30, dy: 30)
        position = CGPoint(
            x: max(min(home.x, room.maxX - box.maxX), room.minX - box.minX),
            y: max(min(home.y, room.maxY - box.maxY), room.minY - box.minY)
        )
    }

    func close() {
        run(.sequence([.group([.scale(to: 0.1, duration: 0.15), .fadeOut(withDuration: 0.15)]), .removeFromParent()]))
    }
}
