import Testing
@testable import WobbyCore

@Suite struct FirstLevelTests {
    private let level = Level.wayToTheParty

    /// Swims through the whole level and returns the final state plus everything that happened.
    private func playThrough(limit: Double = 240) -> (world: GameWorld, events: [GameEvent]) {
        var world = GameWorld(level: level)
        var pilot = AutoPilot()
        var events: [GameEvent] = []
        while world.time < limit, world.phase != .finished, world.phase != .gameOver {
            events += world.step(1.0 / 60, input: pilot.input(for: world))
        }
        return (world, events)
    }

    @Test func canBeFinishedWithTimeAndLivesToSpare() {
        let (world, events) = playThrough()
        let hits = events.count { if case .hurt = $0 { true } else { false } }
        print("Bot: \(Int(world.time)) s, score \(world.score), fish \(world.fish), shells \(world.shells), "
            + "hits \(hits), lives \(world.lives), whalers \(world.chasedWhalers.count), rating \(world.rating), "
            + "accessories \(world.wardrobe.owned.count), x \(Int(world.position.x))")
        #expect(world.phase == .finished)
        #expect(world.lives >= 2)
        #expect(world.chasedWhalers.count == level.whalerCount)
        #expect(events.count { if case .zoneEntered = $0 { true } else { false } } == level.zones.count)
    }

    @Test func treasuresAreNotInsideSolids() {
        for item in level.collectibles {
            for solid in level.solids {
                #expect(!solid.box.contains(item.position), "\(item.kind) at \(item.position)")
            }
        }
    }

    @Test func checkpointsAreSafePlaces() {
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

    @Test func everythingLiesInsideTheLevel() {
        for item in level.collectibles {
            #expect(item.position.x < level.goalX + 100)
            #expect((Level.seabedY + 40...Level.surfaceY + 220).contains(item.position.y))
        }
        #expect(level.checkpoints.map(\.x) == level.checkpoints.map(\.x).sorted())
    }
}
