# Entscheidungen

Jeweils: was, warum, was dagegen sprach.

## 1. SpriteKit statt Godot oder Unity
Apples eigenes 2D-Framework. Kostenlos, in Xcode enthalten, läuft nativ auf iOS, iPadOS **und tvOS**.
Touch, Bluetooth-Controller und TestFlight funktionieren ohne Umwege.
- *Godot*: kostenlos und gut, aber tvOS wird offiziell nicht unterstützt.
- *Unity*: kann alles, ist für ein 2D-Level aber schwer und hat Lizenzbedingungen.
- *Preis*: Das Spiel läuft nur auf Apple-Geräten.

## 2. Regeln getrennt von der Darstellung
`WobbyCore` kennt kein SpriteKit. Dadurch sind Regeln in Sekunden testbar, ohne Simulator.
SpriteKits eingebaute Physik wird nicht benutzt: Für freies Schwimmen ist sie unnötig und schwer zu testen.

## 3. Schwimmen statt Laufen
„Jump-and-Run“ heißt hier: seitlich scrollen, ausweichen, einsammeln, aus dem Wasser springen.
Eine Robbe, die läuft, wäre langsam und traurig.

## 4. Figuren gemalt, Bewegung im Code
Jede Robbe ist ein gemaltes Bild pro Gesichtsausdruck. Die Schwimmbewegung entsteht zur Laufzeit,
indem das Bild wellenförmig verformt wird. Das ist flüssiger als Einzelbilder, und Schmuck passt immer.

## 5. Sprites von Codex
Beide Varianten wurden gezeichnet: eine Vektorgrafik von Claude, ein gemaltes Bild von Codex.
Gewählt: **Codex**, weil weicher und ausdrucksstärker. Der Vergleich liegt auf dem Canvas.
Die Quellbilder liegen in `App/Tools/Art`. `make_art.sh` schneidet sie frei und baut den Grafikkatalog.

## 6. Musik und Geräusche selbst erzeugt
Ein Skript berechnet alle Töne. Keine fremden Lizenzen, keine Kosten.

## 7. Menüs in SpriteKit
Ein eigenes, kleines Fokus-System bedient Touch, Controller und Fernbedienung gleich.

## 8. Projektdatei wird erzeugt
`project.yml` ist die Quelle, `xcodegen generate` baut daraus das Xcode-Projekt.

## 9. Gefahren sind lustig, nicht grausam
Der Walfänger wird fotografiert und haut ab. Haie sind mürrisch, nicht blutrünstig.

## 10. Aussehen der beiden Heldinnen
Beide Robben haben ein festes Aussehen, das sofort unterscheidbar ist:
- **Wobby**: cremeweißes, weiches Fell, große schokobraune Nase, kleine Knopfaugen, Schnurrhaare
- **Marieke**: silbergraues Gesicht, cremegoldenes Babyfell, riesige schwarze Augen, lange Schnurrhaare

## 11. Touch-Knöpfe nur bei Touch
Sobald eine Eingabe von Controller oder Tastatur kommt, verschwinden die Knöpfe auf dem Bildschirm.
Die nächste Berührung holt sie zurück. Eine Einstellung dafür ist nicht nötig.

## 12. Alle Bildformate, eine Szene
Die Szene zeigt immer mindestens 1200 × 768 Punkte und füllt den Rest mit mehr Meer.
So gibt es weder schwarze Balken noch Verzerrung, auch auf dem iPad im Hochformat.

## 13. Sprechblasen hinter der Robbe
Eine Blase darf Text verlieren, aber nie die Spielfigur verdecken.

## Ideen für später
Zu zweit spielen mit zwei Controllern · vorgelesene Texte · weitere Level · Müll einsammeln für Karlo
