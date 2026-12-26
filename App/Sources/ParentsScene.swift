import SpriteKit

/// What parents want to know: that the game collects nothing, and where the privacy policy is.
final class ParentsScene: GameScene {
    private static let privacyPolicy = "wobby.saltybytes.de/datenschutz"

    private let water = SKSpriteNode(texture: .art("bg_far"))
    private let heading = FriendlyLabel("Für Eltern", size: 60, color: Palette.sun)
    private let panel = Panel(size: CGSize(width: 960, height: 340))
    private let text = FriendlyLabel(
        """
        Wobby sammelt keine Daten.
        Es gibt keine Werbung, keine Käufe und kein Konto.
        Der Spielstand bleibt auf deinen Geräten und in iCloud.

        Datenschutzerklärung:
        \(privacyPolicy)
        """,
        size: 32, color: Palette.ink, outline: nil, maxWidth: 860
    )

    private lazy var backButton: MenuButton = MenuButton("Zurück", color: Palette.deepWater) { [unowned self] in goBack() }
    #if os(iOS)
    private lazy var websiteButton: MenuButton = MenuButton("Seite öffnen", color: Palette.sea) {
        guard let url = URL(string: "https://\(Self.privacyPolicy)/") else { return }
        UIApplication.shared.open(url)
    }
    private lazy var buttons = [backButton, websiteButton]
    #else
    private lazy var buttons = [backButton]
    #endif

    override func didMove(to view: SKView) {
        water.zPosition = Layer.sky
        text.zPosition = 1
        addChild(water)
        addChild(heading)
        addChild(panel)
        addChild(text)
        buttons.forEach(addChild)
        menu.set(buttons)
        super.didMove(to: view)
    }

    private func goBack() { game.present(TitleScene(game: game)) }

    override func layout() {
        water.setScale(coveringScale(for: .art("bg_far")))
        heading.position.y = 270
        panel.position.y = 40
        text.position.y = 40
        for (index, button) in buttons.enumerated() {
            button.position = CGPoint(x: (CGFloat(index) - CGFloat(buttons.count - 1) / 2) * 430, y: -210)
        }
    }

    override func update(deltaTime: TimeInterval, input: InputReader.Frame) {
        if input.pressed.contains(.pause) { return goBack() }
        menu.handle(input)
    }
}
