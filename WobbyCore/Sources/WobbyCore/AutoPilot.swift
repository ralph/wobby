import Foundation

/// Plays the game by trying a few moves on a copy of the world and picking the best one.
///
/// Used by tests to prove that the level can be finished, and by the app's demo mode.
public struct AutoPilot: Sendable {
    private var plan = PlayerInput()
    private var nextThought = 0.0
    private var bestX = 0.0
    private var lastProgress = 0.0
    /// Way around an obstacle, tried when there was no progress for a while: first below it, then above.
    private var detourUntil = 0.0
    private var detourY = Self.highDetour

    private static let lowDetour = 210.0
    private static let highDetour = 720.0

    public init() {}

    public mutating func input(for world: GameWorld) -> PlayerInput {
        if world.position.x > bestX + 20 {
            bestX = world.position.x
            lastProgress = world.time
        } else if world.time - lastProgress > 4 {
            detourY = detourY == Self.lowDetour ? Self.highDetour : Self.lowDetour
            detourUntil = world.time + 3
            lastProgress = world.time
        }
        guard world.time >= nextThought else { return PlayerInput(move: plan.move) }
        nextThought = world.time + 0.15

        let treasures = world.level.collectibles.enumerated().filter { index, item in
            item.position.x > world.position.x - 250
                && item.position.x < world.position.x + 1500
                && world.isAvailable(index)
        }
        let corals = world.level.corals.enumerated().filter { index, coral in
            abs(coral.x - world.position.x - 600) < 900 && !world.revivedCorals.contains(index)
        }
        let rated = Self.moves.map {
            (move: $0, value: rate($0, in: world, treasures: treasures, corals: corals))
        }
        plan = rated.max { $0.value < $1.value }?.move ?? PlayerInput(move: Vec2(1, 0))
        if world.photoTarget != .nothing { plan.photo = true }
        return plan
    }

    private static let moves: [PlayerInput] = {
        let swims = (0..<12).map { index in
            let angle = Double(index) / 12 * 2 * Double.pi
            return PlayerInput(move: Vec2(cos(angle), sin(angle)))
        }
        return swims + [PlayerInput(move: Vec2(0.6, 0.8), dash: true), PlayerInput(move: Vec2(1, 0), dash: true)]
    }()

    private func rate(
        _ move: PlayerInput, in world: GameWorld, treasures: [(offset: Int, element: Collectible)],
        corals: [(offset: Int, element: Vec2)]
    ) -> Double {
        var future = world
        var input = move
        for _ in 0..<24 {
            _ = future.step(1.0 / 30, input: input)
            input.dash = false
        }
        let progress = future.position.x - world.position.x
        let hits = Double(world.hearts - future.hearts) + (world.lives > future.lives ? 5 : 0)
            + (world.hasShield && !future.hasShield ? 0.7 : 0)
        if world.time < detourUntil {
            return progress - abs(future.position.y - detourY) - hits * 2000
        }
        // Must outweigh the jump in distance to the next treasure, or the bot would hover next to this one.
        let loot = Double(future.collected.count - world.collected.count) * 300
            + (future.hasCamera && !world.hasCamera ? 1500 : 0) + (future.hasBall && !world.hasBall ? 1500 : 0)
            + Double(future.wool.count - world.wool.count) * 1500
            + Double(future.revivedCorals.count - world.revivedCorals.count) * 300
        let coralDistance = corals.lazy
            .filter { !future.revivedCorals.contains($0.offset) }
            .map { max($0.element.distance(to: future.position) - GameWorld.Rules.coralRange, 0) }
            .min()
        let treasureDistance = treasures.lazy
            .filter { !future.collected.contains($0.offset) }
            .map { treasure in
                // Key things are worth a longer way.
                treasure.element.position.distance(to: future.position) - (treasure.element.kind.isKey ? 800 : 0)
            }
            .min()
        let distance = [coralDistance, treasureDistance].compactMap(\.self).min()
        // With no treasure in sight only the way forward counts.
        let pull = distance.map { progress * 0.2 - $0 } ?? progress
        return pull + loot - hits * 2000 - (move.dash ? 60 : 0)
    }
}
