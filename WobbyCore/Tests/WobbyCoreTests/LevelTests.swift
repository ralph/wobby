import Testing
@testable import WobbyCore

@Suite struct LevelTests {
    /// Swims through the whole level and returns the final state plus everything that happened.
    private func playThrough(_ level: Level, limit: Double = 240) -> (world: GameWorld, events: [GameEvent]) {
        var world = GameWorld(level: level)
        var pilot = AutoPilot()
        var events: [GameEvent] = []
        while world.time < limit, world.phase != .finished, world.phase != .gameOver {
            events += world.step(1.0 / 60, input: pilot.input(for: world))
        }
        return (world, events)
    }

    @Test(arguments: LevelID.allCases) func canBeFinishedWithTimeAndLivesToSpare(id: LevelID) {
        let level = id.level
        let (world, events) = playThrough(level)
        let hits = events.count { if case .hurt = $0 { true } else { false } }
        print("Bot \(id): \(Int(world.time)) s, score \(world.score), fish \(world.fish), shells \(world.shells), "
            + "hits \(hits), lives \(world.lives), whalers \(world.chasedWhalers.count), rating \(world.rating), "
            + "accessories \(world.wardrobe.owned.count), x \(Int(world.position.x))")
        #expect(world.phase == .finished)
        #expect(world.lives >= 2)
        #expect(world.chasedWhalers.count == level.whalerCount)
        #expect(events.count { if case .zoneEntered = $0 { true } else { false } } == level.zones.count)
    }

    @Test(arguments: LevelID.allCases) func treasuresAreNotInsideSolids(id: LevelID) {
        let level = id.level
        for item in level.collectibles {
            for solid in level.solids {
                #expect(!solid.box.contains(item.position), "\(item.kind) at \(item.position)")
            }
        }
    }

    @Test(arguments: LevelID.allCases) func checkpointsAreSafePlaces(id: LevelID) {
        let level = id.level
        for checkpoint in level.checkpoints {
            for hazard in level.hazards {
                for time in stride(from: 0.0, to: 20, by: 0.25) {
                    #expect(!hazard.shape.touches(
                        circleAt: checkpoint, radius: GameWorld.Rules.sealRadius + 40, position: hazard.position(at: time)
                    ))
                }
            }
            #expect(level.solids.allSatisfy { !$0.box.contains(checkpoint) })
        }
    }

    @Test(arguments: LevelID.allCases) func everythingLiesInsideTheLevel(id: LevelID) {
        let level = id.level
        for item in level.collectibles {
            #expect(item.position.x < level.goalX + 100)
            #expect((Level.seabedY + 40...Level.surfaceY + 220).contains(item.position.y))
        }
        #expect(level.checkpoints.map(\.x) == level.checkpoints.map(\.x).sorted())
    }

    @Test func darknessFadesBetweenZones() {
        let level = Level.lanternNight
        #expect(level.isNight && !Level.wayToTheParty.isNight)
        var last = level.darkness(at: 0)
        for x in stride(from: 0.0, through: level.length, by: 10) {
            let now = level.darkness(at: x)
            #expect(abs(now - last) < 0.02)
            #expect((0...0.9).contains(now))
            last = now
        }
        #expect(Level.wayToTheParty.darkness(at: 9000) == 0)
    }

    @Test func aLevelOpensAfterTheOneBefore() {
        #expect(LevelID.wayToTheParty.isOpen(finished: []))
        #expect(!LevelID.lanternNight.isOpen(finished: []))
        #expect(LevelID.lanternNight.isOpen(finished: [.wayToTheParty]))
        #expect(LevelID.wayToTheParty.next == .lanternNight)
        #expect(LevelID.lanternNight.next == nil)
    }
}
