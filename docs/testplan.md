# Testplan

Stand: 26.12.2026

## 1. Automatische Tests

```bash
swift test --package-path WobbyCore
```

69 Tests prüfen Bewegung, Einsammeln, Schaden, Fotos, Umkleide, Spielstand und die Leveldaten.
Der wichtigste lässt einen Bot jedes Level durchschwimmen. Er schlägt fehl, wenn eines nicht mehr schaffbar ist.

## 2. Was bereits getestet ist

Alles im Simulator, nichts auf einem echten Gerät.

| Bereich | iPhone 17 | iPad (A16), quer | Apple TV |
|---|---|---|---|
| Titelbild | ✅ | ✅ | ✅ |
| Level 1 mit Bot bis zum Fest | ✅ | ✅ | ✅ |
| Nachtlevel mit Bot bis zum Laternenfest | ✅ | nur Anfang | ✅ |
| Venedig mit Bot bis zur bunten Insel | ✅ | ✅ | ✅ |
| Venedig von Hand | offen | offen | offen |
| Norwegen mit Bot bis zum Fest im Dorf | ✅ | ✅ | ✅ |
| Norwegen von Hand | offen | offen | offen |
| Great Barrier Reef mit Bot bis zum Korallenfest | ✅ | offen | nur ab dem Walhai |
| Great Barrier Reef von Hand | offen | offen | offen |
| Levelauswahl, auch mit geschlossenem Nachtlevel | ✅ Touch | nur Anzeige | ✅ mit simulierter Fernbedienung |
| Umkleide | ✅ | nur Anzeige | ✅ mit simulierter Fernbedienung |
| „Für Eltern“ | nur Anzeige | nur Anzeige | offen |
| Pause | ✅ | offen | ✅ |
| Schwimmen von Hand | ✅ Touch | ✅ Touch | offen |
| Foto von Hand | ✅ Touch | offen | ✅ |
| Game Over | ✅ | ✅ | offen |
| Ergebnis | ✅ | ✅ | ✅ |
| Zurück-Taste am Titelbild verlässt die App | – | – | ✅ |
| Bleibt quer beim Drehen | – | ✅ | – |

Alle Simulatoren liefen mit der 27er-Generation. Auf 26 ist nichts getestet.

## 3. Was du auf echten Geräten prüfen solltest

Bitte in dieser Reihenfolge. Die ersten drei Punkte konnte der Simulator nicht beantworten.

### Apple TV mit Controller
- [ ] Analogstick: Schräg nach oben oder unten schwimmen und den Stick loslassen, die Robbe dreht sich **nicht** um
- [ ] Analogstick nach links: Sie dreht sich ohne spürbare Verzögerung um
- [ ] Controller koppeln, App starten: Steuerkreuz und Stick bewegen die Auswahl um **genau einen** Knopf
- [ ] A bestätigt, im Spiel gibt A den Turbo, X das Foto
- [ ] Menü-Taste: im Spiel Pause, im Titelbild verlässt sie die App
- [ ] Controller mitten im Spiel ausschalten und wieder einschalten: Spiel läuft weiter

### Apple TV mit Siri Remote
- [ ] Wischen bewegt die Auswahl, Klick bestätigt
- [ ] Schwimmen über die Touchfläche fühlt sich gut an
- [ ] Zurück-Taste pausiert, Play/Pause macht ein Foto

### iPhone
- [ ] „Für Eltern“ → „Seite öffnen“ zeigt die Datenschutzerklärung im Browser
- [ ] Zwei Daumen gleichzeitig: links schwimmen, rechts Turbo
- [ ] Ton: Musik läuft, Geräusche passen; „Ton: aus“ schaltet beides stumm
- [ ] Stummschalter und laufende Musik aus einer anderen App
- [ ] Anruf oder App-Wechsel mitten im Spiel: Spiel steht danach auf Pause
- [ ] Läuft flüssig, Gerät wird nicht heiß (10 Minuten spielen)
- [ ] Bluetooth-Controller: Touch-Knöpfe verschwinden, nach einer Berührung sind sie wieder da

