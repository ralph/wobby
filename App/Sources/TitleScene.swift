import SpriteKit
import WobbyCore

final class TitleScene: GameScene {
    private let background = SKSpriteNode(art: "title")
    private let logo = SKNode()
    private let subtitle = SKLabelNode(friendly: "und das Fest auf der Eisinsel", size: 34, color: Palette.cream)
    private let bestScore = SKLabelNode(friendly: "", size: 26, color: Palette.cream)
    private let bubbles = SKEmitterNode.bubbles(rate: 5, speed: 130)
    private let menu = Menu()

    private lazy var playButton: MenuButton = MenuButton("Losschwimmen!", color: Palette.pink) { [unowned self] in
        game.present(LevelScene(game: game))
    }
    private lazy var sealButton: MenuButton = MenuButton(sealTitle, color: Palette.sea) { [unowned self] in
        game.progress.seal = game.progress.seal.friend
        sealButton.title = sealTitle
    }
    private lazy var wardrobeButton: MenuButton = MenuButton("Umkleide", color: Palette.sun) { [unowned self] in
        game.present(WardrobeScene(game: game))
    }
    private lazy var soundButton: MenuButton = MenuButton(soundTitle, color: Palette.deepWater) { [unowned self] in
        game.progress.isSoundOn.toggle()
        Sound.shared.isOn = game.progress.isSoundOn
        soundButton.title = soundTitle
    }

    private var sealTitle: String { "Du bist: " + game.progress.seal.displayName }
    private var soundTitle: String { game.progress.isSoundOn ? "Ton: an" : "Ton: aus" }

    override func didMove(to view: SKView) {
        background.zPosition = Layer.sky
        addChild(background)
        bubbles.zPosition = Layer.distance
        addChild(bubbles)
        buildLogo()
        addChild(subtitle)
        if game.progress.bestScore > 0 {
            bestScore.setFriendly("Rekord: \(game.progress.bestScore)", size: 26, color: Palette.cream)
        }
        addChild(bestScore)
        let buttons = [playButton, sealButton, wardrobeButton, soundButton]
        buttons.forEach(addChild)
        menu.set(buttons)
        super.didMove(to: view)
    }

    private func buildLogo() {
        let colors = [Palette.sun, Palette.pink, .white, Palette.sun, Palette.pink]
        var x: CGFloat = 0
        for (index, letter) in "Wobby".enumerated() {
            let label = SKLabelNode(friendly: String(letter), size: 170, color: colors[index])
            label.position.x = x + label.frame.width / 2
            x += label.frame.width - 4
            label.run(.sequence([
                .wait(forDuration: Double(index) * 0.18),
                .group([.bob(by: 14, duration: 1.1), .wobble(by: 0.06, duration: 1.4)]),
            ]))
            logo.addChild(label)
        }
        for label in logo.children { label.position.x -= x / 2 }
        addChild(logo)
    }

    override func layout() {
        let art = SKTexture.art("title").size()
        let scale = max(size.width / art.width, size.height / art.height)
        background.setScale(scale)
        // The seals sit right of the middle: on narrow screens the picture slides so that both stay visible.
        let spare = (art.width * scale - size.width) / 2
        background.position.x = -min(art.width * scale * 0.12, spare)
        let left = safeFrame.minX + 230
        let top = safeFrame.maxY
        logo.position = CGPoint(x: safeFrame.minX + 330, y: top - 110)
        subtitle.position = CGPoint(x: logo.position.x, y: top - 225)
        for (index, button) in [playButton, sealButton, wardrobeButton, soundButton].enumerated() {
            button.position = CGPoint(x: left, y: top - 325 - CGFloat(index) * 104)
        }
        bestScore.position = CGPoint(x: safeFrame.maxX - 130, y: top - 30)
        bubbles.position = CGPoint(x: 0, y: -size.height / 2)
        bubbles.particlePositionRange = CGVector(dx: size.width, dy: 0)
        bubbles.particleLifetime = 6
    }

    override func update(deltaTime: TimeInterval, input: InputReader.Frame) {
        menu.handle(input)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.first.map { menu.touch(at: $0.location(in: self), in: self) }
    }
}
