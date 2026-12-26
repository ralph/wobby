import SpriteKit
import WobbyCore

/// Animals that swim along with the seal for a while. Only there to look nice.
final class EscortSchool: SKNode {
    private struct Member {
        let sprite: SKSpriteNode
        /// Its place in the school, relative to the seal, and its height in the sea.
        let place: CGPoint
        /// Shifts its movements, so that they take turns.
        let phase: Double
    }

    private var escort: Escort?
    private var members: [Member] = []
    private static let leapPeriod = 5.5
    private static let leapShare = 0.22

    /// Lets the school join, follow and, once its part of the level is over, swim ahead and away.
    func update(_ world: GameWorld, deltaTime: TimeInterval) {
        let expected = world.level.feature(\.escort, at: world.position.x)
        if members.isEmpty {
            guard let expected else { return }
            gather(expected, around: world.position.x)
        }
        guard let escort else { return }
        let isLeaving = escort != expected
        for member in members { swim(member, of: escort, in: world, isLeaving: isLeaving, deltaTime: deltaTime) }
        if isLeaving, members.allSatisfy({ abs($0.sprite.position.x - world.position.x) > 1_500 }) {
            removeAllChildren()
            members = []
        }
    }

    private func gather(_ escort: Escort, around x: Double) {
        self.escort = escort
        members = escort.places.enumerated().map { index, place in
            let sprite = SKSpriteNode(art: escort.artName, width: escort.width)
            sprite.position = CGPoint(x: x + place.x - 1_500, y: place.y)
            addChild(sprite)
            return Member(sprite: sprite, place: place, phase: Double(index) * 0.37)
        }
    }

    private func swim(
        _ member: Member, of escort: Escort, in world: GameWorld, isLeaving: Bool, deltaTime: TimeInterval
    ) {
        let sprite = member.sprite
        let old = sprite.position
        let share = (world.time / Self.leapPeriod + member.phase).truncatingRemainder(dividingBy: 1)
        let isLeaping = escort == .salmon && share < Self.leapShare
        let target = CGPoint(
            x: world.position.x + member.place.x + (isLeaving ? 2_600 : 0),
            y: isLeaping
                ? Level.surfaceY - 170 + 330 * sin(share / Self.leapShare * .pi)
                : member.place.y + 18 * sin(world.time * escort.pace / 5.5 + member.phase * 9)
        )
        sprite.position.x += (target.x - old.x) * min(deltaTime * 1.6, 1)
        sprite.position.y += (target.y - old.y) * min(deltaTime * (isLeaping ? 9 : 2.5), 1)
        if escort == .salmon {
            let isAbove = sprite.position.y > Level.surfaceY
            sprite.texture = .art(isAbove ? "salmonLeap" : "salmon")
            if isAbove != (old.y > Level.surfaceY) { splash(at: sprite.position.x) }
        }
        let steepness = (sprite.position.y - old.y) / max(deltaTime, 0.001) / 420
        let wiggle = escort.wiggle * sin(world.time * escort.pace + member.phase * 20)
        sprite.zRotation += (atan(steepness) + wiggle - sprite.zRotation) * min(deltaTime * 8, 1)
    }

    private func splash(at x: CGFloat) {
        let drops = SKEmitterNode.burst(.bubble, count: 8, color: .white)
        drops.position = CGPoint(x: x, y: Level.surfaceY)
        addChild(drops)
    }
}

extension Escort {
    fileprivate var artName: String {
        switch self {
        case .salmon: "salmon"
        case .hatchlings: "hatchling"
        case .whaleShark: "whaleShark"
        }
    }

    fileprivate var width: CGFloat {
        switch self {
        case .salmon: 150
        case .hatchlings: 96
        case .whaleShark: 1_150
        }
    }

    fileprivate var places: [CGPoint] {
        switch self {
        case .salmon: [
            CGPoint(x: -430, y: 640), CGPoint(x: -260, y: 330), CGPoint(x: -90, y: 720), CGPoint(x: 150, y: 270),
            CGPoint(x: 300, y: 660), CGPoint(x: 480, y: 420), CGPoint(x: 640, y: 700),
        ]
        case .hatchlings: [
            CGPoint(x: -380, y: 420), CGPoint(x: -250, y: 700), CGPoint(x: -120, y: 260), CGPoint(x: 190, y: 640),
            CGPoint(x: 330, y: 330), CGPoint(x: 450, y: 560),
        ]
        case .whaleShark: [CGPoint(x: 90, y: 560)]
        }
    }

    /// How fast and how far the body wiggles. Little ones paddle hastily, giants glide.
    fileprivate var pace: Double { self == .whaleShark ? 2.2 : 11 }
    fileprivate var wiggle: Double { self == .whaleShark ? 0.025 : 0.06 }
}
