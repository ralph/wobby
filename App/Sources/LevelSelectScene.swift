import SpriteKit
import WobbyCore

/// Choose where to swim. A level opens once the one before is finished.
final class LevelSelectScene: GameScene {
    private let water = SKSpriteNode(texture: .art("bg_far"))
    private let heading = FriendlyLabel("Wohin schwimmen wir?", size: 60, color: Palette.sun)
    private let hint = FriendlyLabel("", size: 30, color: Palette.cream)
    private var shelf = SKNode()
    private var cards: [MenuButton] = []

    private static let cardSize = CGSize(width: 500, height: 420)
    private static let cardSpacing = cardSize.width + 50

    private lazy var backButton: MenuButton = MenuButton(
        "Zurück", color: Palette.deepWater, size: CGSize(width: 240, height: 76)
    ) { [unowned self] in goBack() }

    override func didMove(to view: SKView) {
        water.zPosition = Layer.sky
        addChild(water)
        addChild(heading)
        addChild(hint)
        cards = LevelID.allCases.map(card)
        shelf = .row(of: cards, spacing: Self.cardSpacing)
        addChild(shelf)
        addChild(backButton)
        // The newest level is the one most likely wanted.
        let newest = LevelID.allCases.lastIndex(where: game.progress.isOpen) ?? 0
        menu.set(cards + [backButton], focus: cards[newest])
        super.didMove(to: view)
        // Big pictures that are not part of the sprites. Loaded now, they do not delay the start of the level.
        if game.progress.isOpen(.venice) { SKTexture.preload(["bg_lagoon", "skylineA", "skylineB"]) }
    }

    private func card(for id: LevelID) -> MenuButton {
        let isOpen = game.progress.isOpen(id)
        let content = SKNode()
        let picture = SKSpriteNode(art: "card_" + id.rawValue, width: Self.cardSize.width - 44)
        picture.position.y = 42
        content.addChild(picture)
        if !isOpen {
            picture.color = Palette.ink
            picture.colorBlendFactor = 0.8
            let mark = FriendlyLabel("?", size: 150, color: Palette.cream)
            mark.position = picture.position
            mark.zPosition = 1
            content.addChild(mark)
        }
        let name = FriendlyLabel(id.displayName, size: 36)
        name.position.y = -134
        content.addChild(name)
        let record = game.progress.bestScores[id.rawValue]
        let note = isOpen ? record.map { "Rekord: \($0)" } ?? "Neu!" : "Noch geschlossen"
        let detail = FriendlyLabel(note, size: 26, color: Palette.cream)
        detail.position.y = -178
        content.addChild(detail)
        let card = MenuButton("", color: isOpen ? Palette.sea : Palette.deepWater, size: Self.cardSize, icon: content) {
            [unowned self] in choose(id)
        }
        card.accessibilityLabel = "\(id.displayName), \(note)"
        return card
    }

    private func choose(_ id: LevelID) {
        if game.progress.isOpen(id) {
            game.present(LevelScene(game: game, level: id))
        } else if let previous = id.previous {
            hint.string = "Schwimm erst zum Ziel: \(previous.displayName)!"
        }
    }

    private func goBack() { game.present(TitleScene(game: game)) }

    override func layout() {
        water.setScale(coveringScale(for: .art("bg_far")))
        heading.position = CGPoint(x: 0, y: safeFrame.maxY - 40)
        backButton.position = CGPoint(x: 0, y: max(-268, safeFrame.minY + 45))
        hint.position = CGPoint(x: 0, y: backButton.position.y + 72)
        // The cards take the room between heading and hint, even when the focused one grows.
        let top = heading.position.y - 38
        let bottom = hint.position.y + 22
        shelf.position = CGPoint(x: 0, y: (top + bottom) / 2)
        shelf.setScale(min(
            1, (top - bottom) / (Self.cardSize.height * 1.09), safeFrame.width / (CGFloat(cards.count) * Self.cardSpacing)
        ))
    }

    override func update(deltaTime: TimeInterval, input: InputReader.Frame) {
        if input.pressed.contains(.pause) { goBack() } else { menu.handle(input) }
    }
}
