extension Level {
    /// „G’day, Great Barrier Reef!“ – give the bleached corals their colours back and learn that no two sharks are alike.
    ///
    /// Corals stand on the sea floor, so the way down there is always worth it. Whoever wakes enough of them gets
    /// the mermaid tail from the dugong.
    public static let reef: Level = {
        var level = Level(place: .reef, length: 19_000, start: Vec2(260, 520), goalX: 18_250)
        level.addBeachLagoon()
        level.addCoralGarden()
        level.addAnchorBay()
        level.addCleaningStation()
        level.addSeagrassMeadow()
        level.addSharkEdge()
        level.addWhaleSharkRide()
        level.addCoralParty()
        return level
    }()

    private mutating func addBeachLagoon() {
        zones.append(Zone(name: "Strandlagune", startX: 0))
        addFriend(
            .robbie, 560, Level.seabedY + 70,
            says: "G’day! Guck mal, die Korallen sind ganz blass. Schwimm ganz nah ran!"
        )
        addFish(from: Vec2(640, 480), to: Vec2(1_000, 330), count: 5)
        addCoral(1_120)
        addCoral(1_330)
        addFish(.striped, from: Vec2(1_250, 320), to: Vec2(1_650, 320), count: 5)
        addCoral(1_720)
        add(.shell, 1_720, 420)
        addFish(from: Vec2(1_900, 700), to: Vec2(2_260, 700), count: 5, arc: 260)
        add(.camera, 2_480, 520)
    }

    private mutating func addCoralGarden() {
        zones.append(Zone(name: "Korallengarten", startX: 2_650))
        addCoral(2_760)
        addCoral(2_960)
        addCoral(3_140)
        addFriend(
            .clownfish, 3_480, Level.seabedY + 80,
            says: "Huch! Ach so, nur zwei Robben. Komm ruhig rein, es kitzelt nur ein bisschen."
        )
        addFish(from: Vec2(3_100, 560), to: Vec2(3_560, 560), count: 6, arc: 110)
        addRock(3_860, height: 230)
        addCoral(3_860, foot: Level.seabedY + 205)
        add(.accessory(.divingMask), 3_860, 640)
        addClam(.pearl, 4_200)
        addCoral(4_430)
        addJellyfish(4_620, 520, travel: 110)
        addCoral(4_640)
        addFish(.striped, from: Vec2(4_760, 330), to: Vec2(5_060, 330), count: 4)
        add(.shell, 4_900, 720)
        addCoral(5_000)
    }

    private mutating func addAnchorBay() {
        addCheckpoint(5_250, robbieSays: "Die Boote werfen ihre Anker mitten in die Korallen! Wenn es rasselt: weg da! Und Klick!")
        zones.append(Zone(name: "Ankerbucht", startX: 5_400))
        // For everybody who missed the first one.
        add(.camera, 5_430, 560)
        addCoral(5_700)
        addCoral(5_900)
        addReefBoat(6_120)
        addFish(from: Vec2(5_980, 480), to: Vec2(6_360, 480), count: 5)
        addCoral(6_150)
        add(.shell, 6_380, 200)
        addLitter(.bottle, 6_640, 470, sway: Vec2(50, 80))
        add(.shield, 6_780, 620)
        addCoral(6_880)
        addCoral(7_080)
        addReefBoat(7_330, period: 6.5, phase: 0.5)
        addClam(.gift, 7_360, period: 6)
        addFish(.striped, from: Vec2(7_220, 420), to: Vec2(7_560, 420), count: 5)
        addCoral(7_650)
        add(.heart, 7_760, 640)
    }

