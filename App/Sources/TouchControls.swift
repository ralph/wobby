import SpriteKit
import WobbyCore

/// A joystick that appears wherever the left thumb lands, and two buttons for the right thumb.
final class TouchControls: SKNode {
    private let input: InputReader
    private let base = SKShapeNode(circleOfRadius: 84)
    private let knob = SKShapeNode(circleOfRadius: 38)
    private let dashButton = TouchControls.round(radius: 66, color: Palette.pink)
    private let photoButton = TouchControls.round(radius: 52, color: Palette.sun)
    private var stickTouch: UITouch?
    private var stickOrigin = CGPoint.zero
    private var restingPlace = CGPoint.zero

    init(input: InputReader) {
        self.input = input
        super.init()
        base.fillColor = UIColor(white: 1, alpha: 0.16)
        base.strokeColor = UIColor(white: 1, alpha: 0.55)
        base.lineWidth = 4
        knob.fillColor = UIColor(white: 1, alpha: 0.6)
        knob.strokeColor = .clear
        knob.zPosition = 1
        let swoosh = SKSpriteNode(art: "star", height: 74)
        swoosh.zPosition = 1
        dashButton.addChild(swoosh)
        let camera = SKSpriteNode(art: "camera", height: 58)
        camera.zPosition = 1
        photoButton.addChild(camera)
        photoButton.isHidden = true
        [base, knob, dashButton, photoButton].forEach(addChild)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    private static func round(radius: CGFloat, color: UIColor) -> SKShapeNode {
        let node = SKShapeNode(circleOfRadius: radius)
        node.fillColor = color.withAlphaComponent(0.75)
        node.strokeColor = Palette.ink
        node.lineWidth = 5
        return node
    }

    func layout(in frame: CGRect) {
        restingPlace = CGPoint(x: frame.minX + 130, y: frame.minY + 125)
        dashButton.position = CGPoint(x: frame.maxX - 90, y: frame.minY + 95)
        photoButton.position = CGPoint(x: frame.maxX - 215, y: frame.minY + 175)
        if stickTouch == nil { releaseStick() }
    }

    /// The camera button appears once the camera is found and pulses when there is something to photograph.
    func setCamera(isAvailable: Bool, isUseful: Bool) {
        photoButton.isHidden = !isAvailable
        guard isUseful != (photoButton.action(forKey: "pulse") != nil) else { return }
        if isUseful {
            photoButton.run(.repeatForever(.sequence([
                .scale(to: 1.18, duration: 0.25), .scale(to: 1, duration: 0.25),
            ])), withKey: "pulse")
        } else {
            photoButton.removeAction(forKey: "pulse")
            photoButton.setScale(1)
        }
    }

    func began(_ touch: UITouch) {
        let point = touch.location(in: self)
        if hypot(point.x - dashButton.position.x, point.y - dashButton.position.y) < 88 {
            press(dashButton, .dash)
        } else if !photoButton.isHidden,
                  hypot(point.x - photoButton.position.x, point.y - photoButton.position.y) < 70 {
            press(photoButton, .photo)
        } else if stickTouch == nil, point.x < 60 {
            stickTouch = touch
            stickOrigin = point
            base.position = point
            knob.position = point
            base.alpha = 1
        }
    }

    func moved(_ touch: UITouch) {
        guard touch == stickTouch else { return }
        let point = touch.location(in: self)
        let offset = Vec2(point.x - stickOrigin.x, point.y - stickOrigin.y).limited(to: 84)
        knob.position = CGPoint(x: stickOrigin.x + offset.x, y: stickOrigin.y + offset.y)
        // Full speed at three quarters of the way, nothing within the first few points.
        input.touchMove = offset.length < 10 ? .zero : (offset * (1 / 63)).limited(to: 1)
    }

    func ended(_ touch: UITouch) {
        if touch == stickTouch { releaseStick() }
    }

    func releaseStick() {
        stickTouch = nil
        input.touchMove = .zero
        base.position = restingPlace
        knob.position = restingPlace
        base.alpha = 0.6
    }

    private func press(_ button: SKNode, _ meaning: Button) {
        input.touch(meaning)
        button.run(.sequence([.scale(to: 0.85, duration: 0.05), .scale(to: 1, duration: 0.1)]))
    }
}
