import Foundation
import Testing
@testable import WobbyCore

private let frame = 1.0 / 60

/// An empty stretch of sea that tests fill with exactly what they need.
private func emptyLevel(_ build: (inout Level) -> Void = { _ in }) -> Level {
    var level = Level(length: 4000, start: Vec2(500, 480), goalX: 3900)
    build(&level)
    return level
}

@discardableResult
private func run(
    _ world: inout GameWorld, seconds: Double, move: Vec2 = .zero, dashFirst: Bool = false
) -> [GameEvent] {
    var events: [GameEvent] = []
    for index in 0..<Int((seconds / frame).rounded()) {
        events += world.step(frame, input: PlayerInput(move: move, dash: dashFirst && index == 0))
    }
    return events
}

private func hazard(_ kind: HazardKind, at position: Vec2, culprit: Int? = nil) -> Hazard {
    Hazard(kind: kind, origin: position, shape: .circle(radius: 30), motion: .still, culprit: culprit)
}

@Suite struct Swimming {
    @Test func swimsInTheWishedDirection() {
        var world = GameWorld(level: emptyLevel())
        run(&world, seconds: 1, move: Vec2(1, 0))
        #expect(world.position.x > 700)
        #expect(abs(world.position.y - 480) < 1)
    }

    @Test func facesWhereItSwims() {
        var world = GameWorld(level: emptyLevel())
        run(&world, seconds: 0.2, move: Vec2(-1, 0))
        #expect(!world.facesRight)
    }

    @Test func doesNotTurnAroundWhenAStickIsSlightlyOff() {
        var world = GameWorld(level: emptyLevel())
        run(&world, seconds: 1, move: Vec2(-0.3, 0.95))
        run(&world, seconds: 1, move: Vec2(-0.3, -0.95))
        run(&world, seconds: 1, move: Vec2(-0.25, 0))
        #expect(world.facesRight)
    }

    @Test func doesNotTurnAroundWhenAStickSpringsBack() {
        var world = GameWorld(level: emptyLevel())
        run(&world, seconds: 1, move: Vec2(1, 0))
        run(&world, seconds: 0.05, move: Vec2(-0.6, 0))
        run(&world, seconds: 0.5)
        run(&world, seconds: 0.05, move: Vec2(-0.6, 0))
        #expect(world.facesRight)
    }

    @Test func turnsAroundQuicklyOnPurpose() {
        for direction in [Vec2(-1, 0), Vec2(-0.7, 0.7), Vec2(-0.5, 0)] {
            var world = GameWorld(level: emptyLevel())
            run(&world, seconds: 0.12, move: direction)
            #expect(!world.facesRight)
        }
    }

    @Test func steadyingAStickKeepsStraightLinesStraight() {
        #expect(Vec2(0.95, 0.15).steadied == Vec2(Vec2(0.95, 0.15).length, 0))
        #expect(Vec2(-0.1, -0.9).steadied.x == 0)
        #expect(Vec2.zero.steadied == .zero)
        // Diagonals stay diagonal, and nothing jumps at the edge of the straight range.
        let diagonal = Vec2(0.6, -0.6).steadied
        #expect(abs(diagonal.x - 0.6) < 0.001 && abs(diagonal.y + 0.6) < 0.001)
        var last = Vec2(1, 0).steadied
        for degree in 1...360 {
            let angle = Double(degree) * .pi / 180
            let next = Vec2(cos(angle), sin(angle)).steadied
            #expect(next.distance(to: last) < 0.04)
            #expect(abs(next.length - 1) < 0.001)
            last = next
        }
    }

    @Test func onlyPeeksOutOfTheWaterWithoutDash() {
        var world = GameWorld(level: emptyLevel())
        run(&world, seconds: 3, move: Vec2(0, 1))
        #expect(world.position.y == Level.surfaceY)
    }

    @Test func onlyPeeksOutOfTheWaterWithoutDashEvenWithAStar() {
        var world = GameWorld(level: emptyLevel { $0.add(.star, 500, 480) })
        let events = run(&world, seconds: 4, move: Vec2(0, 1))
        #expect(world.hasStar)
        #expect(!events.contains(.leftWater))
    }

