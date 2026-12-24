import SpriteKit

/// A big, friendly button that works with touch, controller and remote.
final class MenuButton: SKNode {
    static let standardSize = CGSize(width: 380, height: 88)

    let size: CGSize
    let action: () -> Void
    private let shape: SKShapeNode
    private let label: SKLabelNode
    private let fontSize: CGFloat

    var title: String {
        didSet { label.setFriendly(title, size: fontSize) }
    }

    var isFocused = false {
        didSet {
            guard isFocused != oldValue else { return }
            shape.strokeColor = isFocused ? .white : Palette.ink
            shape.lineWidth = isFocused ? 8 : 5
            removeAction(forKey: "focus")
            run(.scale(to: isFocused ? 1.07 : 1, duration: 0.12), withKey: "focus")
        }
    }

    init(_ title: String, color: UIColor, size: CGSize = standardSize,
         icon: SKNode? = nil, action: @escaping () -> Void) {
        self.title = title
        self.size = size
        self.action = action
        fontSize = min(36, size.height * 0.42)
        shape = SKShapeNode(rectOf: size, cornerRadius: min(size.height / 2, 34))
        shape.fillColor = color
        shape.strokeColor = Palette.ink
        shape.lineWidth = 5
        label = SKLabelNode(friendly: title, size: fontSize)
        label.zPosition = 2
        super.init()
        addChild(shape)
        addChild(label)
        if let icon {
            icon.zPosition = 1
            addChild(icon)
        }
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    func press() {
        Sound.shared.play(.tap)
        run(.sequence([.scale(to: 0.94, duration: 0.06), .scale(to: isFocused ? 1.07 : 1, duration: 0.08)]))
        action()
    }
}

/// Moves the focus between buttons and presses them.
final class Menu {
    private(set) var buttons: [MenuButton] = []
    private var focused: MenuButton?

    func set(_ buttons: [MenuButton], focus: MenuButton? = nil) {
        focused?.isFocused = false
        self.buttons = buttons
        focused = focus ?? buttons.first
        focused?.isFocused = true
    }

    /// Returns true if something was moved or pressed.
    func handle(_ input: InputReader.Frame) {
        if input.pressed.contains(.right) { move(CGVector(dx: 1, dy: 0)) }
        if input.pressed.contains(.left) { move(CGVector(dx: -1, dy: 0)) }
        if input.pressed.contains(.up) { move(CGVector(dx: 0, dy: 1)) }
        if input.pressed.contains(.down) { move(CGVector(dx: 0, dy: -1)) }
        if input.pressed.contains(.dash) { focused?.press() }
    }

    func touch(at point: CGPoint, in scene: SKScene) {
        guard let button = buttons.first(where: { button in
            guard let parent = button.parent else { return false }
            let local = scene.convert(point, to: parent)
            return abs(local.x - button.position.x) < button.size.width / 2 + 10
                && abs(local.y - button.position.y) < button.size.height / 2 + 10
        }) else { return }
        focus(button)
        button.press()
    }

    private func focus(_ button: MenuButton) {
        focused?.isFocused = false
        focused = button
        button.isFocused = true
    }

    /// Picks the closest button in the given direction; sideways distance counts double.
    private func move(_ direction: CGVector) {
        guard let focused else { return }
        let candidates = buttons.compactMap { button -> (MenuButton, CGFloat)? in
            let dx = button.position.x - focused.position.x
            let dy = button.position.y - focused.position.y
            let along = dx * direction.dx + dy * direction.dy
            let sideways = abs(dx * direction.dy) + abs(dy * direction.dx)
            return along > 5 ? (button, along + sideways * 2) : nil
        }
        guard let target = candidates.min(by: { $0.1 < $1.1 })?.0 else { return }
        focus(target)
        Sound.shared.play(.tap)
    }
}

/// A rounded card behind texts and buttons.
final class Panel: SKShapeNode {
    convenience init(size: CGSize) {
        self.init(rectOf: size, cornerRadius: 44)
        fillColor = Palette.cream
        strokeColor = Palette.ink
        lineWidth = 7
    }
}
