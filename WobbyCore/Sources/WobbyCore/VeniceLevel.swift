extension Level {
    /// „Ciao, Venedig!“ – through the lagoon, below gondolas and ferries, to the colourful island.
    ///
    /// Everything interesting is close to the surface, where the city can be seen. The safe way is further down.
    public static let venice: Level = {
        var level = Level(place: .venice, length: 17_700, start: Vec2(260, 560), goalX: 16_950)
        level.addLagoon()
        level.addGrandCanal()
        level.addTourists()
        level.addFerry()
        level.addSunkenPalace()
        level.addSpeedboats()
        level.addHighWater()
        level.addColourfulIsland()
        return level
    }()

    private mutating func addLagoon() {
        zones.append(Zone(name: "Lagune", startX: 0))
        addFriend(.robbie, 560, Level.seabedY + 70, says: "Ciao! Das ist Italienisch und heißt: Hast du Fisch dabei?")
        addFish(from: Vec2(620, 600), to: Vec2(980, 680), count: 5)
        // The hat floats high enough to need a jump from the gondola.
        addGondola(1300)
        addFish(.striped, from: Vec2(1200, 965), to: Vec2(1400, 965), count: 3)
        add(.accessory(.gondolierHat), 1300, 1070)
        add(.shell, 1300, 200)
        addPole(1640, height: 330)
        addFish(from: Vec2(1740, 640), to: Vec2(2020, 520), count: 4)
        add(.camera, 2140, 560)
    }

    private mutating func addGrandCanal() {
        zones.append(Zone(name: "Canal Grande", startX: 2_300))
        addPole(2480, height: 400)
        addBoat(.vaporetto, 2700, distance: 700, period: 18)
        addFish(from: Vec2(2620, 420), to: Vec2(3000, 420), count: 5)
        add(.shell, 3060, 200)
        addFish(.striped, from: Vec2(3120, 560), to: Vec2(3400, 560), count: 4)
        addPole(3560, height: 440)
        add(.shell, 3560, 640)
        addGondola(3900)
        add(.gift, 3900, 975)
        addLitter(.coffeeCup, 4180, 420, sway: Vec2(50, 80))
        addFriend(.tilda, 4360, 600, says: "In Venedig haben die Straßen Wasser. Sehr vernünftig.")
        add(.shield, 4520, 560)
    }

    private mutating func addTourists() {
        addCheckpoint(4_750, robbieSays: "Iiih, die werfen Eis ins Wasser! Schnell ein Foto, dann schämen sie sich!")
        zones.append(Zone(name: "Vor dem Dogenpalast", startX: 4_900))
        // For everybody who missed the first one.
        add(.camera, 4_920, 560)
        addTourBoat(5_450)
        addFish(from: Vec2(5180, 380), to: Vec2(5720, 380), count: 6)
        add(.shell, 5_450, 200)
        addFriend(.karlo, 5_980, Level.seabedY + 45, says: "Endlich Ruhe! Das Eis war übrigens Pistazie.", afterCulprit: 0)
        add(.heart, 6_060, 600)
        addPole(6_220, height: 360)
        addTourBoat(6_750)
        addFish(.striped, from: Vec2(6480, 560), to: Vec2(7000, 560), count: 6)
        add(.gift, 6_750, 220)
        add(.shell, 7_080, 700)
    }

    private mutating func addFerry() {
        addCheckpoint(7_350, robbieSays: "Eine Fähre! Bleib weg von der Schraube. Und guck mal, wer da oben steht!")
        zones.append(Zone(name: "Die Fähre", startX: 7_500))
        addBoat(.ferry, 8_250)
        addFriend(
            .dog, 7_990, Level.surfaceY + 98,
            says: "Wuff! Bist du auch ein Hund? Mein Ball ist ins Wasser gekullert!",
            thanks: "Wuff, wuff! Mein Ball! Wir sehen uns auf der Insel!"
        )
        addFish(from: Vec2(7680, 640), to: Vec2(8060, 480), count: 5)
        add(.shell, 8_250, 210)
        addFish(.striped, from: Vec2(8340, 380), to: Vec2(8760, 380), count: 5)
        addLitter(.bottle, 8_980, 600, sway: Vec2(40, 70))
    }

    private mutating func addSunkenPalace() {
        zones.append(Zone(name: "Versunkener Palast", startX: 9_150))
        addColumn(9_350, height: 380)
        add(.shell, 9_480, 200)
        addColumn(9_620, height: 480)
        addFish(from: Vec2(9500, 700), to: Vec2(9780, 700), count: 4)
        add(.ball, 9_850, 330)
        addColumn(10_060, height: 340)
        addJellyfish(10_250, 520, travel: 100)
        add(.accessory(.carnivalMask), 10_420, 200)
        addColumn(10_600, height: 420)
        addFish(.striped, from: Vec2(10_480, 660), to: Vec2(10_800, 520), count: 5)
        addJellyfish(10_860, 320, travel: 70)
        add(.shell, 10_960, 600)
    }

    private mutating func addSpeedboats() {
        addCheckpoint(11_250, robbieSays: "Achtung, Raser! Viel zu schnell! Die gehören geblitzt!")
        zones.append(Zone(name: "Raserstrecke", startX: 11_400))
        addBoat(.speedboat, 11_600, distance: 1_100, period: 9)
        addFish(from: Vec2(11_560, 480), to: Vec2(12_000, 480), count: 6)
        add(.shell, 12_120, 760)
        addLitter(.plasticBag, 12_380, 360, sway: Vec2(40, 80))
        addFish(.striped, from: Vec2(12_300, 600), to: Vec2(12_600, 600), count: 4)
        add(.heart, 12_720, 300)
        addBoat(.speedboat, 12_900, distance: 1_000, period: 7.5, phase: 0.4)
        addPole(13_000, height: 380)
        add(.gift, 13_250, 760)
        addFish(from: Vec2(13_300, 420), to: Vec2(13_700, 420), count: 5)
        add(.shell, 13_820, 200)
    }

    private mutating func addHighWater() {
        addCheckpoint(14_050, robbieSays: "Acqua alta! Das heißt: Hochwasser. Oder: Rutschbahn!")
        zones.append(Zone(name: "Acqua alta", startX: 14_200))
        currents.append(Current(box: Box(center: Vec2(15_250, 560), half: Vec2(950, 260)), push: Vec2(330, 0)))
        add(.star, 14_330, 560)
        for index in 0..<3 {
            let x = 14_440 + Double(index) * 560
            addFish(index.isMultiple(of: 2) ? .golden : .striped, from: Vec2(x, 560), to: Vec2(x + 470, 560), count: 7,
                    arc: index.isMultiple(of: 2) ? 160 : -170)
        }
        add(.shell, 14_970, 720)
        add(.shell, 15_530, 400)
    }

    private mutating func addColourfulIsland() {
        zones.append(Zone(name: "Bunte Insel", startX: 16_200))
        addGondola(16_420)
        addFish(from: Vec2(16_280, 970), to: Vec2(16_560, 970), count: 4, arc: 60)
        addFish(.striped, from: Vec2(16_640, 700), to: Vec2(16_900, 760), count: 4)
        addFriend(
            .dog, goalX + 150, Level.surfaceY + 120,
            says: "Wuff! Da bist du ja! Jetzt gibt es Eis!",
            thanks: "Wuff! Du bist der beste Hund, der je eine Robbe war!"
        )
    }
}