    @Test func dashJumpsOutOfTheWaterAndFallsBack() {
        var world = GameWorld(level: emptyLevel())
        run(&world, seconds: 2, move: Vec2(0, 1))
        let events = run(&world, seconds: 2, move: Vec2(0, 1), dashFirst: true)
        #expect(events.contains(.dashed))
        #expect(events.contains(.leftWater))
        #expect(events.contains(.enteredWater))
        #expect(world.position.y <= Level.surfaceY)
    }

    @Test func staysAboveTheSeabedAndInsideTheLevel() {
        var world = GameWorld(level: emptyLevel())
        run(&world, seconds: 5, move: Vec2(-1, -1))
        #expect(world.position == Vec2(GameWorld.Rules.sealRadius, Level.seabedY + GameWorld.Rules.sealRadius))
    }

    @Test func rocksBlockTheWay() {
        var world = GameWorld(level: emptyLevel { $0.addRock(1500, height: 900) })
        run(&world, seconds: 4, move: Vec2(1, 0))
        #expect(world.position.x < 1010)
    }

    @Test func landsOnAnIceFloeAndCanJumpOff() {
        var world = GameWorld(level: emptyLevel { $0.addFloe(760, halfWidth: 200) })
        run(&world, seconds: 1.2, move: Vec2(0, 1))
        run(&world, seconds: 1.5, move: Vec2(0.35, 0.94), dashFirst: true)
        #expect(world.isGrounded)
        let events = run(&world, seconds: 0.3, dashFirst: true)
        #expect(events.contains(.dashed))
        #expect(world.isInAir)
    }

    @Test func currentsCarryAlong() {
        var world = GameWorld(level: emptyLevel {
            $0.currents = [Current(box: Box(center: Vec2(1000, 480), half: Vec2(800, 200)), push: Vec2(300, 0))]
        })
        run(&world, seconds: 1)
        #expect(world.position.x > 780)
    }

    @Test func aLongPauseDoesNotTeleport() {
        var world = GameWorld(level: emptyLevel())
        _ = world.step(30, input: PlayerInput(move: Vec2(1, 0)))
        #expect(world.position.x < 520)
    }
}

@Suite struct Collecting {
    @Test func fishGivePointsOnlyOnce() {
        var world = GameWorld(level: emptyLevel { $0.add(.fish(.golden), 500, 480) })
        run(&world, seconds: 0.5)
        #expect(world.score == 10)
        #expect(world.fish == 1)
    }

    @Test func tenFishHealAHeart() {
        var world = GameWorld(level: emptyLevel {
            $0.hazards = [hazard(.plasticBag, at: Vec2(500, 480))]
            for _ in 0..<10 { $0.add(.fish(.golden), 1100, 480) }
        })
        run(&world, seconds: 0.1)
        #expect(world.hearts == 2)
        #expect(run(&world, seconds: 3, move: Vec2(1, 0)).contains(.healed))
        #expect(world.hearts == 3)
    }

    @Test func heartsNeverExceedTheMaximum() {
        var world = GameWorld(level: emptyLevel { $0.add(.heart, 500, 480) })
        #expect(!run(&world, seconds: 0.1).contains(.healed))
        #expect(world.hearts == GameWorld.Rules.maxHearts)
    }

    @Test func tenShellsGiveALife() {
        var world = GameWorld(level: emptyLevel { for _ in 0..<10 { $0.add(.shell, 500, 480) } })
        #expect(run(&world, seconds: 0.1).contains(.extraLife))
        #expect(world.lives == GameWorld.Rules.startLives + 1)
    }

    @Test func aSecondCameraIsNotNeeded() {
        var world = GameWorld(level: emptyLevel { $0.add(.camera, 500, 480); $0.add(.camera, 510, 480) })
        let events = run(&world, seconds: 0.1)
        #expect(events.count { if case .collected = $0 { true } else { false } } == 1)
        #expect(!world.isAvailable(0) && !world.isAvailable(1))
    }

    @Test func planktonGlowsForAWhile() {
        var world = GameWorld(level: emptyLevel { $0.add(.plankton, 500, 480) })
        run(&world, seconds: 0.1)
        #expect(world.isGlowing)
        let bright = world.lightRadius(wearing: [])
        run(&world, seconds: 11)
        #expect(!world.isGlowing)
        #expect(world.lightRadius(wearing: []) < bright)
    }

    @Test func headlampShinesFurther() {
        let world = GameWorld(level: emptyLevel())
        #expect(world.lightRadius(wearing: [.headlamp]) > world.lightRadius(wearing: [.crown]))
    }

