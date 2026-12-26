import SpriteKit
import WobbyCore

/// Base of all scenes. Keeps a comfortable logical size on every screen, from iPhone to TV.
class GameScene: SKScene {
    let game: GameContext
    /// Buttons of the scene, operated by touch, controller or remote.
    let menu = Menu()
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

    // MARK: What a scene can change

    /// True if no button may trigger anything of the system, for example during play.
    var ownsAllButtons: Bool { false }
    /// True if the menu button of the Apple TV remote should lead out of the app.
    var menuButtonLeavesApp: Bool { false }
    func appWillResignActive() {}
    /// Another device of the player has brought something new.
    func progressArrived() {}

    /// Shows the same screen again with the new progress. The focus stays on its button.
    func refresh(as scene: GameScene) {
        scene.menu.startIndex = menu.focusedIndex
        game.present(scene)
    }

    // MARK: Size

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

    /// The scale at which a background picture covers the whole screen.
    func coveringScale(for art: SKTexture) -> CGFloat {
        max(size.width / art.size().width, size.height / art.size().height)
    }

    /// Positions everything that depends on the screen size.
    func layout() {}

    // MARK: Running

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

    /// Not for the Apple TV remote: its touches always start in the middle of the screen and would press
    /// whatever lies there. The remote is read as a controller instead.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        #if os(iOS)
        game.input.screenWasTouched()
        touches.first.map { menu.touch(at: $0.location(in: self), in: self) }
        #endif
    }
}
