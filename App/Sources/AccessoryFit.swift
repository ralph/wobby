import CoreGraphics
import WobbyCore

/// Where an accessory sits on the painting of a seal.
///
/// Position and width are shares of the seal's size, measured from her tail and belly. Both seals were painted
/// in the same pose, so one table fits both. Only Marieke's eyes are much bigger than Wobby's.
struct AccessoryFit {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let angle: CGFloat
    /// Bends with the seal instead of staying stiff. For clothes that cover much of her.
    var hugsBody = false

    static let ball = AccessoryFit(x: 1, y: 0.97, width: 0.18, angle: 0)

    static func of(_ accessory: Accessory, on seal: SealCharacter) -> AccessoryFit {
        switch accessory {
        case .sunglasses where seal == .marieke, .heartGlasses where seal == .marieke:
            AccessoryFit(x: 0.796, y: 0.735, width: 0.30, angle: 0)
        // The opening has to lie exactly on the eye.
        case .carnivalMask where seal == .marieke: AccessoryFit(x: 0.758, y: 0.786, width: 0.40, angle: 0)
        case .divingMask where seal == .marieke: AccessoryFit(x: 0.768, y: 0.86, width: 0.38, angle: 0)
        // Above her big eyes.
        case .headlamp where seal == .marieke: AccessoryFit(x: 0.79, y: 0.955, width: 0.25, angle: -0.01)
        case .crown: AccessoryFit(x: 0.78, y: 1.01, width: 0.18, angle: -0.1)
        case .bow: AccessoryFit(x: 0.71, y: 0.95, width: 0.18, angle: 0.31)
        case .flowerWreath: AccessoryFit(x: 0.79, y: 0.96, width: 0.25, angle: -0.21)
        case .sailorHat: AccessoryFit(x: 0.78, y: 1.02, width: 0.20, angle: -0.07)
        case .headlamp: AccessoryFit(x: 0.80, y: 0.93, width: 0.25, angle: -0.07)
        case .gondolierHat: AccessoryFit(x: 0.77, y: 0.99, width: 0.30, angle: -0.07)
        case .sunglasses, .heartGlasses: AccessoryFit(x: 0.798, y: 0.722, width: 0.262, angle: 0)
        case .carnivalMask: AccessoryFit(x: 0.75, y: 0.746, width: 0.35, angle: 0)
        // Around the neck, from the nape down to the throat.
        case .pearlNecklace: AccessoryFit(x: 0.695, y: 0.575, width: 0.31, angle: -0.95)
        case .shellNecklace: AccessoryFit(x: 0.695, y: 0.575, width: 0.32, angle: -0.95)
        case .scarf: AccessoryFit(x: 0.695, y: 0.583, width: 0.192, angle: 0.5)
        case .rainbowBracelet: AccessoryFit(x: 0.59, y: 0.29, width: 0.06, angle: 1.01)
        case .sparkleBracelet: AccessoryFit(x: 0.59, y: 0.29, width: 0.06, angle: 1.01)
        case .tutu: AccessoryFit(x: 0.34, y: 0.48, width: 0.14, angle: 0.07)
        case .norwegianSweater where seal == .marieke:
            AccessoryFit(x: 0.548, y: 0.485, width: 0.58, angle: 0, hugsBody: true)
        case .norwegianSweater: AccessoryFit(x: 0.544, y: 0.498, width: 0.561, angle: 0, hugsBody: true)
        case .divingMask: AccessoryFit(x: 0.763, y: 0.853, width: 0.339, angle: 0)
        case .sharkFin: AccessoryFit(x: 0.447, y: 0.6, width: 0.207, angle: 0)
        case .mermaidTail: AccessoryFit(x: 0.245, y: 0.503, width: 0.555, angle: 0, hugsBody: true)
        }
    }
}

extension Accessory {
    /// The accessory as it looks on the seal.
    var artName: String { "acc_" + rawValue }

    /// The accessory lying on its own. Some look different then, because their inside is visible.
    var iconName: String {
        switch self {
        case .scarf, .rainbowBracelet, .sparkleBracelet, .tutu, .norwegianSweater, .sharkFin, .mermaidTail: "icon_" + rawValue
        default: artName
        }
    }
}