    @Test func giftHoldsSomethingNew() {
        var world = GameWorld(level: emptyLevel { $0.add(.gift, 500, 480) })
        run(&world, seconds: 0.1)
        #expect(world.wardrobe.owned.count == 1)
    }

    @Test func giftNeverHoldsWhatLiesOpenlyInTheLevel() {
        var wardrobe = Wardrobe()
        for accessory in Accessory.allCases where accessory != .crown { wardrobe.unlock(accessory) }
        var world = GameWorld(
            level: emptyLevel { $0.add(.gift, 500, 480); $0.add(.accessory(.crown), 3000, 480) },
            wardrobe: wardrobe
        )
        #expect(run(&world, seconds: 0.1).contains(.giftBonus))
        #expect(!world.wardrobe.owned.contains(.crown))
    }
}

@Suite struct Dangers {
    @Test func litterCostsAHeartThenGivesSafeTime() {
        var world = GameWorld(level: emptyLevel { $0.hazards = [hazard(.plasticBag, at: Vec2(500, 480))] })
        run(&world, seconds: 0.5)
        #expect(world.hearts == 2)
        #expect(world.isSafe)
    }

    @Test func propellerCostsTwoHearts() {
        var world = GameWorld(level: emptyLevel { $0.hazards = [hazard(.propeller, at: Vec2(500, 480))] })
        run(&world, seconds: 0.1)
        #expect(world.hearts == 1)
    }

    @Test func shieldAbsorbsOneHit() {
        var world = GameWorld(level: emptyLevel {
            $0.add(.shield, 500, 480)
            $0.hazards = [hazard(.shark, at: Vec2(500, 480))]
        })
        #expect(run(&world, seconds: 0.1).contains(.shieldPopped))
        #expect(world.hearts == 3)
        #expect(!world.hasShield)
    }

    @Test func starMakesInvulnerable() {
        var world = GameWorld(level: emptyLevel {
            $0.add(.star, 500, 480)
            $0.hazards = [hazard(.shark, at: Vec2(500, 480))]
        })
        run(&world, seconds: 1)
        #expect(world.hearts == 3)
    }

    @Test func netSlowsDown() {
        var world = GameWorld(level: emptyLevel { $0.addNet(500, bottomY: 300) })
        run(&world, seconds: 0.1)
        #expect(world.isTangled)
    }

    @Test func losingAllHeartsContinuesAtTheCheckpoint() {
        var world = GameWorld(level: emptyLevel {
            $0.checkpoints = [Vec2(700, 420)]
            $0.hazards = [hazard(.propeller, at: Vec2(1200, 480)), hazard(.propeller, at: Vec2(2400, 480))]
        })
        var events: [GameEvent] = []
        for _ in 0..<1200 where !events.contains(.respawned) {
            events += world.step(frame, input: PlayerInput(move: Vec2(1, 0)))
        }
        #expect(events.contains(.lifeLost))
        #expect(events.contains(.respawned))
        #expect(world.lives == 2)
        #expect(world.hearts == 3)
        #expect(world.position.x < 720)
    }

    @Test func runningOutOfLivesEndsTheGameButKeepsAccessories() {
        var world = GameWorld(level: emptyLevel {
            $0.add(.accessory(.crown), 500, 480)
            $0.hazards = [hazard(.propeller, at: Vec2(500, 480))]
        })
        var events: [GameEvent] = []
        for _ in 0..<6000 where world.phase != .gameOver {
            // Swim back to the propeller after every knock-back.
            let home = (Vec2(500, 480) - world.position).limited(to: 1)
            events += world.step(frame, input: PlayerInput(move: home))
        }
        #expect(world.phase == .gameOver)
        #expect(events.last == .gameOver)
        #expect(world.wardrobe.owned.contains(.crown))
    }
}

@Suite struct Photos {
    private func whalerLevel(withCamera: Bool) -> Level {
        emptyLevel {
            if withCamera { $0.add(.camera, 500, 480) }
            $0.addBoat(.whaler, 900)
            $0.addNet(1300, bottomY: 380, culprit: 0)
            $0.addFriend(.walfried, 1000, 330, says: "Danke!", afterCulprit: 0)
        }
    }

