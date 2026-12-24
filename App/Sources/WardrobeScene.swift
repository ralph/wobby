import SpriteKit
import WobbyCore

/// Pick a seal and dress her up with everything found so far.
final class WardrobeScene: GameScene {
    private let water = SKSpriteNode(texture: .art("bg_far"))
    private let heading = SKLabelNode(friendly: "Umkleide", size: 64, color: Palette.sun)
    private let hint = SKLabelNode(friendly: "", size: 28, color: Palette.cream)
    private let panel = SKNode()
    private let menu = Menu()
    private var model: SealNode?
    private var tiles: [Accessory: MenuButton] = [:]
    private var wornMarks: [Accessory: SKNode] = [:]
    private var sealButtons: [MenuButton] = []

    private static let tileSize = CGSize(width: 132, height: 132)
    private static let columns = 4

    private lazy var backButton: MenuButton = MenuButton("Fertig", color: Palette.pink, size: CGSize(width: 240, height: 80)) {
        [unowned self] in goBack()
    }

    override func didMove(to view: SKView) {
        water.zPosition = Layer.sky
        addChild(water)
        addChild(heading)
        addChild(hint)
        addChild(panel)
        buildTiles()
        sealButtons = SealCharacter.allCases.map { seal in
            MenuButton(seal.displayName, color: Palette.sea, size: CGSize(width: 220, height: 80)) {
                [unowned self] in
                game.progress.seal = seal
                showModel()
            }
        }
        sealButtons.forEach(addChild)
        addChild(backButton)
        menu.set(Accessory.allCases.compactMap { tiles[$0] } + sealButtons + [backButton])
        showModel()
        super.didMove(to: view)
    }

    private func buildTiles() {
        for (index, accessory) in Accessory.allCases.enumerated() {
            let isOwned = game.progress.wardrobe.owned.contains(accessory)
            let icon = SKSpriteNode(texture: .art(accessory.iconName))
            let natural = icon.size
            icon.setScale(96 / max(natural.width, natural.height))
            if !isOwned {
                icon.color = Palette.ink
                icon.colorBlendFactor = 1
                icon.alpha = 0.35
            }
            let tile = MenuButton(
                isOwned ? "" : "?", color: isOwned ? Palette.cream : Palette.sea, size: Self.tileSize, icon: icon
            ) { [unowned self] in select(accessory) }
            tile.accessibilityLabel = isOwned ? accessory.displayName : "Noch nicht gefunden"
            tile.position = CGPoint(
                x: CGFloat(index % Self.columns) * 148 - 222, y: CGFloat(index / Self.columns) * -148 + 148
            )
            let mark = SKSpriteNode(art: "heart", height: 38)
            mark.position = CGPoint(x: 50, y: 50)
            mark.zPosition = 3
            tile.addChild(mark)
            wornMarks[accessory] = mark
            tiles[accessory] = tile
            panel.addChild(tile)
        }
    }

    private func select(_ accessory: Accessory) {
        guard game.progress.wardrobe.owned.contains(accessory) else {
            hint.setFriendly("Das musst du erst im Meer finden!", size: 28, color: Palette.cream)
            return
        }
        game.progress.wardrobe.toggle(accessory, on: game.progress.seal)
        let isWorn = game.progress.wardrobe.outfit(of: game.progress.seal).contains(accessory)
        hint.setFriendly(accessory.displayName, size: 28, color: Palette.cream)
        showModel()
        if isWorn { model?.show(.happy, for: 1.2) }
    }

    private func showModel() {
        let outfit = game.progress.wardrobe.outfit(of: game.progress.seal)
        if model?.seal != game.progress.seal {
            model?.removeFromParent()
            let node = SealNode(seal: game.progress.seal, width: 500)
            addChild(node)
            model = node
            layout()
        }
        model?.wear(outfit)
        for (accessory, mark) in wornMarks { mark.isHidden = !outfit.contains(accessory) }
        for (button, seal) in zip(sealButtons, SealCharacter.allCases) {
            button.alpha = seal == game.progress.seal ? 1 : 0.6
        }
    }

    private func goBack() { game.present(TitleScene(game: game)) }

    override func layout() {
        let art = SKTexture.art("bg_far").size()
        water.setScale(max(size.width / art.width, size.height / art.height))
        let center = safeFrame.minX + (safeFrame.width - 640) / 2
        heading.position = CGPoint(x: center, y: safeFrame.maxY - 50)
        model?.position = CGPoint(x: center, y: 30)
        for (index, button) in sealButtons.enumerated() {
            button.position = CGPoint(x: center + CGFloat(index) * 240 - 120, y: -210)
        }
        panel.position = CGPoint(x: safeFrame.maxX - 310, y: 60)
        hint.position = CGPoint(x: panel.position.x, y: panel.position.y + 262)
        backButton.position = CGPoint(x: panel.position.x, y: max(panel.position.y - 295, safeFrame.minY + 45))
    }

    override func update(deltaTime: TimeInterval, input: InputReader.Frame) {
        model?.swim(deltaTime: deltaTime, effort: 0.12)
        if input.pressed.contains(.pause) { goBack() } else { menu.handle(input) }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.first.map { menu.touch(at: $0.location(in: self), in: self) }
    }
}
