import GameController
import UIKit
import WobbyCore

/// A button by meaning, not by device.
enum Button: Hashable {
    case up, down, left, right
    case dash, photo, pause
}

/// Merges controllers, Siri Remote, keyboard and touch controls into one picture per frame.
final class InputReader {
    struct Frame {
        var move = Vec2.zero
        /// Buttons that went down since the last frame.
        var pressed: Set<Button> = []
    }

    /// Set by the on-screen controls.
    var touchMove = Vec2.zero
    /// Pressed since the last frame, even if already released again.
    private var tapped: Set<Button> = []
    private var held: Set<Button> = []
    private var heldKeys: Set<Button> = []

    /// True while the player uses the screen, false after the last input came from a controller or keyboard.
    private(set) var isTouchInUse = UIDevice.current.userInterfaceIdiom != .tv

    func touch(_ button: Button) { tapped.insert(button) }

    func screenWasTouched() { isTouchInUse = true }

    /// Forgets everything held, so a button pressed in one scene does not act in the next one.
    func reset() {
        touchMove = .zero
        tapped = []
        held = Set(Button.allButtons)
    }

    func nextFrame() -> Frame {
        var frame = Frame(move: touchMove)
        var now = heldKeys
        for controller in GCController.controllers() {
            if let pad = controller.extendedGamepad {
                read(stick: pad.leftThumbstick, into: &frame, held: &now)
                read(stick: pad.dpad, into: &frame, held: &now)
                if pad.buttonA.isPressed || pad.rightTrigger.isPressed { now.insert(.dash) }
                if pad.buttonX.isPressed || pad.buttonY.isPressed || pad.buttonB.isPressed { now.insert(.photo) }
                if pad.buttonMenu.isPressed { now.insert(.pause) }
            } else if let remote = controller.microGamepad {
                remote.allowsRotation = false
                remote.reportsAbsoluteDpadValues = false
                read(stick: remote.dpad, into: &frame, held: &now)
                if remote.buttonA.isPressed { now.insert(.dash) }
                if remote.buttonX.isPressed { now.insert(.photo) }
                if remote.buttonMenu.isPressed { now.insert(.pause) }
            }
        }
        if frame.move == .zero {
            frame.move = Vec2(
                (now.contains(.right) ? 1 : 0) - (now.contains(.left) ? 1 : 0),
                (now.contains(.up) ? 1 : 0) - (now.contains(.down) ? 1 : 0)
            ).limited(to: 1)
        }
        if !now.isEmpty { isTouchInUse = false }
        frame.pressed = now.subtracting(held).union(tapped)
        held = now
        tapped = []
        return frame
    }

    private func read(stick: GCControllerDirectionPad, into frame: inout Frame, held: inout Set<Button>) {
        let value = Vec2(Double(stick.xAxis.value), Double(stick.yAxis.value))
        guard value.length > 0.2 else { return }
        frame.move = value.limited(to: 1)
        if value.x > 0.6 { held.insert(.right) }
        if value.x < -0.6 { held.insert(.left) }
        if value.y > 0.6 { held.insert(.up) }
        if value.y < -0.6 { held.insert(.down) }
    }

    // MARK: Keyboard and remote presses

    /// Returns false if none of the presses means anything to the game.
    func pressesBegan(_ presses: Set<UIPress>) -> Bool {
        let buttons = presses.compactMap(Self.button)
        heldKeys.formUnion(buttons)
        // On Apple TV the same press may already have been read from the controller.
        tapped.formUnion(Set(buttons).subtracting(held))
        if !buttons.isEmpty { isTouchInUse = false }
        return !buttons.isEmpty
    }

    func pressesEnded(_ presses: Set<UIPress>) -> Bool {
        let buttons = presses.compactMap(Self.button)
        heldKeys.subtract(buttons)
        return !buttons.isEmpty
    }

    private static func button(for press: UIPress) -> Button? {
        switch press.type {
        case .upArrow: return .up
        case .downArrow: return .down
        case .leftArrow: return .left
        case .rightArrow: return .right
        case .select: return .dash
        case .playPause: return .photo
        case .menu: return .pause
        default: break
        }
        switch press.key?.keyCode {
        case .keyboardUpArrow, .keyboardW: return .up
        case .keyboardDownArrow, .keyboardS: return .down
        case .keyboardLeftArrow, .keyboardA: return .left
        case .keyboardRightArrow, .keyboardD: return .right
        case .keyboardSpacebar, .keyboardReturnOrEnter: return .dash
        case .keyboardF: return .photo
        case .keyboardEscape, .keyboardP: return .pause
        default: return nil
        }
    }
}

extension Button {
    fileprivate static let allButtons: [Button] = [.up, .down, .left, .right, .dash, .photo, .pause]
}
