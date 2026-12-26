import Foundation
import Testing
@testable import WobbyCore

@Suite struct SavedProgressTests {
    private func progress(_ accessories: [Accessory], wearing worn: Accessory, scores: [String: Int]) -> SavedProgress {
        var progress = SavedProgress()
        accessories.forEach { progress.wardrobe.unlock($0) }
        progress.wardrobe.wear(worn, on: .wobby)
        progress.bestScores = scores
        return progress
    }

    @Test func mergingKeepsTheBestOfBothDevices() {
        var phone = progress([.crown], wearing: .crown, scores: ["wayToTheParty": 900, "lanternNight": 100])
        phone.merge(progress([.bow], wearing: .bow, scores: ["wayToTheParty": 500, "lanternNight": 300, "venice": 50]))
        #expect(phone.wardrobe.owned == [.crown, .bow])
        #expect(phone.bestScores == ["wayToTheParty": 900, "lanternNight": 300, "venice": 50])
        #expect(phone.wardrobe.outfit(of: .wobby) == [.crown])
    }

    @Test func aNewDeviceTakesOverEverythingButSealAndSound() {
        var other = progress([.crown, .tutu], wearing: .crown, scores: ["venice": 5])
        other.seal = .marieke
        other.isSoundOn = false
        var tablet = SavedProgress()
        tablet.merge(other)
        #expect(tablet.wardrobe == other.wardrobe)
        #expect(tablet.bestScores == other.bestScores)
        #expect(tablet.seal == .wobby)
        #expect(tablet.isSoundOn)
    }

    @Test func readsProgressOfTheFirstVersion() throws {
        let progress = try JSONDecoder().decode(SavedProgress.self, from: Data(#"{"bestScore":420,"seal":"marieke"}"#.utf8))
        #expect(progress.bestScores == ["wayToTheParty": 420])
        #expect(progress.seal == .marieke)
    }
}
