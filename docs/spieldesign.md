# Wobby – Spieldesign

Stand: 25.12.2026 · Umfang: zwei Level, iPhone, iPad und Apple TV

## Idee in einem Satz

Die Robbe **Wobby** schwimmt von der Robbenbucht zum Fest auf der Eisinsel, sammelt unterwegs
Fische, Muscheln und Schmuck, fotografiert Walfänger und weicht aus, was Menschen ins Meer werfen.

Leitplanken: süß, lustig, **einfach**. Niemand stirbt, niemand blutet. Wer Pech hat, ruht sich aus.

## Figuren

| Figur | Rolle | Eigenart |
|---|---|---|
| **Wobby** | Heldin, spielbar | Cremeweiß und wuschelig, verträumt, immer gut gelaunt |
| **Marieke** | Beste Freundin, spielbar | Junge Kegelrobbe mit riesigen Augen, frech und neugierig |
| **Robbie** | Wartet an den Rettungsringen (Speicherpunkte) | Tollpatschig, redet ohne Pause |
| **Tilda** | Schildkröte | Weise, verschenkt eine Schutzblase |
| **Karlo** | Krabbe | Motzt über Müll, räumt ihn trotzdem weg |
| **Walfried** | Buckelwal | Bedankt sich, wenn der Walfänger vertrieben ist |

Man wählt Wobby oder Marieke. Die andere schwimmt als Begleiterin mit; sie kann nicht getroffen werden.

## Steuerung

Schwimmen in alle Richtungen, dazu genau zwei Knöpfe.

| | Touch | Controller | Siri Remote | Tastatur |
|---|---|---|---|---|
| Schwimmen | Finger links ziehen (Joystick erscheint dort) | Stick / Steuerkreuz | Touchfläche | Pfeile / WASD |
| Schwung (Sprint, Sprung aus dem Wasser) | Knopf rechts | A | Klick | Leertaste |
| Foto | Kamera-Knopf (nur mit Kamera) | X oder B | Play/Pause | F |
| Pause | Knopf oben | Menü | Zurück | Esc |

Mit Schwung nach oben springt die Robbe aus dem Wasser – das ist der „Jump“ im Jump-and-Run.

## Regeln

- **3 Herzen, 3 Leben.** Kein Herz mehr → ein Leben weg, weiter beim letzten Robbie, wieder mit vollen Herzen.
- Kein Leben mehr → „Kurz ausruhen“. Danach startet das Level neu; **Schmuck bleibt immer erhalten**.
- Nach einem Treffer ist man 2 Sekunden unverwundbar.
- Kein Zeitlimit.

| Einsammeln | Wirkung |
|---|---|
| Fisch | 10 Punkte; jeder 10. Fisch heilt ein Herz |
| Muschel | 50 Punkte; 10 Muscheln = ein Extraleben |
| Herz | heilt ein Herz |
| Schutzblase | fängt den nächsten Treffer ab |
| Turbostern | 6 Sekunden schneller und unverwundbar |
| Kamera | schaltet Fotos frei |
| Leuchtplankton | macht das Licht um die Robbe 10 Sekunden lang größer |
| Schmuck / Wunschpaket | neues Teil für die Umkleide |

| Gefahr | Schaden |
|---|---|
| Plastiktüte, Sixpack-Ring, Flasche, Chipstüte | 1 Herz |
| Angelhaken | 1 Herz |
| Netz | 1 Herz, kurz verheddert (langsamer) |
| Hai | 1 Herz, schwimmt feste Bahnen und verfolgt nicht |
| Leuchtqualle | 1 Herz, schwebt auf und ab |
| Anglerfisch | 1 Herz, zieht langsam seine Bahn über dem Meeresgrund. Seine Laterne ist harmlos |
| Schiffsschraube | 2 Herzen, kündigt sich mit Blasen an |

## Level 1: „Der Weg zum Fest“

1. **Robbenbucht** – Bewegen, Fische, erster Sprung. Robbie erklärt.
2. **Tangwald** – Netze, Muscheln, Tilda mit der Schutzblase.
3. **Müllstrudel** – Plastik weicht man aus; Karlo schimpft. Hier liegt die Kamera.
4. **Walfänger** – Schiffe mit Schrauben. Ein Foto vertreibt den Walfänger, Walfried bedankt sich.
5. **Schnellschwimmstrecke** – Strömung schiebt an, lange Fischreihen, wenig Gefahr.
6. **Hai-Riff** – Haie und Angelhaken.
7. **Eisinsel** – das Fest. Abrechnung mit 1 bis 3 Seesternen.

## Level 2: „Die Laternennacht“

Öffnet sich, sobald Level 1 geschafft ist. Gleiche Steuerung und Regeln, aber es ist dunkel.

**Regeln fürs Licht**
- Die Robbe hat immer einen kleinen Lichtkreis. Leuchtplankton und die Stirnlampe machen ihn größer.
- Im Dunkeln verstecken sich **nur Belohnungen**. Gefahren leuchten immer selbst.
- Jedes Foto blitzt und macht kurz alles hell, auch ohne Motiv.
- Nie ganz schwarz: Man erkennt immer, wo man ist.

1. **Abendbucht** – Sonnenuntergang. Hier liegt die Kamera, am Ende das erste Leuchtplankton.
2. **Leuchtwald** – Tang, Leuchtquallen und die Stirnlampe.
3. **Nachthafen** – Schiffe werfen Lichtkegel ins Wasser, dazwischen Müll und ein Netz.
4. **Laternengrund** – die dunkelste Stelle. Anglerfische beleuchten im Vorbeischwimmen Muscheln und ein Paket.
5. **Walfänger bei Nacht** – der Blitz vertreibt sie. Wer die Kamera verpasst hat, findet hier noch eine.
6. **Sternenstrecke** – Strömung und leuchtende Fischreihen.
7. **Polarlichtinsel** – das Laternenfest.

## Umkleide

Plätze: Kopf, Augen, Hals, Flosse, Hüfte. Pro Platz ein Teil, beide Robben teilen sich die Sammlung,
jede merkt sich ihr eigenes Outfit. Fünf Teile liegen offen in den Leveln, der Rest steckt in Wunschpaketen.
Ein Wunschpaket enthält immer ein Teil, das noch fehlt; ist alles da, gibt es Punkte.

## Technik

- **`WobbyCore`** (Swift Package, ohne UI): Spielregeln, Physik, Leveldaten, Garderobe. Testbar mit `swift test`.
- **App** (SpriteKit): zeichnet den Zustand, spielt Ton, liest Eingaben. Enthält keine Spielregeln.
- Ein Test-Bot schwimmt jedes Level durch. So ist nach jeder Änderung bewiesen, dass sie schaffbar sind.
