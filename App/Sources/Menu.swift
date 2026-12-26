import SpriteKit

/// A big, friendly button that works with touch, controller and remote.
final class MenuButton: SKNode {
    static let standardSize = CGSize(width: 380, height: 88)

    let size: CGSize
    let action: () -> Void
    private let shape: SKShapeNode
    private let label: FriendlyLabel

    var title: String {
        didSet {
            label.string = title
            accessibilityLabel = title
        }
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
        shape = SKShapeNode(rectOf: size, cornerRadius: min(size.height / 2, 34))
        shape.fillColor = color
        shape.strokeColor = Palette.ink
        shape.lineWidth = 5
        label = FriendlyLabel(title, size: min(36, size.height * 0.42))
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
    private var buttons: [MenuButton] = []
    private var focused: MenuButton?
    /// Takes the place of the focus given to `set`, if there is such a button.
    var startIndex: Int?
    var focusedIndex: Int? { buttons.firstIndex { $0 === focused } }

    func set(_ buttons: [MenuButton], focus first: MenuButton? = nil) {
        focused?.isFocused = false
        self.buttons = buttons
        let start = startIndex.flatMap { buttons.indices.contains($0) ? buttons[$0] : nil }
        startIndex = nil
        focused = start ?? first ?? buttons.first
        focused?.isFocused = true
    }

    func handle(_ input: InputReader.Frame) {
        // One step at a time, even if two directions are pressed at once.
        if input.pressed.contains(.right) {
            move(CGVector(dx: 1, dy: 0))
        } else if input.pressed.contains(.left) {
            move(CGVector(dx: -1, dy: 0))
        } else if input.pressed.contains(.up) {
            move(CGVector(dx: 0, dy: 1))
        } else if input.pressed.contains(.down) {
            move(CGVector(dx: 0, dy: -1))
        }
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

    /// Where the button is in the scene. Buttons may sit in different groups.
    private static func place(of button: MenuButton) -> CGPoint {
        guard let parent = button.parent, let scene = button.scene else { return button.position }
        return parent.convert(button.position, to: scene)
    }

    /// Picks the closest button in the given direction; sideways distance counts double.
    private func move(_ direction: CGVector) {
        guard let focused else { return }
        let origin = Self.place(of: focused)
        let candidates = buttons.compactMap { button -> (MenuButton, CGFloat)? in
            let place = Self.place(of: button)
            let dx = place.x - origin.x
            let dy = place.y - origin.y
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