    @Test func aPhotoChasesTheWhalerAwayWithItsNetAndPropeller() {
        var world = GameWorld(level: whalerLevel(withCamera: true))
        run(&world, seconds: 0.1)
        #expect(!world.isPresent(world.level.friends[0]))
        let events = world.step(frame, input: PlayerInput(photo: true))
        #expect(events.contains(.photo(.culprit(0))))
        #expect(world.score == 500)
        #expect(world.level.hazards.allSatisfy { !world.isActive($0) })
        #expect(world.isPresent(world.level.friends[0]))
    }

    @Test func withoutCameraNothingHappens() {
        var world = GameWorld(level: whalerLevel(withCamera: false))
        #expect(world.step(frame, input: PlayerInput(photo: true)).isEmpty)
        #expect(world.caughtCulprits.isEmpty)
    }

    @Test func aFriendCountsOnlyOnce() {
        var world = GameWorld(level: emptyLevel {
            $0.add(.camera, 500, 480)
            $0.addFriend(.tilda, 600, 480, says: "Hallo")
        })
        run(&world, seconds: 0.1)
        #expect(world.step(frame, input: PlayerInput(photo: true)).contains(.photo(.friend(.tilda))))
        #expect(world.step(frame, input: PlayerInput(photo: true)).contains(.photo(.nothing)))
        #expect(world.score == 50)
    }
}

@Suite struct Venice {
    @Test func aCaughtSpeedboatIsWhereItDrivesNotWhereItStarted() {
        var world = GameWorld(level: emptyLevel {
            $0.add(.camera, 500, 480)
            // Starts far away and is close after half a period.
            $0.addBoat(.speedboat, 2000, distance: -1500, period: 8)
        })
        run(&world, seconds: 0.1)
        #expect(world.photoTarget == .nothing)
        run(&world, seconds: 3.9)
        #expect(world.photoTarget == .culprit(0))
    }

    @Test func thePropellerStaysAtTheStern() {
        let level = emptyLevel { $0.addBoat(.vaporetto, 1000, distance: 800, period: 16) }
        let boat = level.boats[0]
        let propeller = level.hazards[0]
        // Right in the first half of the period, left in the second.
        #expect(propeller.position(at: 4).x < boat.x(at: 4) - 100)
        #expect(propeller.position(at: 12).x > boat.x(at: 12) + 100)
        for time in stride(from: 0.0, to: 16, by: 1.0 / 60) {
            let step = propeller.position(at: time + 1.0 / 60).x - propeller.position(at: time).x
            #expect(abs(step) < 20)
        }
    }

    @Test func litterSinksToTheGroundAndIsHarmlessOnceFaded() {
        let motion = Motion.sink(depth: 700, period: 10, phase: 0)
        #expect(motion.offset(at: 0).y == 0)
        #expect(abs(motion.offset(at: 9).y + 700) < 0.001)
        #expect(motion.visibility(at: 5) == 1)
        #expect(motion.visibility(at: 9.9) < 0.1)

        func hearts(startingAt phase: Double) -> Int {
            var world = GameWorld(level: emptyLevel {
                $0.hazards = [Hazard(
                    kind: .gelato, origin: Vec2(500, 480), shape: .circle(radius: 30),
                    motion: .sink(depth: 0, period: 10, phase: phase), culprit: nil
                )]
            })
            run(&world, seconds: 0.1)
            return world.hearts
        }
        #expect(hearts(startingAt: 0.5) == 2)
        #expect(hearts(startingAt: 0.98) == 3)
    }

    @Test func aPhotoStopsTheTouristsFromDroppingThings() {
        var world = GameWorld(level: emptyLevel {
            $0.add(.camera, 500, 480)
            $0.addTourBoat(1000)
        })
        run(&world, seconds: 0.1)
        #expect(world.level.hazards.count == 4)
        #expect(world.step(frame, input: PlayerInput(photo: true)).contains(.photo(.culprit(0))))
        #expect(world.level.hazards.allSatisfy { !world.isActive($0) })
    }

    @Test func theSealRestsOnAGondola() {
        var level = emptyLevel { $0.addGondola(500) }
        level.start = Vec2(500, 1050)
        var world = GameWorld(level: level)
        run(&world, seconds: 1.5)
        #expect(world.isGrounded)
    }

