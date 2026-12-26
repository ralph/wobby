import GameController
import SpriteKit

/// Hosts the SpriteKit view, passes key and remote presses on and switches between scenes.
final class GameViewController: GCEventViewController {
    private let game = GameContext()
    private var skView: SKView { view as! SKView }
    private var scene: GameScene? { skView.scene as? GameScene }

    override func loadView() {
        let view = SKView()
        view.ignoresSiblingOrder = true
        #if os(iOS)
        view.isMultipleTouchEnabled = true
        #endif
        view.preferredFramesPerSecond = 60
        self.view = view
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        game.present = { [weak self] scene in self?.show(scene) }
        game.progressArrived = { [weak self] in self?.scene?.progressArrived() }
        UIApplication.shared.isIdleTimerDisabled = true
        Sound.shared.isOn = game.progress.isSoundOn
        LaunchOptions.firstScene(for: game).map(show)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        scene?.fit(to: view.bounds.size, safeArea: view.safeAreaInsets)
    }

    func appWillResignActive() { scene?.appWillResignActive() }

    private func show(_ scene: GameScene) {
        scene.fit(to: view.bounds.size, safeArea: view.safeAreaInsets)
        // During play every button belongs to the game. In menus the system may use them,
        // which lets the menu button leave the app from the title screen on Apple TV.
        controllerUserInteractionEnabled = !scene.ownsAllButtons
        skView.presentScene(scene, transition: .crossFade(withDuration: skView.scene == nil ? 0 : 0.5))
    }

    // MARK: Presses

    /// Presses the system knows about. It must hear of their end as well.
    private var forwarded: Set<UIPress> = []

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        let handled = game.input.pressesBegan(presses)
        let leavesApp = scene?.menuButtonLeavesApp == true && presses.contains { InputReader.button(for: $0) == .pause }
        guard !handled || leavesApp else { return }
        forwarded.formUnion(presses)
        super.pressesBegan(presses, with: event)
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        game.input.pressesEnded(presses)
        let known = forwarded.intersection(presses)
        forwarded.subtract(known)
        if !known.isEmpty { super.pressesEnded(known, with: event) }
    }

    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        game.input.pressesEnded(presses)
        let known = forwarded.intersection(presses)
        forwarded.subtract(known)
        if !known.isEmpty { super.pressesCancelled(known, with: event) }
    }

    override var canBecomeFirstResponder: Bool { true }

    #if os(iOS)
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    #endif
}
