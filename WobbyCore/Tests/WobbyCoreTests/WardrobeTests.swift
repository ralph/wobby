import Foundation
import Testing
@testable import WobbyCore

@Suite struct WardrobeTests {
    @Test func onlyOwnedAccessoriesCanBeWorn() {
        var wardrobe = Wardrobe()
        wardrobe.toggle(.crown, on: .wobby)
        #expect(wardrobe.outfit(of: .wobby).isEmpty)
    }

    @Test func aSlotHoldsOneAccessory() {
        var wardrobe = Wardrobe()
        for accessory in [Accessory.crown, .bow, .tutu] {
            wardrobe.unlock(accessory)
            wardrobe.toggle(accessory, on: .wobby)
        }
        #expect(wardrobe.outfit(of: .wobby) == [.bow, .tutu])
    }

    @Test func togglingTwiceTakesItOff() {
        var wardrobe = Wardrobe()
        wardrobe.unlock(.scarf)
        wardrobe.toggle(.scarf, on: .marieke)
        wardrobe.toggle(.scarf, on: .marieke)
        #expect(wardrobe.outfit(of: .marieke).isEmpty)
    }

    @Test func eachSealHasItsOwnOutfit() {
        var wardrobe = Wardrobe()
        wardrobe.unlock(.scarf)
        wardrobe.toggle(.scarf, on: .marieke)
        #expect(wardrobe.outfit(of: .wobby).isEmpty)
    }

    @Test func survivesSavingAndLoading() throws {
        var wardrobe = Wardrobe()
        wardrobe.unlock(.crown)
        wardrobe.toggle(.crown, on: .wobby)
        let data = try JSONEncoder().encode(wardrobe)
        #expect(try JSONDecoder().decode(Wardrobe.self, from: data) == wardrobe)
    }
}
