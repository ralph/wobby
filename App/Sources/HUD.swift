import SpriteKit
import WobbyCore

/// Hearts, lives, counters and big announcements.
final class HUD: SKNode {
    private var hearts: [SKSpriteNode] = []
    private let livesIcon: SKSpriteNode
    private let lives = HUD.counter()
    private let fish = HUD.counter()
    private let shells = HUD.counter()
    /// Only where there are corals to wake.
    private let corals: FriendlyLabel?
    private let score = FriendlyLabel("0", size: 46, color: Palette.sun)
    private let left = SKNode()
    private let right = SKNode()
    private let announcements = SKNode()
    let pauseButton = SKShapeNode(circleOfRadius: 34)

    /// The pause button is only useful to those who touch the screen.
    var showsPauseButton = true {
        didSet {
            pauseButton.isHidden = !showsPauseButton
            score.position.x = showsPauseButton ? -88 : -30
        }
    }

    init(seal: SealCharacter, countsCorals: Bool) {
        corals = countsCorals ? HUD.counter() : nil
        livesIcon = SKSpriteNode(art: seal.rawValue + "_face", height: 52)
        super.init()
        for index in 0..<GameWorld.Rules.maxHearts {
            let heart = SKSpriteNode(art: "heart", height: 52)
            heart.position = CGPoint(x: CGFloat(index) * 58 + 30, y: -30)
            hearts.append(heart)
            left.addChild(heart)
        }
        livesIcon.position = CGPoint(x: 34, y: -92)
        lives.position = CGPoint(x: 72, y: -92)
        left.addChild(livesIcon)
        left.addChild(lives)

        let counters = [("fishGolden", fish), ("shell", shells)] + (corals.map { [("reefCoral2", $0)] } ?? [])
        for (index, entry) in counters.enumerated() {
            let y = CGFloat(-92)
            // The corals need room for their goal.
            let x = CGFloat(index) * -140 - (index == 2 ? 145 : 90)
            let icon = SKSpriteNode(art: entry.0, height: 38)
            icon.position = CGPoint(x: x, y: y)
            entry.1.position = CGPoint(x: x + 34, y: y)
            right.addChild(icon)
            right.addChild(entry.1)
        }
        score.horizontalAlignmentMode = .right
        score.position = CGPoint(x: -88, y: -34)
        right.addChild(score)

        pauseButton.fillColor = Palette.deepWater.withAlphaComponent(0.7)
        pauseButton.strokeColor = .white
        pauseButton.lineWidth = 4
        pauseButton.position = CGPoint(x: -36, y: -34)
        for x in [-9.0, 9.0] {
            let bar = SKSpriteNode(color: .white, size: CGSize(width: 9, height: 28))
            bar.position.x = x
            bar.zPosition = 1
            pauseButton.addChild(bar)
        }
        right.addChild(pauseButton)
        [left, right, announcements].forEach(addChild)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    private static func counter() -> FriendlyLabel {
        let label = FriendlyLabel("0", size: 34)
        label.horizontalAlignmentMode = .left
        return label
    }

    func layout(in frame: CGRect) {
        left.position = CGPoint(x: frame.minX, y: frame.maxY)
        right.position = CGPoint(x: frame.maxX, y: frame.maxY)
        announcements.position = CGPoint(x: 0, y: frame.maxY - 190)
    }

    func show(_ world: GameWorld) {
        for (index, heart) in hearts.enumerated() { heart.isSilhouette = index >= world.hearts }
        lives.string = "× \(world.lives)"
        fish.string = "\(world.fish)"
        shells.string = "\(world.shells)"
        corals?.string = "\(world.revivedCorals.count)/\(world.level.coralGoal)"
        score.string = "\(world.score)"
    }

    /// Shows a line in the upper middle. A new one replaces the old one.
    func announce(_ text: String, color: UIColor = .white, size: CGFloat = 56, picture: String? = nil) {
        announcements.removeAllChildren()
        let node = SKNode()
        node.addChild(FriendlyLabel(text, size: size, color: color, maxWidth: 900))
        if let picture {
            let image = SKSpriteNode(art: picture, height: 110)
            image.position.y = -100
            image.run(.wobble(by: 0.1, duration: 0.4))
            node.addChild(image)
        }
        node.setScale(0.3)
        node.alpha = 0
        node.run(.sequence([
            .group([.scale(to: 1.08, duration: 0.2), .fadeIn(withDuration: 0.15)]),
            .scale(to: 1, duration: 0.1),
            .wait(forDuration: picture == nil ? 1.6 : 2.4),
            .fadeOut(withDuration: 0.4),
            .removeFromParent(),
        ]))
        announcements.addChild(node)
    }
}
