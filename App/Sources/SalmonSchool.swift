import SpriteKit
import WobbyCore

/// Salmon that swim along with the seal for a while and leap out of the water. Only there to look nice.
final class SalmonSchool: SKNode {
    private struct Salmon {
        let sprite: SKSpriteNode
        /// Its place in the school, relative to the seal, and its height in the sea.
        let place: CGPoint
        /// Shifts its leaps, so that they take turns.
        let phase: Double
    }

    private var school: [Salmon] = []
    private static let places: [CGPoint] = [
        CGPoint(x: -430, y: 640), CGPoint(x: -260, y: 330), CGPoint(x: -90, y: 720), CGPoint(x: 150, y: 270),
        CGPoint(x: 300, y: 660), CGPoint(x: 480, y: 420), CGPoint(x: 640, y: 700),
    ]
    private static let leapPeriod = 5.5
    private static let leapShare = 0.22

    /// Lets the school join, follow and, once its part of the level is over, swim ahead and away.
    func update(_ world: GameWorld, deltaTime: TimeInterval) {
        let isHere = world.level.zone(at: world.position.x).map { world.level.zones[$0].hasSalmon } ?? false
        if school.isEmpty {
            guard isHere else { return }
            gather(around: world.position.x)
        }
        for salmon in school { swim(salmon, in: world, isLeaving: !isHere, deltaTime: deltaTime) }
        if !isHere, school.allSatisfy({ abs($0.sprite.position.x - world.position.x) > 1_500 }) {
            removeAllChildren()
            school = []
        }
    }

    private func gather(around x: Double) {
        school = Self.places.enumerated().map { index, place in
            let sprite = SKSpriteNode(art: "salmon", width: 150)
            sprite.position = CGPoint(x: x + place.x - 1_500, y: place.y)
            addChild(sprite)
            return Salmon(sprite: sprite, place: place, phase: Double(index) * 0.37)
        }
    }

    private func swim(_ salmon: Salmon, in world: GameWorld, isLeaving: Bool, deltaTime: TimeInterval) {
        let sprite = salmon.sprite
        let old = sprite.position
        let share = (world.time / Self.leapPeriod + salmon.phase).truncatingRemainder(dividingBy: 1)
        let isLeaping = share < Self.leapShare
        let target = CGPoint(
            x: world.position.x + salmon.place.x + (isLeaving ? 2_600 : 0),
            y: isLeaping
                ? Level.surfaceY - 170 + 330 * sin(share / Self.leapShare * .pi)
                : salmon.place.y + 18 * sin(world.time * 2 + salmon.phase * 9)
        )
        sprite.position.x += (target.x - old.x) * min(deltaTime * 1.6, 1)
        sprite.position.y += (target.y - old.y) * min(deltaTime * (isLeaping ? 9 : 2.5), 1)
        let isAbove = sprite.position.y > Level.surfaceY
        sprite.texture = .art(isAbove ? "salmonLeap" : "salmon")
        if isAbove != (old.y > Level.surfaceY) { splash(at: sprite.position.x) }
        let steepness = (sprite.position.y - old.y) / max(deltaTime, 0.001) / 420
        let wiggle = 0.06 * sin(world.time * 11 + salmon.phase * 20)
        sprite.zRotation += (atan(steepness) + wiggle - sprite.zRotation) * min(deltaTime * 8, 1)
    }

    private func splash(at x: CGFloat) {
        let drops = SKEmitterNode.burst(.bubble, count: 8, color: .white)
        drops.position = CGPoint(x: x, y: Level.surfaceY)
        addChild(drops)
    }
}
