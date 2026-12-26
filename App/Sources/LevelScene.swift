import SpriteKit
import WobbyCore

/// Plays one run: feeds input into the world and turns what happens into pictures and sound.
final class LevelScene: GameScene {
    private let id: LevelID
    private var world: GameWorld
    private var pilot: AutoPilot?
    /// Everything in the sea. Stands still while the game is paused.
    private let stage = SKNode()
    private let scenery: SceneryNode
    private let objects: LevelObjects
    private let escort = EscortSchool()
    private let seal: SealNode
    private let companion: SealNode
    private let shield = SKSpriteNode(texture: .bubble, size: CGSize(width: 270, height: 270))
    private let trail = SKEmitterNode.bubbles(rate: 6)
    private let cameraNode = SKCameraNode()
    private let hud: HUD
    /// Only in night levels.
    private let darkness: Darkness?
    private var lightRadius = 0.0
    /// 1 right after a photo, then falling: the flash lights up everything for a moment.
    private var flash = 0.0
    private let controls: TouchControls
    private var overlay: SKNode?
    private var newAccessories: [Accessory] = []

    init(game: GameContext, level id: LevelID) {
        self.id = id
        var level = id.level
        if LaunchOptions.startX > 0 { level.start.x = LaunchOptions.startX }
        world = GameWorld(level: level, wardrobe: game.progress.wardrobe, lives: LaunchOptions.lives)
        pilot = LaunchOptions.usesAutoPilot ? AutoPilot() : nil
        scenery = SceneryNode(level: level)
        objects = LevelObjects(level: level)
        seal = SealNode(seal: game.progress.seal)
        companion = SealNode(seal: game.progress.seal.friend, width: 190)
        hud = HUD(seal: game.progress.seal, countsCorals: !level.corals.isEmpty)
        controls = TouchControls(input: game.input)
        darkness = level.isNight ? Darkness() : nil
        super.init(game: game)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Scenes are created in code") }

    override var ownsAllButtons: Bool { true }
    override func appWillResignActive() { pauseGame() }

    override func didMove(to view: SKView) {
        addChild(stage)
        stage.addChild(scenery)
        stage.addChild(objects)
        escort.zPosition = Layer.things - 2
        stage.addChild(escort)

        seal.wear(game.progress.wardrobe.outfit(of: seal.seal))
        seal.zPosition = Layer.seal
        seal.position = CGPoint(world.position)
        stage.addChild(seal)
        companion.wear(game.progress.wardrobe.outfit(of: companion.seal))
        companion.zPosition = Layer.companion
        companion.position = CGPoint(x: seal.position.x - 190, y: seal.position.y + 55)
        stage.addChild(companion)
        shield.zPosition = Layer.effects
        shield.isHidden = true
        shield.run(.repeatForever(.sequence([.scale(to: 1.05, duration: 0.5), .scale(to: 1, duration: 0.5)])))
        stage.addChild(shield)
        trail.zPosition = Layer.seal - 1
        trail.targetNode = stage
        stage.addChild(trail)

        camera = cameraNode
        addChild(cameraNode)
        if let darkness { cameraNode.addChild(darkness) }
        hud.zPosition = Layer.hud
        cameraNode.addChild(hud)
        controls.zPosition = Layer.hud
        controls.isHidden = true
        cameraNode.addChild(controls)
        super.didMove(to: view)
        moveCamera(deltaTime: 100)
    }

    override func layout() {
        hud.layout(in: safeFrame)
        controls.layout(in: safeFrame)
        darkness?.size = size
        moveCamera(deltaTime: 100)
        // While paused nothing else would move the lights to their new places.
        updateLight(deltaTime: 0)
    }

    // MARK: Frame

    override func update(deltaTime: TimeInterval, input: InputReader.Frame) {
        if overlay != nil {
            if input.pressed.contains(.pause), world.isRunning { resume() } else { menu.handle(input) }
            return
        }
        if input.pressed.contains(.pause) { return pauseGame() }

        var playerInput = PlayerInput(
            move: input.move, dash: input.pressed.contains(.dash), photo: input.pressed.contains(.photo)
        )
        if let planned = pilot?.input(for: world) { playerInput = planned }
        for event in world.step(deltaTime, input: playerInput) { show(event) }

        objects.update(world)
        escort.update(world, deltaTime: deltaTime)
        moveSeals(deltaTime: deltaTime)
        moveCamera(deltaTime: deltaTime)
        updateLight(deltaTime: deltaTime)
        hud.show(world)
        controls.isHidden = overlay != nil || !game.input.isTouchInUse
        hud.showsPauseButton = game.input.isTouchInUse
        controls.setCamera(isAvailable: world.hasCamera, isUseful: world.photoTarget != .nothing)
    }

    private func moveSeals(deltaTime: TimeInterval) {
        let velocity = world.velocity
        seal.position = CGPoint(world.position)
        seal.xScale = world.facesRight ? 1 : -1
        let steepest = world.isInAir ? 1.1 : 0.6
        let forward = max(abs(velocity.x), 140)
        let angle = world.isGrounded ? 0 : min(max(atan2(velocity.y, forward), -steepest), steepest)
        turn(seal, to: world.facesRight ? angle : -angle, deltaTime: deltaTime)
        seal.swim(deltaTime: deltaTime, effort: min(velocity.length / 320, 1.6))
        seal.alpha = world.isSafe && Int(world.time * 10).isMultiple(of: 2) ? 0.45 : 1
        seal.hasBall = world.hasBall
        shield.isHidden = !world.hasShield
        shield.position = seal.position
        trail.position = CGPoint(x: seal.position.x + (world.facesRight ? 90 : -90), y: seal.position.y + 30)
        trail.particleBirthRate = world.position.y < Level.surfaceY - 30 ? (world.hasStar ? 40 : 6) : 0

        // The friend swims behind the seal and always stays in the water.
        let behind = world.facesRight ? -190.0 : 190.0
        let place = CGPoint(
            x: seal.position.x + behind,
            y: min(max(seal.position.y + 55, Level.seabedY + 60), Level.surfaceY - 60)
        )
        let share = min(deltaTime * 2.6, 1)
        let step = CGVector(dx: (place.x - companion.position.x) * share, dy: (place.y - companion.position.y) * share)
        companion.position.x += step.dx
        companion.position.y += step.dy
        if abs(step.dx) > 0.4 { companion.xScale = step.dx > 0 ? 1 : -1 }
        let speed = hypot(step.dx, step.dy) / max(deltaTime, 0.001)
        companion.swim(deltaTime: deltaTime, effort: min(speed / 320, 1.4))
    }

    private func turn(_ node: SKNode, to angle: CGFloat, deltaTime: TimeInterval) {
        node.zRotation += (angle - node.zRotation) * min(deltaTime * 9, 1)
    }

    private func moveCamera(deltaTime: TimeInterval) {
        let halfWidth = size.width / 2
        let halfHeight = size.height / 2
        let lookAhead = world.facesRight ? 170.0 : -170.0
        let lift = scenery.look.cameraLift
        let lowest = halfHeight - 50
        let highest = max(Level.topY + 40 - halfHeight, lowest)
        let target = CGPoint(
            x: min(max(world.position.x + lookAhead, halfWidth), world.level.length - halfWidth),
            y: min(max(world.position.y + lift, lowest), highest)
        )
        cameraNode.position.x += (target.x - cameraNode.position.x) * min(deltaTime * 3.2, 1)
        cameraNode.position.y += (target.y - cameraNode.position.y) * min(deltaTime * 4, 1)
        scenery.follow(cameraX: cameraNode.position.x)
        let corner = CGPoint(x: cameraNode.position.x - halfWidth, y: cameraNode.position.y - halfHeight)
        objects.follow(CGRect(origin: corner, size: size))
    }

    /// The seal always carries a little light. Plankton and the head lamp make it bigger.
    private func updateLight(deltaTime: TimeInterval) {
        guard let darkness else { return }
        let radius = world.lightRadius(wearing: Set(game.progress.wardrobe.outfit(of: seal.seal)))
        lightRadius += (radius - lightRadius) * min(deltaTime * 4, 1)
        flash = max(flash - deltaTime / 2.2, 0)
        let lights = [
            Light(position: seal.position, radius: lightRadius),
            Light(position: companion.position, radius: 200, strength: 0.8),
        ] + objects.lights(in: world)
        // Full brightness for the first half of the flash, then the night comes back.
        let strength = world.level.darkness(at: cameraNode.position.x) * (1 - min(flash * 2, 1))
        darkness.show(lights, strength: strength, center: cameraNode.position, surfaceY: Level.surfaceY)
    }

    // MARK: Events

    private func show(_ event: GameEvent) {
        let sound = Sound.shared
        switch event {
        case .collected(let kind, let place):
            showCollected(kind, at: CGPoint(place))
        case .accessoryFound(let accessory):
            newAccessories.append(accessory)
            game.progress.wardrobe.unlock(accessory)
            hud.announce("Gefunden: \(accessory.displayName)!", color: Palette.sun, picture: accessory.iconName)
            sound.play(.treasure)
        case .giftBonus:
            hud.announce("+\(GameWorld.Rules.giftPoints) Punkte!", color: Palette.sun, picture: "giftOpen")
            sound.play(.treasure)
        case .healed:
            sound.play(.heal)
        case .extraLife:
            hud.announce("Ein Extraleben!", color: Palette.pink)
            sound.play(.life)
        case .hurt(let hazard):
            seal.show(.ouch, for: 1.3)
            companion.show(.ouch, for: 0.8)
            burst(.bubble, count: 16, at: seal.position)
            shake()
            sound.play(.hurt)
            hud.announce(hazard.warning, size: 44)
        case .shieldPopped:
            burst(.bubble, count: 24, at: seal.position)
            sound.play(.pop)
        case .lifeLost:
            hud.announce("Kurz verschnaufen …", color: Palette.cream)
            seal.show(.ouch, for: 2)
            sound.play(.sleep)
        case .respawned:
            companion.position = CGPoint(x: world.position.x - 190, y: world.position.y + 55)
            seal.show(.happy, for: 1)
        case .gameOver:
            sound.play(.sleep)
            showGameOver()
        case .checkpoint:
            burst(.sparkle, count: 20, at: seal.position, color: Palette.sun)
            sound.play(.checkpoint)
        case .zoneEntered(let zone):
            hud.announce(world.level.zones[zone].name, color: Palette.sun, size: 68)
        case .dashed:
            burst(.bubble, count: 10, at: seal.position)
            sound.play(.dash)
        case .leftWater, .enteredWater:
            burst(.bubble, count: 14, at: CGPoint(x: seal.position.x, y: Level.surfaceY), color: .white)
            sound.play(.splash)
            if event == .leftWater { seal.show(.happy, for: 0.9) }
        case .photo(let target):
            if case .culprit(let culprit) = target { objects.chaseAway(culprit) }
            flash = 1
            showPhoto(of: target)
        case .ballReturned:
            objects.throwBall(from: seal.ballPosition(in: objects))
            hud.announce("Der Ball ist wieder da! +\(GameWorld.Rules.ballPoints)", color: Palette.sun, size: 46, picture: "ball")
            sound.play(.treasure)
            sound.play(.bark)
        case .coralRevived(let index):
            let place = objects.reviveCoral(index)
            burst(.sparkle, count: 14, at: place, color: [Palette.pink, Palette.sun, Palette.glow][index % 3])
            floatText("+\(GameWorld.Rules.coralPoints)", at: place)
            sound.play(.coral)
            if world.revivedCorals.count == world.level.coralGoal {
                hud.announce("Das Riff wird wieder bunt!", color: Palette.sun, size: 52)
            }
        case .thanked(_, let accessory):
            let text = accessory == .norwegianSweater ? "Dein Norwegerpullover ist fertig!" : "Eine Meerjungfrauenflosse für dich!"
            hud.announce(text, color: Palette.sun, size: 46, picture: accessory.iconName)
            sound.play(.treasure)
            // Only the first time. Later it is up to the player what the seal wears.
            if newAccessories.contains(accessory) { putOn(accessory) }
        case .finished:
            showFinish()
        }
    }

    /// The seal slips into the present at once.
    private func putOn(_ accessory: Accessory) {
        game.progress.wardrobe.wear(accessory, on: seal.seal)
        seal.wear(game.progress.wardrobe.outfit(of: seal.seal))
        burst(.sparkle, count: 24, at: seal.position, color: Palette.sun)
    }

    private func showCollected(_ kind: CollectibleKind, at place: CGPoint) {
        let sound = Sound.shared
        switch kind {
        case .fish:
            floatText("+\(GameWorld.Rules.fishPoints)", at: place)
            sound.play(.fish)
        case .shell:
            floatText("+\(GameWorld.Rules.shellPoints)", at: place)
            sound.play(.shell)
        case .heart:
            sound.play(.heal)
        case .shield:
            hud.announce("Schutzblase!", color: Palette.sky)
            sound.play(.power)
        case .star:
            hud.announce("Turbo!", color: Palette.sun)
            sound.play(.power)
        case .camera:
            hud.announce("Eine Kamera! \(id.photoHint)", color: Palette.sun, size: 46, picture: "camera")
            sound.play(.treasure)
        case .plankton:
            hud.announce("Es wird hell!", color: Palette.glow)
            sound.play(.power)
        case .accessory(let accessory):
            // New pieces are announced by their own event.
            guard game.progress.wardrobe.owned.contains(accessory) else { break }
            floatText("+\(GameWorld.Rules.accessoryPoints)", at: place)
            sound.play(.shell)
        case .ball:
            hud.announce("Der Ball vom Hund! Bring ihn zurück!", color: Palette.sun, size: 46, picture: "ball")
            sound.play(.treasure)
        case .wool(let color):
            hud.announce(
                "\(color.displayName) Wolle! \(world.wool.count) von \(WoolColor.allCases.count)",
                color: Palette.sun, size: 46, picture: color.artName
            )
            sound.play(.treasure)
        case .pearl:
            floatText("+\(GameWorld.Rules.pearlPoints)", at: place)
            sound.play(.treasure)
        case .gift:
            break
        }
        burst(.sparkle, count: 8, at: place, color: Palette.sun)
        if case .fish = kind { return }
        seal.show(.happy, for: 1)
        companion.show(.happy, for: 1)
    }

    private func burst(
        _ texture: SKTexture, count: Int, at place: CGPoint, color: UIColor? = nil, in parent: SKNode? = nil
    ) {
        let emitter = SKEmitterNode.burst(texture, count: count, color: color)
        emitter.position = place
        emitter.zPosition = Layer.effects
        (parent ?? stage).addChild(emitter)
    }

    private func floatText(_ text: String, at place: CGPoint) {
        let label = FriendlyLabel(text, size: 32, color: Palette.sun)
        label.position = place
        label.zPosition = Layer.effects
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 70, duration: 0.7), .fadeOut(withDuration: 0.7)]), .removeFromParent(),
        ]))
        stage.addChild(label)
    }

    private func shake() {
        hud.run(.sequence([
            .moveBy(x: 12, y: 0, duration: 0.04), .moveBy(x: -24, y: 0, duration: 0.08), .moveBy(x: 12, y: 0, duration: 0.04),
        ]))
    }

    private func showPhoto(of target: PhotoTarget) {
        Sound.shared.play(.camera)
        let flash = SKSpriteNode(color: .white, size: size)
        flash.zPosition = Layer.menu
        // Eyes are used to the dark at night, and the light itself already shows the flash.
        flash.alpha = darkness == nil ? 1 : 0.45
        flash.run(.sequence([.fadeOut(withDuration: 0.45), .removeFromParent()]))
        cameraNode.addChild(flash)

        let subject: (art: String, caption: String)? = switch target {
        case .culprit(let culprit):
            world.level.boats.first { $0.culprit == culprit }.map { boat in
                (boat.kind.rawValue, "\(boat.kind.caughtText) +\(GameWorld.Rules.culpritPoints)")
            }
        case .friend(let friend): (friend.rawValue, "\(friend.photoText) +\(GameWorld.Rules.friendPoints)")
        case .nothing: nil
        }
        guard let subject else { return }
        let print = SKShapeNode(rectOf: CGSize(width: 330, height: 330), cornerRadius: 10)
        print.fillColor = .white
        print.strokeColor = Palette.ink
        print.lineWidth = 5
        let sky = SKSpriteNode(color: Palette.sky, size: CGSize(width: 290, height: 230))
        sky.position.y = 30
        sky.zPosition = 1
        print.addChild(sky)
        let picture = SKSpriteNode(art: subject.art, height: 210, width: 270)
        picture.position = sky.position
        picture.zPosition = 2
        print.addChild(picture)
        let caption = FriendlyLabel(subject.caption, size: 30, color: Palette.pink, outline: nil)
        caption.position.y = -122
        caption.zPosition = 2
        print.addChild(caption)
        print.zPosition = Layer.menu - 1
        print.zRotation = 0.09
        print.position = CGPoint(x: safeFrame.maxX - 380, y: 30)
        print.setScale(1.5)
        print.run(.sequence([
            .scale(to: 1, duration: 0.18),
            .wait(forDuration: 1.3),
            .group([.move(to: CGPoint(x: safeFrame.maxX, y: safeFrame.maxY), duration: 0.45), .scale(to: 0.1, duration: 0.45)]),
            .removeFromParent(),
        ]))
        cameraNode.childNode(withName: "photo")?.removeFromParent()
        print.name = "photo"
        cameraNode.addChild(print)
    }

    // MARK: Pause and end

    func pauseGame() {
        guard overlay == nil, world.isRunning else { return }
        showOverlay(title: "Pause", detail: nil, buttons: [
            MenuButton("Weiter", color: Palette.pink) { [unowned self] in resume() },
            restartButton("Von vorn", color: Palette.sea),
            titleButton(),
        ])
    }

    private func resume() {
        overlay?.removeFromParent()
        overlay = nil
        game.input.reset()
        setWorldPaused(false)
    }

    private func setWorldPaused(_ isPaused: Bool) {
        stage.isPaused = isPaused
        controls.releaseStick()
    }

    private func showGameOver() {
        showOverlay(
            title: "Kurz ausruhen",
            detail: "Jede Robbe braucht mal ein Nickerchen.\nDein Schmuck bleibt bei dir!",
            buttons: [restartButton("Nochmal!", color: Palette.pink), titleButton()]
        )
    }

    private func showFinish() {
        Sound.shared.play(.win)
        let next = id.next.flatMap { game.progress.isOpen($0) ? nil : $0 }
        let isRecord = world.score > game.progress.bestScores[id.rawValue] ?? -1
        if isRecord { game.progress.bestScores[id.rawValue] = world.score }
        seal.show(.happy, for: 60)
        companion.show(.happy, for: 60)
        for index in 0..<12 {
            run(.sequence([.wait(forDuration: Double(index) * 0.25), .run { [weak self] in self?.confetti() }]))
        }
        run(.sequence([.wait(forDuration: 1.6), .run { [weak self] in self?.showResult(isRecord: isRecord, opened: next) }]))
    }

    private func confetti() {
        let color = [Palette.pink, Palette.sun, Palette.sea, .white].randomElement() ?? .white
        let place = CGPoint(
            x: cameraNode.position.x + .random(in: -size.width / 2...size.width / 2),
            y: cameraNode.position.y + .random(in: 0...size.height / 2)
        )
        // Keeps falling while the result covers the paused sea.
        burst(.sparkle, count: 24, at: place, color: color, in: self)
    }

    private func showResult(isRecord: Bool, opened next: LevelID?) {
        var detail = "\(world.score) Punkte" + (isRecord ? " – neuer Rekord!" : "")
        let shells = world.shells == 1 ? "1 Muschel" : "\(world.shells) Muscheln"
        detail += "\n\(world.fish) Fische · \(shells) · \(world.caughtCulprits.count) \(id.catchSummary)"
        if !newAccessories.isEmpty {
            detail += "\nNeu: " + newAccessories.map(\.displayName).joined(separator: ", ")
        }
        if let next { detail += "\nNeu: „\(next.displayName)“" }
        // Three narrow buttons side by side keep the tall result card on every screen.
        let small = CGSize(width: 250, height: 88)
        showOverlay(title: id.finishTitle, detail: detail, medals: world.rating, buttonsInRow: true, buttons: [
            MenuButton("Umkleide", color: Palette.sun, size: small) { [unowned self] in
                game.present(WardrobeScene(game: game))
            },
            restartButton("Nochmal!", color: Palette.pink, size: small),
            MenuButton("Weiter", color: Palette.deepWater, size: small) { [unowned self] in
                game.present(LevelSelectScene(game: game))
            },
        ])
    }

    private func restartButton(
        _ title: String, color: UIColor, size: CGSize = MenuButton.standardSize
    ) -> MenuButton {
        MenuButton(title, color: color, size: size) { [unowned self] in game.present(LevelScene(game: game, level: id)) }
    }

    private func titleButton() -> MenuButton {
        MenuButton("Zum Start", color: Palette.deepWater) { [unowned self] in game.present(TitleScene(game: game)) }
    }

    private func showOverlay(
        title: String, detail: String?, medals: Int? = nil, buttonsInRow: Bool = false, buttons: [MenuButton]
    ) {
        let node = SKNode()
        node.zPosition = Layer.menu
        let shade = SKSpriteNode(color: Palette.ink.withAlphaComponent(0.45), size: CGSize(width: 6000, height: 6000))
        node.addChild(shade)

        // Contents are stacked from top to bottom around the centre.
        var parts: [(node: SKNode, height: CGFloat)] = [
            (FriendlyLabel(title, size: 62, color: Palette.sun), 90),
        ]
        if let medals { parts.append((medalRow(medals), 130)) }
        if let detail {
            let label = FriendlyLabel(detail, size: 28, color: Palette.ink, outline: nil, maxWidth: 780)
            parts.append((label, label.frame.height + 30))
        }
        if buttonsInRow {
            parts.append((.row(of: buttons, spacing: 270), 110))
        } else {
            parts += buttons.map { ($0, 104) }
        }
        let height = parts.reduce(0) { $0 + $1.height }
        let panel = Panel(size: CGSize(width: 880, height: height + 70))
        panel.zPosition = 1
        node.addChild(panel)
        var y = height / 2
        for part in parts {
            part.node.position.y = y - part.height / 2
            part.node.zPosition = 2
            y -= part.height
            node.addChild(part.node)
        }
        overlay?.removeFromParent()
        overlay = node
        cameraNode.addChild(node)
        setWorldPaused(true)
        controls.isHidden = true
        menu.set(buttons)
    }

    /// Three medals, of which the earned ones pop up one after the other.
    private func medalRow(_ earned: Int) -> SKNode {
        .row(of: (0..<3).map { index in
            let medal = SKSpriteNode(art: "medal", height: 110)
            medal.isSilhouette = index >= earned
            if index < earned {
                let size = medal.xScale
                medal.setScale(0)
                medal.run(.sequence([
                    .wait(forDuration: 0.4 + Double(index) * 0.35),
                    .scale(to: size * 1.3, duration: 0.15), .scale(to: size, duration: 0.1),
                ]))
            }
            return medal
        }, spacing: 130)
    }

    // MARK: Touches

    #if os(iOS)
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard overlay == nil else { return super.touchesBegan(touches, with: event) }
        game.input.screenWasTouched()
        for touch in touches {
            if hud.pauseButton.contains(touch.location(in: hud.pauseButton.parent ?? hud)) {
                pauseGame()
            } else {
                controls.began(touch)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach(controls.moved)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach(controls.ended)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach(controls.ended)
    }
    #endif
}

