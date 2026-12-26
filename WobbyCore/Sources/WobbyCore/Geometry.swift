import Foundation

/// A point or direction in level space. Y points up, one unit is one point at scene scale 1.
public struct Vec2: Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static let zero = Vec2(0, 0)

    public var length: Double { (x * x + y * y).squareRoot() }

    /// Same direction with length 1, or zero if there is no direction.
    public var normalized: Vec2 {
        let length = length
        return length > 0 ? self * (1 / length) : .zero
    }

    /// Shortens the vector to `maximum` if it is longer.
    public func limited(to maximum: Double) -> Vec2 {
        length > maximum ? normalized * maximum : self
    }

    /// Pulls a direction that is nearly horizontal or vertical onto that axis. Thumbs rarely hit it exactly.
    /// Diagonals stay as they are and everything between moves smoothly.
    public var steadied: Vec2 {
        guard self != .zero else { return .zero }
        let quarter = Double.pi / 2
        let straightRange = Double.pi / 12
        let angle = atan2(y, x)
        let axis = (angle / quarter).rounded()
        let offset = angle - axis * quarter
        guard abs(offset) > straightRange else {
            let directions = [Vec2(1, 0), Vec2(0, 1), Vec2(-1, 0), Vec2(0, -1)]
            return directions[(Int(axis) + 4) % 4] * length
        }
        let half = quarter / 2
        let share = (abs(offset) - straightRange) / (half - straightRange)
        let steady = axis * quarter + (offset < 0 ? -share : share) * half
        return Vec2(cos(steady), sin(steady)) * length
    }

    public func distance(to other: Vec2) -> Double { (self - other).length }

    public static func + (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x + b.x, a.y + b.y) }
    public static func - (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x - b.x, a.y - b.y) }
    public static func * (a: Vec2, factor: Double) -> Vec2 { Vec2(a.x * factor, a.y * factor) }
    public static func += (a: inout Vec2, b: Vec2) { a = a + b }
}

/// An axis-aligned box described by its centre and half extents.
public struct Box: Equatable, Sendable {
    public var center: Vec2
    public var half: Vec2

    public init(center: Vec2, half: Vec2) {
        self.center = center
        self.half = half
    }

    public func contains(_ point: Vec2) -> Bool {
        abs(point.x - center.x) <= half.x && abs(point.y - center.y) <= half.y
    }

    /// The point inside the box that is closest to `point`.
    public func closestPoint(to point: Vec2) -> Vec2 {
        Vec2(
            min(max(point.x, center.x - half.x), center.x + half.x),
            min(max(point.y, center.y - half.y), center.y + half.y)
        )
    }
}

/// Collision outline of a hazard, relative to its position.
public enum Shape: Equatable, Sendable {
    case circle(radius: Double)
    case box(half: Vec2)

    func touches(circleAt center: Vec2, radius: Double, position: Vec2) -> Bool {
        switch self {
        case .circle(let own):
            return center.distance(to: position) < own + radius
        case .box(let half):
            return Box(center: position, half: half).closestPoint(to: center).distance(to: center) < radius
        }
    }
}