    @Test func theDogGetsTheBallBackOnce() {
        var world = GameWorld(level: emptyLevel {
            $0.add(.ball, 500, 480)
            $0.addFriend(.dog, 1500, 1000, says: "Wuff!", thanks: "Mein Ball!")
        })
        run(&world, seconds: 0.1)
        #expect(world.hasBall)
        #expect(world.line(of: world.level.friends[0]) == "Wuff!")
        var events: [GameEvent] = []
        for _ in 0..<300 { events += world.step(frame, input: PlayerInput(move: Vec2(1, 0))) }
        #expect(events.count { $0 == .ballReturned } == 1)
        #expect(!world.hasBall && world.happyFriends.contains(.dog))
        #expect(world.score == GameWorld.Rules.ballPoints)
        #expect(world.line(of: world.level.friends[0]) == "Mein Ball!")
    }
}

@Suite struct Norway {
    @Test func thePuffinKnitsOnlyWithAllThreeColours() {
        func play(_ colours: [WoolColor]) -> (world: GameWorld, events: [GameEvent]) {
            var world = GameWorld(level: emptyLevel {
                for colour in colours { $0.add(.wool(colour), 500, 480) }
                $0.addFriend(.puffin, 1500, 1000, says: "Wolle?", thanks: "Fertig!")
            })
            let events = run(&world, seconds: 5, move: Vec2(1, 0))
            return (world, events)
        }
        let some = play([.red, .blue])
        #expect(!some.events.contains(.thanked(with: .norwegianSweater)))
        #expect(some.world.line(of: some.world.level.friends[0]) == "Wolle?")
        let all = play(WoolColor.allCases)
        #expect(all.events.count { $0 == .thanked(with: .norwegianSweater) } == 1)
        #expect(all.events.contains(.accessoryFound(.norwegianSweater)))
        #expect(all.world.line(of: all.world.level.friends[0]) == "Fertig!")
    }

    @Test func aGiftNeverHoldsTheSweater() {
        for start in 0..<20 {
            var world = GameWorld(level: emptyLevel { $0.add(.gift, 700, 480) })
            run(&world, seconds: Double(start) * frame)
            run(&world, seconds: 1, move: Vec2(1, 0))
            #expect(world.wardrobe.owned.count == 1)
            #expect(!world.wardrobe.owned.contains(.norwegianSweater))
        }
    }

    @Test func theCruiseShipBlocksTheWayUntilAPhotoFromBelowSendsItHome() {
        func world(startingAt y: Double) -> GameWorld {
            var level = emptyLevel {
                $0.add(.camera, 1_000, y)
                $0.addCruiseShip(2_000)
                $0.hazards = []
            }
            level.start = Vec2(1_000, y)
            return GameWorld(level: level)
        }
        var blocked = world(startingAt: 750)
        run(&blocked, seconds: 4, move: Vec2(1, 0))
        #expect(blocked.position.x < 1_360)
        #expect(blocked.photoTarget == .nothing)

        var diver = world(startingAt: 480)
        run(&diver, seconds: 3, move: Vec2(1, 0))
        run(&diver, seconds: 1, move: Vec2(0, 1))
        #expect(diver.position.y < 620)
        #expect(diver.step(frame, input: PlayerInput(photo: true)).contains(.photo(.culprit(0))))
        run(&diver, seconds: 1, move: Vec2(0, 1))
        #expect(diver.position.y > 800)
    }

    @Test func iceRumblesFallsFloatsAndMelts() {
        let motion = Motion.calve(height: 300, depth: 260, period: 10, phase: 0)
        #expect(motion.isWarning(at: 1) && motion.offset(at: 1).y == 300)
        #expect(!motion.isWarning(at: 4))
        #expect(abs(motion.offset(at: 4.6).y + 260) < 1)
        #expect(abs(motion.offset(at: 7).y) < 1)
        #expect(motion.visibility(at: 8) == 1 && motion.visibility(at: 9.9) < 0.1)
        // Never jumps while it can be seen.
        for time in stride(from: 0.0, to: 9.9, by: frame) {
            #expect(abs(motion.offset(at: time + frame).y - motion.offset(at: time).y) < 20)
        }
    }

    @Test func aWaterfallPushesDown() {
        var level = emptyLevel { $0.addWaterfall(500) }
        level.start = Vec2(500, 750)
        var world = GameWorld(level: level)
        run(&world, seconds: 1)
        #expect(world.position.y < 550)
    }

    @Test func theSealRestsOnAPier() {
        var level = emptyLevel { $0.addPier(500) }
        level.start = Vec2(500, 1050)
        var world = GameWorld(level: level)
        run(&world, seconds: 1.5)
        #expect(world.isGrounded)
    }
}

