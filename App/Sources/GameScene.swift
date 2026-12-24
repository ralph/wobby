import SpriteKit
import WobbyCore

/// Base of all scenes. Keeps a comfortable logical size on every screen, from iPhone to TV.
class GameScene: SKScene {
    let game: GameContext
    /// The visible area without notch, rounded corners and TV overscan, relative to the screen centre.
    private(set) var safeFrame = CGRect.zero
    private var lastUpdate: TimeInterval?

    static let minimumSize = CGSize(width: 1200, height: 768)

    init(game: GameContext) {
        self.game = game
        super.init(size: Self.minimumSize)
        scaleMode = .fill
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = Palette.deepWater
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Scenes are created in code") }

    /// Chooses the scene size so that it fills `viewSize` without distortion.
    func fit(to viewSize: CGSize, safeArea: UIEdgeInsets) {
        guard viewSize.width > 0, viewSize.height > 0 else { return }
        let scale = min(viewSize.width / Self.minimumSize.width, viewSize.height / Self.minimumSize.height)
        let newSize = CGSize(width: viewSize.width / scale, height: viewSize.height / scale)
        let newSafeFrame = CGRect(origin: CGPoint(x: -newSize.width / 2, y: -newSize.height / 2), size: newSize)
            .inset(by: UIEdgeInsets(
                top: safeArea.bottom / scale, left: safeArea.left / scale,
                bottom: safeArea.top / scale, right: safeArea.right / scale
            ))
            .insetBy(dx: 24, dy: 20)
        guard newSize != size || newSafeFrame != safeFrame else { return }
        size = newSize
        safeFrame = newSafeFrame
        layout()
    }

    /// Positions everything that depends on the screen size.
    func layout() {}

    /// Called once per frame with the time since the last one.
    func update(deltaTime: TimeInterval, input: InputReader.Frame) {}

    override func didMove(to view: SKView) {
        game.input.reset()
        layout()
    }

    override func update(_ currentTime: TimeInterval) {
        let deltaTime = min(currentTime - (lastUpdate ?? currentTime), 1.0 / 20)
        lastUpdate = currentTime
        update(deltaTime: deltaTime, input: game.input.nextFrame())
    }
}
