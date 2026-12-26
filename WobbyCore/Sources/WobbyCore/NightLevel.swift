extension Level {
    /// „Die Laternennacht“ – from sunset through the dark to the northern lights.
    ///
    /// Only treasures hide in the dark. Everything dangerous shines by itself.
    public static let lanternNight: Level = {
        var level = Level(length: 17_250, start: Vec2(260, 480), goalX: 16_500)
        level.addEveningBay()
        level.addGlowForest()
        level.addNightHarbour()
        level.addLanternGround()
        level.addWhalersAtNight()
        level.addStarLane()
        level.addNorthernLights()
        return level
    }()

    private mutating func addEveningBay() {
        zones.append(Zone(name: "Abendbucht", startX: 0, darkness: 0.2))
        addFriend(.robbie, 560, Level.seabedY + 70, says: "Gleich wird es dunkel. Nimm die Kamera, die blitzt so schön!")
        add(.camera, 760, 480)
        addFish(from: Vec2(900, 480), to: Vec2(1240, 600), count: 5)
        add(.shell, 1180, 200)
        addFloe(1500)
        addFish(.striped, from: Vec2(1380, 960), to: Vec2(1620, 960), count: 3, arc: 30)
        addRock(1700, height: 180)
        addFish(from: Vec2(1820, 520), to: Vec2(2100, 420), count: 4)
        add(.plankton, 2240, 420)
    }

    private mutating func addGlowForest() {
        zones.append(Zone(name: "Leuchtwald", startX: 2_300, isKelpForest: true, darkness: 0.6))
        addFish(.glowing, from: Vec2(2420, 330), to: Vec2(2720, 330), count: 5)
        addJellyfish(2920, 560)
        add(.shell, 2920, 210)
        addFish(.striped, from: Vec2(3060, 420), to: Vec2(3340, 300), count: 4)
        addJellyfish(3480, 350, travel: 110)
        addFish(.glowing, from: Vec2(3400, 680), to: Vec2(3680, 680), count: 4)
        add(.accessory(.headlamp), 3820, 470)
        addFriend(.tilda, 4050, 580, says: "Die Quallen leuchten schön, Kind. Aber sie kitzeln gemein.")
        add(.shield, 4210, 520)
        addJellyfish(4400, 620, travel: 70)
        addJellyfish(4560, 300, travel: 70)
        add(.gift, 4560, 700)
    }

    private mutating func addNightHarbour() {
        addCheckpoint(4_850, robbieSays: "Der Hafen! Im Licht der Schiffe sieht man sogar meine Zahnlücke.")
        zones.append(Zone(name: "Nachthafen", startX: 5_000, darkness: 0.68))
        add(.plankton, 5120, 480)
        addBoat(.motorboat, 5450)
        addFish(from: Vec2(5280, 420), to: Vec2(5620, 420), count: 5)
        addLitter(.bottle, 5820, 560, sway: Vec2(50, 40))
        add(.shell, 5820, 200)
        addNet(6130, bottomY: 470)
        addFriend(.karlo, 6320, Level.seabedY + 45, says: "Müll im Dunkeln! Wie soll ich den denn finden? … Ach, da.")
        addFish(.striped, from: Vec2(6040, 280), to: Vec2(6320, 280), count: 4)
        addBoat(.motorboat, 6650)
        add(.shell, 6650, 480)
        addLitter(.plasticBag, 6980, 380, sway: Vec2(40, 70))
        add(.heart, 7120, 640)
    }

    private mutating func addLanternGround() {
        addCheckpoint(7_400, robbieSays: "Pssst! Da unten dösen Anglerfische. Ihre Lampen zeigen dir Schätze.")
        zones.append(Zone(name: "Laternengrund", startX: 7_550, darkness: 0.86))
        add(.plankton, 7680, 500)
        addAnglerfish(7900, distance: 420)
        add(.shell, 8110, 370)
        addFish(.glowing, from: Vec2(7900, 620), to: Vec2(8260, 620), count: 5)
        addRock(8620, height: 200)
        add(.shell, 8620, 400)
        addAnglerfish(8850, distance: 480, period: 15, phase: 0.3)
        add(.gift, 9090, 390)
        add(.plankton, 9330, 600)
        addJellyfish(9480, 480, travel: 100)
        addAnglerfish(9640, distance: 420, phase: 0.6)
        add(.shell, 9850, 370)
        addFish(.glowing, from: Vec2(9660, 640), to: Vec2(10_000, 640), count: 5)
    }

    private mutating func addWhalersAtNight() {
        addCheckpoint(10_250, robbieSays: "Walfänger, mitten in der Nacht! Blitz sie an, dann hauen sie ab!")
        zones.append(Zone(name: "Walfänger bei Nacht", startX: 10_400, darkness: 0.72))
        // For everybody who missed the first one.
        add(.camera, 10_420, 480)
        addFish(from: Vec2(10_560, 420), to: Vec2(10_860, 320), count: 5)
        addBoat(.whaler, 11_150)
        addNet(11_570, bottomY: 380, culprit: 0)
        add(.shell, 11_570, 560)
        addFriend(.walfried, 11_980, 330, says: "Danke! Jetzt kann ich endlich weiterschlafen.", afterCulprit: 0)
        add(.gift, 11_980, 620)
        addBoat(.whaler, 12_650)
        addHook(12_380, 480)
        addFish(.striped, from: Vec2(12_450, 300), to: Vec2(12_850, 300), count: 6)
        add(.shell, 13_020, 640)
    }

    private mutating func addStarLane() {
        addCheckpoint(13_200, robbieSays: "Schau mal, Sternschnuppen! Nein, warte. Das sind Fische.")
        zones.append(Zone(name: "Sternenstrecke", startX: 13_350, darkness: 0.6))
        currents.append(Current(box: Box(center: Vec2(14_500, 480), half: Vec2(1050, 260)), push: Vec2(330, 0)))
        add(.star, 13_500, 480)
        for index in 0..<3 {
            let x = 13_640 + Double(index) * 620
            addFish(.glowing, from: Vec2(x, 480), to: Vec2(x + 520, 480), count: 7,
                    arc: index.isMultiple(of: 2) ? 170 : -170)
        }
        add(.shell, 14_240, 640)
        add(.shell, 14_860, 320)
    }

    private mutating func addNorthernLights() {
        zones.append(Zone(name: "Polarlichtinsel", startX: 15_600, darkness: 0.3))
        addJellyfish(15_780, 330, travel: 60)
        add(.heart, 15_950, 560)
        addFish(.glowing, from: Vec2(16_050, 560), to: Vec2(16_420, 740), count: 6)
    }
}