@Suite struct Reef {
    @Test func aCoralGetsItsColoursBackOnce() {
        var world = GameWorld(level: emptyLevel { $0.addCoral(800) })
        #expect(run(&world, seconds: 0.5).isEmpty)
        #expect(world.revivedCorals.isEmpty)
        let events = run(&world, seconds: 1, move: Vec2(0.7, -0.7)) + run(&world, seconds: 0.5, move: Vec2(-1, 0))
        #expect(events.count { $0 == .coralRevived(0) } == 1)
        #expect(world.score == GameWorld.Rules.coralPoints)
    }

    @Test func theDugongWaitsUntilEnoughCoralsAreColourful() {
        func world(corals: Int) -> GameWorld {
            GameWorld(level: emptyLevel { level in
                level.start = Vec2(700, 200)
                for _ in 0..<corals { level.addCoral(700) }
                for _ in corals..<10 { level.addCoral(3_500) }
                level.addFriend(.dugong, 900, 300, says: "Oh …", thanks: "So … bunt!")
            })
        }
        var tooFew = world(corals: 6)
        run(&tooFew, seconds: 0.5)
        #expect(!tooFew.wardrobe.owned.contains(.mermaidTail))
        #expect(tooFew.line(of: tooFew.level.friends[0]) == "Oh …")
        var enough = world(corals: 7)
        let events = run(&enough, seconds: 0.5)
        #expect(events.count { $0 == .thanked(with: .mermaidTail) } == 1)
        #expect(events.count { $0 == .reefRevived } == 1)
        #expect(enough.wardrobe.owned.contains(.mermaidTail))
        #expect(enough.line(of: enough.level.friends[0]) == "So … bunt!")
    }

    @Test func aClamOnlyGivesItsPearlWhileOpen() {
        var world = GameWorld(level: emptyLevel { level in
            level.addClam(.pearl, 500, period: 4, phase: 0.65)
            level.start = level.collectibles[0].position
        })
        #expect(run(&world, seconds: 1).isEmpty)
        #expect(run(&world, seconds: 1).contains(.collected(.pearl, at: world.level.collectibles[0].position)))
        #expect(world.score == GameWorld.Rules.pearlPoints)
    }

    @Test func aHammerheadWarnsBeforeItDartsAndComesBack() {
        let motion = Motion.lunge(distance: -600, period: 10, phase: 0)
        #expect(!motion.isWarning(at: 1) && motion.isWarning(at: 2) && motion.isWarning(at: 3.3))
        #expect(motion.offset(at: 3.3).x == 0 && !motion.isWarning(at: 3.5))
        #expect(abs(motion.offset(at: 4.7).x + 600) < 1)
        #expect(motion.heading(at: 4) == -1 && motion.heading(at: 7) == 1)
        #expect(abs(motion.offset(at: 9.99).x) < 1)
    }

    @Test func anAnchorRattlesFallsAndIsPulledUp() {
        let motion = Motion.plunge(depth: 500, period: 10, phase: 0)
        #expect(motion.offset(at: 3) == .zero && motion.isWarning(at: 3))
        #expect(abs(motion.offset(at: 5).y + 500) < 1 && !motion.isWarning(at: 5))
        #expect(abs(motion.offset(at: 9.99).y) < 1)
    }

    @Test func aPhotoStopsTheAnchor() {
        var world = GameWorld(level: emptyLevel { level in
            level.add(.camera, 500, 480)
            level.addReefBoat(900)
        })
        run(&world, seconds: 0.1)
        #expect(world.photoTarget == .culprit(0))
        _ = world.step(frame, input: PlayerInput(photo: true))
        #expect(world.level.hazards.allSatisfy { !world.isActive($0) })
    }

    @Test func theWhaleSharkCanBePhotographedWhereItSwimsAlong() {
        var world = GameWorld(level: emptyLevel { level in
            level.zones = [Zone(name: "Ritt", startX: 0, escort: .whaleShark), Zone(name: "Ende", startX: 3_000)]
            level.add(.camera, 500, 480)
        })
        run(&world, seconds: 0.1)
        // It has only just set off.
        #expect(world.photoTarget == .nothing)
        run(&world, seconds: 2, move: Vec2(1, 0))
        #expect(world.photoTarget == .friend(.whaleShark))
        _ = world.step(frame, input: PlayerInput(photo: true))
        #expect(world.photoTarget == .nothing)
    }
}