### iPad
- [ ] Bleibt quer, auch wenn man es hochkant hält; verkleinertes Fenster
- [ ] App in ein kleines Fenster ziehen

### Nachtlevel
- [ ] Auf dem Fernseher bei Tageslicht und abends: Ist genug zu erkennen, vor allem im Laternengrund?
- [ ] Läuft es flüssig? Dunkelheit und Lichter kosten mehr Rechenleistung als Level 1
- [ ] Der Kamerablitz ist hell, aber nicht unangenehm
- [ ] Gefahren sind immer rechtzeitig zu sehen
- [ ] Nach einem Update von der ersten Version sind Schmuck und Rekord noch da, und das Nachtlevel ist offen, wenn Level 1 geschafft war

### Venedig
- [ ] Läuft es flüssig, wenn Stadt, Schiffe und Blasen zugleich zu sehen sind?
- [ ] Klingt das Bellen nach Hund?
- [ ] Ist die Fähre mit der großen Schraube zu schwer?
- [ ] Findet man den Ball, und versteht man, wohin er gehört?

### Norwegen
- [ ] Läuft es flüssig, wenn Riesenschiff, Wasserfälle und Lachse zu sehen sind?
- [ ] Versteht man, dass man unter dem Schiff durchtauchen muss?
- [ ] Hört man das Grummeln am Gletscher rechtzeitig, auch über die Lautsprecher am iPhone?
- [ ] Klingt das Tuten nach Schiff, und erschreckt es niemanden?
- [ ] Findet man alle drei Wollknäuel ohne Hilfe?
- [ ] Pullover ausziehen, Norwegen noch einmal mit aller Wolle schaffen: Er bleibt aus
- [ ] Mit Hut, Kette und Armband über dem Pullover: Sitzt alles, bei beiden Robben?

### Great Barrier Reef
- [ ] Läuft es flüssig, vor allem beim Walhai und beim Fest mit den vielen Kügelchen?
- [ ] Versteht man ohne Hilfe, dass man die blassen Korallen bunt machen soll?
- [ ] Sind genug Korallen für die Meerjungfrauenflosse zu schwer oder zu leicht?
- [ ] Sieht und hört man rechtzeitig, dass der Hammerhai lossaust und der Anker fällt?
- [ ] Merkt man, dass Riesenmuscheln auf und zu gehen?
- [ ] Taucherbrille, Haiflosse und Meerjungfrauenflosse zusammen: Sitzt alles, bei beiden Robben?
- [ ] Levelauswahl auf dem kleinsten iPhone: Sind die Namen auf den fünf Karten lesbar?

### Alle Geräte
- [ ] iCloud: Auf zwei Geräten mit demselben Apple Account spielen. Rekorde, Level und Schmuck erscheinen auf beiden
- [ ] iCloud: Ohne Internet spielen, dann wieder verbinden. Es geht nichts verloren
- [ ] iCloud: App löschen und neu installieren. Der Spielstand kommt nach kurzer Zeit zurück
- [ ] Schmuck finden, App beenden, neu starten: Schmuck, Outfit und Rekord sind noch da
- [ ] Level schaffen, „Nochmal!“ drücken: beginnt bei null, Schmuck bleibt

## 4. Spieltest mit Kindern
Am besten zuschauen und nichts erklären.
- [ ] Verstehen sie ohne Hilfe, wie man schwimmt und wozu der Stern da ist?
- [ ] Schaffen sie den Sprung über das erste Netz?
- [ ] Wie oft verlieren sie ein Leben, und wo?
- [ ] Finden sie die Kamera, und fotografieren sie den Walfänger von selbst?
- [ ] Ist das Nachtlevel gemütlich oder gruselig?
- [ ] Wollen sie noch einmal spielen?

Ist es zu schwer oder zu leicht: Die Werte stehen gesammelt in `GameWorld.Rules`.

## 5. Schnell an eine Stelle springen
Die Startargumente stehen in der [README](../README.md#abkürzungen-zum-testen).
