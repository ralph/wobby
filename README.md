# Wobby 🦭

Ein kleines 2D-Unterwasser-Abenteuer für iPhone, iPad und Apple TV.
Wobby und ihre Freundin Marieke schwimmen zum Fest auf der Eisinsel.

- [Spieldesign](docs/spieldesign.md)
- [Entscheidungen](docs/entscheidungen.md)
- [Testplan](docs/testplan.md)

## Starten
Du brauchst Xcode und [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
xcodegen generate
```

Danach `Wobby.xcodeproj` öffnen, `Wobby-iOS` oder `Wobby-tvOS` wählen und starten.

Für ein echtes Gerät wählst du unter *Signing & Capabilities* dein Team.
`xcodegen generate` überschreibt diese Auswahl. Dauerhaft geht es in `project.yml`
unter `settings: base:` mit `DEVELOPMENT_TEAM: <deine Team-ID>`.

## Steuerung
| | Schwimmen | Turbo / Bestätigen | Foto | Pause |
|---|---|---|---|---|
| Touch | links ziehen | Sternknopf | Kameraknopf | oben rechts |
| Controller | linker Stick, Steuerkreuz | A, R2 | X, Y, B | Menü |
| Siri Remote | Touchfläche | Klick | Play/Pause | Zurück |
| Tastatur | Pfeile, WASD | Leertaste, Return | F | Esc, P |

## Aufbau
- `WobbyCore`: alle Spielregeln und die Level, ohne Grafik. Tests: `swift test --package-path WobbyCore`
- `App/Sources`: Darstellung mit SpriteKit, Eingabe, Ton
- `App/Tools`: `make_art.sh` baut aus den Bildern in `Art/` den Grafikkatalog, `make_audio.py` berechnet alle Töne
- `website`: https://wobby.saltybytes.de, siehe `website/README.md`

## Abkürzungen zum Testen
Startargumente, nur in Debug-Builds (Xcode: *Edit Scheme → Run → Arguments*):

| Argument | Wirkung |
|---|---|
| `-autopilot YES` | der Bot spielt |
| `-screen level` | direkt ins Level |
| `-level lanternNight`, `-level venice`, `-level norway`, `-level reef` | ein anderes Level statt Level 1, zusammen mit `-screen level` |
| `-screen levels` | direkt zur Levelauswahl |
| `-screen parents` | direkt zu „Für Eltern“ |
| `-startX 7300` | weiter hinten im Level beginnen |
| `-lives 1` | mit weniger Leben beginnen |
| `-screen wardrobe -allAccessories YES` | Umkleide mit allem Schmuck |