extension HazardKind {
    /// Tells in a few words what just happened, so children learn what to avoid.
    fileprivate var warning: String {
        switch self {
        case .plasticBag, .sixPackRing, .bottle, .crispPacket: "Igitt, Plastik!"
        case .hook: "Autsch, ein Haken!"
        case .net: "Verheddert!"
        case .shark: "Huch, ein Hai!"
        case .propeller: "Vorsicht, Schraube!"
        case .jellyfish: "Bssst, das kribbelt!"
        case .anglerfish: "Schnapp! Ein Anglerfisch!"
        case .gelato: "Brrr, kaltes Eis!"
        case .coffeeCup: "Igitt, ein Kaffeebecher!"
        case .iceChunk: "Brrr, ein Eisbrocken!"
        case .hammerhead: "Wusch, ein Hammerhai!"
        case .shipAnchor: "Autsch, ein Anker!"
        }
    }
}

extension FriendKind {
    /// Written below the photo of a friend.
    fileprivate var photoText: String {
        switch self {
        case .cleanShark: "Sag mal Aaah!"
        case .whaleShark: "Passt kaum drauf!"
        default: "Schnappschuss!"
        }
    }
}

extension BoatKind {
    /// Written below the photo of a culprit.
    fileprivate var caughtText: String {
        switch self {
        case .speedboat, .excursionBoat: "Geblitzt!"
        case .tourBoat, .reefBoat: "Ertappt!"
        case .cruiseShip: "Viel zu groß!"
        case .whaler, .motorboat, .vaporetto, .ferry, .fishingBoat: "Erwischt!"
        }
    }
}
