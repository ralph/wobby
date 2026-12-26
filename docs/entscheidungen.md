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

## 14. Ab iOS und tvOS 26
Gewünscht ist die 27er-Generation. 26 läuft ohne Mehraufwand mit, Älteres wird nicht unterstützt.
Getestet wird auf 27.

## 15. Nur Querformat
iPhone und Apple TV sind ohnehin quer, das iPad soll es auch sein. iPadOS 27 beachtet diesen Wunsch nur
zusammen mit dem Schalter `UIRequiresFullScreen`. Apple hat ihn abgekündigt, der Build warnt deshalb.
Fällt er weg, dreht sich das Spiel auf dem iPad wieder mit. Das Layout kann das (siehe 12) und bleibt darum so.

## 16. Umdrehen nur mit Absicht
Die Robbe dreht sich erst um, wenn der Stick deutlich zur Seite zeigt und das länger als 0,07 Sekunden.
Vorher reichte ein leicht schiefer Daumen, und Kamera und Begleiterin schwenkten jedes Mal mit.
Fast gerade Richtungen zieht der Analogstick außerdem ganz gerade. Mit dem Steuerkreuz ändert sich nichts.

## 17. Dunkelheit als ein Shader
Ein Shader zeichnet die Nacht und bis zu zwölf Lichter in einem Durchgang. SpriteKits eigene Lichter
brauchen einen Durchgang je Licht. Was selbst leuchtet, liegt vor der Dunkelheit und ist darum nie versteckt.

## 18. Walfänger entdecken niemanden im Licht
Überlegt war, dass ihr Scheinwerfer die Robbe verrät. Das wäre eine weitere Regel und strenger. Er leuchtet nur.

## 19. Levelauswahl statt automatisch weiter
„Losschwimmen!“ führt zu zwei Karten. Das neueste offene Level ist vorgewählt, ein Knopfdruck genügt.

## 20. Fotos vertreiben Übeltäter, nicht nur Walfänger
Walfänger, Müllwerfer und Raser folgen derselben Regel: Foto, weg, 500 Punkte. So braucht Venedig keinen
neuen Knopf. Gondeln, Vaporetti und Fähren benehmen sich und bleiben.

## 21. Bewegung bleibt eine Formel der Zeit
Auch fahrende Schiffe und sinkender Müll haben keinen eigenen Zustand. Der Test-Bot kann dadurch weiter
vorausschauen, und nichts hängt von der Bildrate ab.

## 22. Sprechblasen unter Wasser
Der Hund steht über dem Wasser. Eine Blase über ihm wäre für eine tauchende Robbe nicht zu sehen,
darum hängt sie nach unten ins Meer.

## 23. Pullover biegt sich mit
Schmuck sitzt sonst starr auf der Robbe. Der Pullover bedeckt fast den halben Körper und würde dabei abstehen.
Er macht darum dieselbe Wellenbewegung wie das Bild der Robbe.

## 24. Das Riesenschiff passt nur von unten ins Bild
Sonst könnte man es aus der Ferne wegfotografieren und müsste nie darunter durchtauchen.

## 25. Lachse sind Begleiter, keine Beute
Sie schwimmen nur mit und haben keine Regeln. Eingesammelt werden weiter die kleinen Fische.

## 26. Im App Store ein normales Spiel ab 4 Jahren
Nicht in der Kategorie „Kinder“: Die verlangt eine Hürde für Erwachsene vor jedem Link nach draußen und gilt nach
der Freigabe dauerhaft. Kostenlos, zuerst nur in Deutschland, Österreich, der Schweiz und Luxemburg, weil alle
Texte deutsch sind.

## 27. Spielstand über iCloud, so einfach wie möglich
Der ganze Spielstand liegt als ein Eintrag im Schlüssel-Wert-Speicher des Spielers, ohne Server und ohne Anmeldung.
Beim Zusammenführen zählt der bessere Rekord, und der Schmuck wird zusammengelegt. Schreiben zwei Geräte gleichzeitig,
gewinnt kurz das letzte. Das andere trägt seinen Stand beim nächsten Start nach.

## 28. Blasse Korallen sind eigene Bilder
`make_art.sh` rechnet zu jeder bunten Koralle eine blasse aus. Sie liegt darüber und wird ausgeblendet. Ein Shader
könnte das auch, müsste aber beim ersten Start übersetzt werden, und das Spiel würde kurz ruckeln.

## 29. Alles Plötzliche kündigt sich gleich an
Eisbrocken, Hammerhai und Anker folgen derselben Regel: erst warnen, dann loslegen. Auch sie sind reine Formeln der
Zeit (siehe 21). Hammerhaie verfolgen niemanden.

## 30. Der Walhai ist Kulisse
Er schwimmt mit wie die Lachse (siehe 25), geschoben wird die Robbe von einer gewöhnlichen Strömung. Nur ein Foto
kann man von ihm machen.

## 31. Keine Würfelquallen und Dornenkronen
Beide gehören zum echten Riff, sind für Kinder aber eher gruselig und schwer zu erklären.

## Ideen für später
Zu zweit spielen mit zwei Controllern · vorgelesene Texte · Müll einsammeln für Karlo
