import Foundation
import Testing
@testable import WobbyCore

@Suite struct SavedProgressTests {
    private func progress(_ accessories: [Accessory] = [], wearing worn: [Accessory] = [], scores: [String: Int] = [:]) -> SavedProgress {
        var progress = SavedProgress()
        accessories.forEach { progress.wardrobe.unlock($0) }
        worn.forEach { progress.wardrobe.wear($0, on: .wobby) }
        progress.bestScores = scores
        return progress
    }

    private func shared(_ progress: SavedProgress) -> SharedProgress {
        var shared = SharedProgress()
        shared.add(progress, replacingOutfits: true)
        return shared
    }

    @Test func mergingKeepsTheBestOfBothDevices() {
        var phone = progress([.crown], scores: ["wayToTheParty": 900, "lanternNight": 100])
        phone.merge(shared(progress([.scarf], scores: ["wayToTheParty": 500, "lanternNight": 300, "venice": 50])))
        #expect(phone.wardrobe.owned == [.crown, .scarf])
        #expect(phone.bestScores == ["wayToTheParty": 900, "lanternNight": 300, "venice": 50])
        #expect(phone.isOpen(.norway))
    }

    @Test func aNewDeviceTakesOverTheOutfit() {
        var tablet = SavedProgress()
        tablet.merge(shared(progress([.crown, .tutu], wearing: [.crown])))
        #expect(tablet.wardrobe.outfit(of: .wobby) == [.crown])
    }

    @Test func aDressedSealKeepsHerOutfit() {
        var phone = progress([.crown], wearing: [.crown])
        phone.merge(shared(progress([.bow], wearing: [.bow])))
        #expect(phone.wardrobe.outfit(of: .wobby) == [.crown])
        // Taken off on purpose is an outfit, too.
        phone.wardrobe.toggle(.crown, on: .wobby)
        phone.merge(shared(progress([.bow], wearing: [.bow])))
        #expect(phone.wardrobe.outfit(of: .wobby).isEmpty)
    }

    @Test func sealAndSoundStayWithTheDevice() {
        var other = progress([.crown])
        other.seal = .marieke
        other.isSoundOn = false
        var phone = SavedProgress()
        phone.merge(shared(other))
        #expect(phone.seal == .wobby)
        #expect(phone.isSoundOn)
    }

    /// Two devices that answer each other's changes must come to rest, or they would write to iCloud forever.
    @Test func twoDevicesComeToRest() {
        var devices = [progress([.crown], wearing: [.crown], scores: ["venice": 5]), progress([.bow], wearing: [.bow], scores: ["venice": 9])]
        var cloud = shared(devices[0])
        var writes = 0
        for round in 0..<10 {
            let device = round % 2
            devices[device].merge(cloud)
            let before = cloud
            cloud.add(devices[device], replacingOutfits: false)
            if cloud != before { writes += 1 }
        }
        #expect(writes == 1)
        #expect(devices[0].wardrobe.owned == devices[1].wardrobe.owned)
        #expect(devices[0].bestScores == devices[1].bestScores)
    }

    @Test func anOlderVersionPassesOnWhatItDoesNotKnow() {
        var cloud = SharedProgress(propertyList: [
            "owned": ["crown", "spaceHelmet"], "bestScores": ["moon": 7], "outfits": ["wobby": ["spaceHelmet", "crown"]],
        ])
        var phone = SavedProgress()
        phone.merge(cloud)
        #expect(phone.wardrobe.owned == [.crown])
        #expect(phone.wardrobe.outfit(of: .wobby) == [.crown])
        cloud.add(phone, replacingOutfits: false)
        #expect(cloud.owned == ["crown", "spaceHelmet"])
        #expect(cloud.outfits["wobby"] == ["spaceHelmet", "crown"])
        #expect(cloud.bestScores["moon"] == 7)
    }

    @Test func survivesTheWayThroughICloud() throws {
        let before = shared(progress([.crown, .bow], wearing: [.bow], scores: ["venice": 12]))
        let data = try PropertyListSerialization.data(fromPropertyList: before.propertyList, format: .binary, options: 0)
        let list = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(SharedProgress(propertyList: list) == before)
        #expect(SharedProgress(propertyList: ["owned": 3, "outfits": "x"]) == SharedProgress())
    }

    @Test func readsProgressOfTheFirstVersion() throws {
        let progress = try JSONDecoder().decode(SavedProgress.self, from: Data(#"{"bestScore":420,"seal":"marieke"}"#.utf8))
        #expect(progress.bestScores == ["wayToTheParty": 420])
        #expect(progress.seal == .marieke)
    }
}
