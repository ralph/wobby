extension Level {
    /// „Der Weg zum Fest“ – seven short zones, each introducing one idea.
    public static let wayToTheParty: Level = {
        var level = Level(length: 17_800, start: Vec2(260, 480), goalX: 17_050)
        level.addSealBay()
        level.addKelpForest()
        level.addLitterWhirl()
        level.addWhalers()
        level.addFastLane()
        level.addSharkReef()
        level.addPartyIsland()
        return level
    }()

    private mutating func addSealBay() {
        zones.append(Zone(name: "Robbenbucht", startX: 0))
        addFriend(.robbie, 560, Level.seabedY + 70, says: "Hallo! Schwimm den Fischen nach! Ich komm gleich … ups.")
        addFish(from: Vec2(620, 480), to: Vec2(1000, 480), count: 5)
        addFish(.striped, from: Vec2(1080, 560), to: Vec2(1400, 740), count: 4)
        addFloe(1180)
        // The first jump: fish arc out of the water, the crown waits at the top.
        addFish(from: Vec2(1490, 880), to: Vec2(1790, 880), count: 4, arc: 110)
        add(.accessory(.crown), 1640, 1045)
        add(.shell, 1250, 200)
        add(.shell, 1960, 190)
        addRock(1600, height: 190)
        addFish(from: Vec2(1880, 420), to: Vec2(2160, 420), count: 4)
    }

    private mutating func addKelpForest() {
        zones.append(Zone(name: "Tangwald", startX: 2_300, isKelpForest: true))
        addFish(from: Vec2(2400, 300), to: Vec2(2720, 300), count: 5)
        addNet(2900, bottomY: 480)
        addFish(.striped, from: Vec2(2820, 250), to: Vec2(3060, 250), count: 4)
        addRock(3250, height: 230)
        add(.shell, 3250, 420)
        addFriend(.tilda, 3520, 560, says: "Langsam, Kind. Nimm meine Schutzblase mit.")
        add(.shield, 3700, 560)
        addNet(3980, bottomY: 420)
        add(.gift, 3990, 210)
        addFloe(4260, halfWidth: 210)
        addFish(from: Vec2(4120, 960), to: Vec2(4400, 960), count: 4)
        add(.shell, 4260, 700)
        addFish(.striped, from: Vec2(4300, 400), to: Vec2(4620, 560), count: 5)
    }

    private mutating func addLitterWhirl() {
        addCheckpoint(4_800, robbieSays: "Puh, hier hat jemand nicht aufgeräumt. Bloß nicht anfassen!")
        zones.append(Zone(name: "Müllstrudel", startX: 4_900))
        addLitter(.plasticBag, 5200, 560)
        addFish(from: Vec2(5120, 320), to: Vec2(5420, 320), count: 5)
        addLitter(.bottle, 5560, 330, sway: Vec2(60, 30))
        addFish(.striped, from: Vec2(5480, 640), to: Vec2(5780, 640), count: 5)
        addFriend(.karlo, 5820, Level.seabedY + 45, says: "Tüten! Flaschen! Bin ich hier die Müllabfuhr? … Na gut, ja.")
        addLitter(.sixPackRing, 5980, 600, sway: Vec2(30, 90))
        add(.heart, 6080, 300)
        addLitter(.crispPacket, 6330, 380, sway: Vec2(70, 40))
        add(.accessory(.sunglasses), 6330, 210)
        addLitter(.plasticBag, 6620, 620, sway: Vec2(50, 80))
        addFish(from: Vec2(6480, 480), to: Vec2(6800, 340), count: 5)
        add(.shell, 6640, 200)
        add(.camera, 7060, 480)
    }

    private mutating func addWhalers() {
        addCheckpoint(7_300, robbieSays: "Eine Kamera! Knips die Walfänger, das mögen die gar nicht!")
        zones.append(Zone(name: "Walfänger", startX: 7_450))
        addFish(from: Vec2(7500, 420), to: Vec2(7820, 300), count: 5)
        addBoat(.whaler, 8200)
        addNet(8620, bottomY: 380, culprit: 0)
        add(.shell, 8620, 560)
        addFriend(.walfried, 9040, 330, says: "Danke, kleine Robbe! Das Paket ist für dich.", afterCulprit: 0)
        add(.gift, 9040, 600)
        addBoat(.motorboat, 9440)
        addFish(.striped, from: Vec2(9240, 440), to: Vec2(9640, 440), count: 6)
        addRock(9560, height: 210, kind: .stones)
        addBoat(.whaler, 10_100)
        addHook(9840, 480)
        addFish(from: Vec2(9960, 300), to: Vec2(10_360, 300), count: 6)
        add(.shell, 10_560, 640)
    }

    private mutating func addFastLane() {
        addCheckpoint(10_750, robbieSays: "Festhalten! Hier geht's ab wie auf der Rutsche!")
        zones.append(Zone(name: "Schnellschwimmstrecke", startX: 10_900))
        currents.append(Current(box: Box(center: Vec2(12_350, 480), half: Vec2(1450, 260)), push: Vec2(330, 0)))
        add(.star, 11_050, 480)
        for index in 0..<4 {
            let x = 11_200 + Double(index) * 620
            addFish(index.isMultiple(of: 2) ? .golden : .striped,
                    from: Vec2(x, 480), to: Vec2(x + 520, 480), count: 7, arc: index.isMultiple(of: 2) ? 170 : -170)
        }
        add(.shell, 11_800, 320)
        add(.shell, 12_420, 640)
        add(.shell, 13_040, 320)
        add(.accessory(.shellNecklace), 13_500, 480)
        addLitter(.bottle, 12_750, 700, sway: Vec2(20, 20))
    }

    private mutating func addSharkReef() {
        addCheckpoint(13_900, robbieSays: "Pssst. Die Haie haben heute schlechte Laune. Wie jeden Tag.")
        zones.append(Zone(name: "Hai-Riff", startX: 14_050))
        addShark(14_200, 620, distance: 520, period: 9)
        addFish(from: Vec2(14_200, 300), to: Vec2(14_600, 300), count: 6)
        addRock(14_850, height: 250)
        add(.gift, 14_850, 440)
        addHook(15_120, 560)
        addShark(15_250, 330, distance: 560, period: 8, phase: 0.4)
        addFish(.striped, from: Vec2(15_300, 640), to: Vec2(15_740, 640), count: 6)
        add(.shell, 15_560, 190)
        add(.heart, 15_950, 480)
        addFloe(16_100)
        add(.accessory(.tutu), 16_100, 960)
        addHook(16_320, 420)
        add(.shell, 16_420, 220)
    }

    private mutating func addPartyIsland() {
        zones.append(Zone(name: "Eisinsel", startX: 16_500))
        addFish(from: Vec2(16_560, 560), to: Vec2(16_960, 740), count: 6)
    }
}