    private mutating func addCleaningStation() {
        addCheckpoint(7_980, robbieSays: "Hier lassen sich die Haie die Zähne putzen. Dabei halten sie ganz still. Fast alle.")
        zones.append(Zone(name: "Putzerstation", startX: 8_130))
        addCoral(8_300)
        addShark(8_350, 640, distance: 480, period: 8)
        addFish(from: Vec2(8_420, 380), to: Vec2(8_800, 380), count: 5)
        addCoral(8_620)
        addFriend(
            .cleanShark, 9_180, 420, says: "Aaaaah … nischt schtören! Bin beim Tschahnarscht."
        )
        addCoral(9_080)
        addCoral(9_320)
        add(.shell, 9_180, 720)
        addShark(9_620, 330, distance: 420, period: 7, phase: 0.3)
        addFish(.striped, from: Vec2(9_600, 640), to: Vec2(9_980, 640), count: 5, arc: 90)
        addCoral(10_080)
        addClam(.pearl, 10_260, phase: 0.4)
    }

    private mutating func addSeagrassMeadow() {
        addCheckpoint(10_500, robbieSays: "Psst. Da vorne wohnt jemand, der alles seeehr langsam macht.")
        zones.append(Zone(name: "Seegraswiese", startX: 10_650, thicket: .seagrass, escort: .hatchlings))
        addFriend(
            .dugong, 11_150, Level.seabedY + 130,
            says: "Oh … Besuch … Früher … war hier … alles … bunt. Machst du … das … wieder?",
            thanks: "So … viele … Farben!"
        )
        addFish(from: Vec2(10_900, 560), to: Vec2(11_360, 560), count: 6)
        addCoral(11_520)
        add(.shell, 11_620, 720)
        addFriend(
            .tilda, 11_950, 560,
            says: "Das sind meine Ururenkel. Oder Urururenkel? Es sind jedenfalls sehr viele."
        )
        addCoral(12_120)
        addFish(.striped, from: Vec2(12_150, 340), to: Vec2(12_520, 340), count: 5)
        addLitter(.plasticBag, 12_400, 560, sway: Vec2(60, 70))
        addCoral(12_620)
    }

    private mutating func addSharkEdge() {
        addCheckpoint(12_880, robbieSays: "Hammerhaie! Erst gucken sie, dann sausen sie los. Und danach sind sie müde.")
        zones.append(Zone(name: "Hai-Kante", startX: 13_030))
        addCoral(13_200)
        addHammerhead(13_950, 330, distance: -560)
        addFish(from: Vec2(13_350, 620), to: Vec2(13_800, 620), count: 6)
        addCoral(13_720)
        add(.shell, 13_980, 720)
        addRock(14_200, height: 210)
        addCoral(14_200, foot: Level.seabedY + 185)
        addHammerhead(14_980, 600, distance: -600, phase: 0.45)
        add(.accessory(.sharkFin), 14_560, 330)
        addCoral(14_780)
        addFish(.striped, from: Vec2(14_900, 330), to: Vec2(15_200, 330), count: 4)
        add(.heart, 15_260, 480)
        addCoral(15_240)
    }

    private mutating func addWhaleSharkRide() {
        addCheckpoint(15_450, robbieSays: "Der ist so groß wie ein Bus! Und so lieb wie … auch ein Bus. Halt dich fest!")
        zones.append(Zone(name: "Ritt mit dem Walhai", startX: 15_600, escort: .whaleShark))
        addStream(16_500, 520, halfWidth: 800)
        add(.star, 15_740, 500)
        for index in 0..<3 {
            let x = 15_860 + Double(index) * 500
            addFish(index.isMultiple(of: 2) ? .golden : .striped, from: Vec2(x, 500), to: Vec2(x + 420, 500), count: 7,
                    arc: index.isMultiple(of: 2) ? -170 : 170)
        }
        for x in stride(from: 16_050.0, through: 17_050, by: 250) { addCoral(x) }
        add(.shell, 16_580, 300)
        add(.shell, 17_120, 640)
    }

    private mutating func addCoralParty() {
        zones.append(Zone(name: "Korallenfest", startX: 17_400))
        for x in stride(from: 17_480.0, through: 18_080, by: 200) { addCoral(x) }
        addFish(from: Vec2(17_450, 360), to: Vec2(17_800, 360), count: 5)
        addFriend(
            .dugong, goalX + 60, Level.seabedY + 330,
            says: "Schon … viel … bunter … hier. Ein paar … Korallen … schlafen … noch.",
            thanks: "So … viele … Farben! Die … Flosse … ist … für … dich."
        )
    }
}
