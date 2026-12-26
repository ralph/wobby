extension Level {
    /// „Hei, Norwegen!“ – into the fjord with the salmon, below a far too big ship and past the glacier.
    ///
    /// The puffin wants to knit. Red wool hangs above the water, white wool lies below the cruise ship and
    /// blue wool on an ice floe.
    public static let norway: Level = {
        var level = Level(place: .fjord, length: 18_000, start: Vec2(260, 560), goalX: 17_250)
        level.addFishingVillage()
        level.addSalmonRun()
        level.addExcursions()
        level.addCruise()
        level.addSevenSisters()
        level.addGlacier()
        level.addSalmonStream()
        level.addVillageParty()
        return level
    }()

    private mutating func addFishingVillage() {
        zones.append(Zone(name: "Fischerdorf", startX: 0))
        addFriend(.robbie, 560, Level.seabedY + 70, says: "Hei! Das ist Norwegisch und heißt: Hallo! Ich kann schon ein Wort!")
        addFish(from: Vec2(620, 600), to: Vec2(980, 680), count: 5)
        addPier(1_350)
        addFish(.striped, from: Vec2(1_200, 960), to: Vec2(1_340, 960), count: 3)
        addFriend(
            .puffin, 1_470, Level.surfaceY + 95,
            says: "Hei! Mir ist langweilig. Findest du rote, weiße und blaue Wolle? Dann stricke ich dir was!",
            thanks: "Der Pullover steht dir so gut!"
        )
        add(.shell, 1_350, 200)
        addFish(from: Vec2(1_640, 480), to: Vec2(2_000, 480), count: 5)
        addBoat(.fishingBoat, 1_850, distance: 450, period: 20)
        addRock(2_120, height: 190)
        add(.camera, 2_300, 560)
    }

    private mutating func addSalmonRun() {
        zones.append(Zone(name: "Lachsschwarm", startX: 2_500, hasSalmon: true))
        addFish(from: Vec2(2_620, 700), to: Vec2(3_000, 700), count: 5, arc: 280)
        add(.shell, 2_820, 200)
        addFriend(.tilda, 3_200, 560, says: "Lachse finden immer nach Hause. Sie riechen ihren Fluss. Ich rieche nur Fisch.")
        // Hangs high enough to need a jump, just like the salmon do it.
        add(.wool(.red), 3_520, 1_020)
        addFish(.striped, from: Vec2(3_360, 760), to: Vec2(3_480, 850), count: 2)
        add(.shield, 3_700, 560)
        addNet(3_960, bottomY: 500)
        addFish(from: Vec2(3_820, 380), to: Vec2(4_120, 380), count: 4)
        add(.shell, 4_200, 700)
    }

    private mutating func addExcursions() {
        addCheckpoint(4_450, robbieSays: "Ausflugsboote! Die sausen hin und her, mir wird ganz schwindelig. Knips sie!")
        zones.append(Zone(name: "Ausflugsboote", startX: 4_600))
        // For everybody who missed the first one.
        add(.camera, 4_620, 560)
        addBoat(.excursionBoat, 4_850, distance: 1_000, period: 9)
        addFish(from: Vec2(4_800, 500), to: Vec2(5_240, 500), count: 6)
        addRock(5_420, height: 260)
        add(.shell, 5_420, 520)
        addLitter(.bottle, 5_700, 400, sway: Vec2(40, 80))
        addFish(.striped, from: Vec2(5_840, 620), to: Vec2(6_160, 620), count: 4)
        add(.heart, 6_260, 300)
        addBoat(.excursionBoat, 6_100, distance: 1_050, period: 7.5, phase: 0.4)
        addRock(6_560, height: 180, kind: .stones)
        add(.gift, 6_560, 760)
        addFish(from: Vec2(6_700, 420), to: Vec2(7_000, 420), count: 4)
    }

    private mutating func addCruise() {
        addCheckpoint(7_350, robbieSays: "Das Schiff ist ja größer als der Fjord! Tauch drunter durch. Und dann: Klick!")
        zones.append(Zone(name: "Das Riesenschiff", startX: 7_500))
        add(.camera, 7_520, 560)
        addCruiseShip(8_750)
        // Close to the surface, so that nobody misses the smug face of the ship. Then down below it.
        addFish(from: Vec2(7_580, 700), to: Vec2(7_800, 760), count: 3)
        addFish(from: Vec2(8_150, 470), to: Vec2(9_350, 470), count: 9, arc: -90)
        add(.wool(.white), 8_750, 200)
        add(.shell, 8_350, 210)
        add(.shell, 9_200, 210)
        addFriend(
            .walfried, 9_680, 430, says: "Danke! Ich kam nicht mehr an die Luft. So ein dickes Schiff im schmalen Fjord!",
            afterCulprit: culpritCount - 1
        )
        add(.heart, 9_880, 620)
    }

    private mutating func addSevenSisters() {
        addCheckpoint(10_100, robbieSays: "Sieben Wasserfälle, die Sieben Schwestern! Oben ziept es, unten ist Ruhe.")
        zones.append(Zone(name: "Sieben Schwestern", startX: 10_250))
        for sister in 0..<7 {
            let x = 10_520 + Double(sister) * 250
            addWaterfall(x)
            if sister < 6 { addFish(sister.isMultiple(of: 2) ? .golden : .striped, from: Vec2(x + 125, 620), to: Vec2(x + 125, 720), count: 2) }
        }
        add(.shell, 10_895, 200)
        addLitter(.sixPackRing, 11_270, 360, sway: Vec2(50, 60))
        addRock(11_640, height: 160, kind: .stones)
        // Behind the last sister, where only the brave look.
        add(.gift, 12_020, 740)
    }

    private mutating func addGlacier() {
        addCheckpoint(12_380, robbieSays: "Pst, der Gletscher! Wenn es grummelt, fällt gleich Eis. Schnell weg da!")
        zones.append(Zone(name: "Gletscher", startX: 12_530))
        addIceChunk(12_800)
        addFish(from: Vec2(12_700, 380), to: Vec2(13_020, 380), count: 4)
        addIceChunk(13_160, period: 9, phase: 0.45)
        add(.shell, 13_160, 200)
        addFloe(13_480, halfWidth: 180)
        add(.wool(.blue), 13_480, 985)
        addFish(.striped, from: Vec2(13_340, 640), to: Vec2(13_640, 640), count: 4)
        addIceChunk(13_830, period: 8, phase: 0.7)
        addJellyfish(14_040, 330, travel: 80)
        add(.gift, 14_180, 220)
        addIceChunk(14_260, period: 9, phase: 0.2)
        add(.shell, 14_420, 700)
    }

    private mutating func addSalmonStream() {
        addCheckpoint(14_720, robbieSays: "Der Lachsstrom! Häng dich dran, die Lachse kennen den Weg!")
        zones.append(Zone(name: "Lachsstrom", startX: 14_870, hasSalmon: true))
        currents.append(Current(box: Box(center: Vec2(15_800, 560), half: Vec2(850, 260)), push: Vec2(330, 0)))
        add(.star, 14_980, 560)
        for index in 0..<3 {
            let x = 15_100 + Double(index) * 520
            addFish(index.isMultiple(of: 2) ? .striped : .golden, from: Vec2(x, 560), to: Vec2(x + 440, 560), count: 7,
                    arc: index.isMultiple(of: 2) ? 170 : -170)
        }
        add(.shell, 15_580, 400)
        add(.shell, 16_100, 720)
    }

    private mutating func addVillageParty() {
        zones.append(Zone(name: "Fest im Dorf", startX: 16_700))
        addFish(from: Vec2(16_600, 640), to: Vec2(16_800, 700), count: 3)
        addFriend(
            .puffin, goalX + 150, Level.surfaceY + 120,
            says: "Schön, dass du da bist! Für einen Pullover brauche ich rote, weiße und blaue Wolle.",
            thanks: "Fertig! Das Muster heißt Läuse. Es kribbelt aber nicht, versprochen!"
        )
    }
}
