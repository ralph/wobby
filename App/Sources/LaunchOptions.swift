import Foundation
import WobbyCore

/// Shortcuts for testing, passed as launch arguments. Ignored in release builds.
///
/// `-autopilot YES`  the bot plays          `-startX 7300`  begin further into the level
/// `-screen level`   skip the title screen  `-screen wardrobe -allAccessories YES`
/// `-lives 1`        start with fewer lives `-level lanternNight`  play this level
enum LaunchOptions {
    #if DEBUG
    private static let defaults = UserDefaults.standard
    static let usesAutoPilot = defaults.bool(forKey: "autopilot")
    static let startX = defaults.double(forKey: "startX")
    static let lives = defaults.object(forKey: "lives") == nil ? GameWorld.Rules.startLives : defaults.integer(forKey: "lives")
    static let level = defaults.string(forKey: "level").flatMap(LevelID.init) ?? .wayToTheParty
    #else
    static let usesAutoPilot = false
    static let startX = 0.0
    static let lives = GameWorld.Rules.startLives
    #endif

    static func firstScene(for game: GameContext) -> GameScene? {
        #if DEBUG
        if defaults.bool(forKey: "allAccessories") {
            game.savesProgress = false
            Accessory.allCases.forEach { game.progress.wardrobe.unlock($0) }
        }
        switch defaults.string(forKey: "screen") {
        case "level": return LevelScene(game: game, level: level)
        case "levels": return LevelSelectScene(game: game)
        case "wardrobe": return WardrobeScene(game: game)
        case "parents": return ParentsScene(game: game)
        default: break
        }
        #endif
        return TitleScene(game: game)
    }
}
