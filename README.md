# Kunststück

Mit neunzehn gab Aurel Sand der Zunft seinen Namen. Seither verliert er bei jedem Zauber ein Stück davon. Sein ehemaliger Bühnenpartner Oskar Reim bietet ihm einen Handel an. Fünf Auftritte, dann soll Aurel seinen Namen zurückbekommen. Schon im Varieté stimmt etwas an Reims Auftrag nicht.

[**Die Séance und der Nachtzug in Bewegung**](https://raw.githubusercontent.com/GodModeAI2025/hitman/main/preview/akt1.mp4) · 12,5 Sekunden aus der Spielkamera, 2560 × 1440, 60 Bilder pro Sekunde, stumm. Der Film verwendet einen festen Zeitschritt. Die beiden Bilder darunter zeigen die Szenen in 4K.

| [Die Séance](preview/tisch.png) | [Der Nachtzug](preview/tunnel.png) |
|---|---|
| ![Die Tischgesellschaft im Kerzenlicht](preview/tisch.png) | ![Aurel und Gries im Fenster des Nachtzugs](preview/tunnel.png) |

[**Aurels Bewegungen im Vergleich**](https://raw.githubusercontent.com/GodModeAI2025/hitman/main/preview/bewegung.mp4) · [Oper und Zeltwiese](https://raw.githubusercontent.com/GodModeAI2025/hitman/main/preview/tour.mp4) · [Der Takt in 4K](preview/takt.png) · [Kein Dach in 4K](preview/zelt.png)

| [Emil Roth](preview/roth.png) | [Halva Brandt](preview/brandt.png) |
|---|---|
| ![Roth in Elfenbein mit schmaler Drahtbrille](preview/roth.png) | ![Brandt im ockerfarbenen Jackett mit rotem Halstuch](preview/brandt.png) |

## Spielen

Das eigenständige 3D-Schleichspiel läuft mit **Godot 4.8 Stable**, Forward+ und Jolt ohne Add-ons. Im Projektmanager `project.godot` importieren und F5 drücken oder im Projektordner starten.

```sh
godot --path .
```

Wähle **Geschichte beginnen** für den Prolog. Nach jedem erfolgreichen Auftrag folgen die Abrechnung, deine Funde und ein Brief, der direkt zum nächsten Schauplatz führt. **Geschichte fortsetzen** wählt den ersten offenen Auftrag aus. Unter **Aufträge und Briefe** kannst du abgeschlossene Aufträge wiederholen, Reims Briefe nachlesen und gesicherte Blätter der Zunft ansehen.

Der erste Auftrag „Der Eröffnungstrick“ enthält vier Bereiche, 45 Nichtspielerfiguren, vier Gelegenheiten, drei Ausgänge und fünf Kostüme. Wähle im Koffer vier Zauber, drei Requisiten und eine Große Nummer. Wer ohne Zauber spielen will, kann sich zuerst beim Gast links im Saal umhören. Ein erfolgreicher Ausgang schaltet jeweils den nächsten Auftrag frei. Der Fortschritt wird lokal in `user://kampagne.json` gespeichert.

- **Die Probe** spielt im Opernhaus mit 60 Figuren. Am Eingang stehen vier Anschläge. Mit E an der Bühnenmarke vormerken und um 12:00 beim Einsatz bleiben. Während des Tutti können Zeugen weiterhin sehen. Der hörbare Takt setzt in den Pausen aus.
- **Das Zelt** spielt im Freien mit 40 Figuren. Mit E lassen sich an den Tierwagen zwei Tücher spannen und wieder einrollen. Um 12:00 hebt der Wind die Zeltbahn an. Für den tiefen Blick zwischen den Wagen in der Mitte der Wiese stehen.
- **Die Séance** spielt im Stadthaus Voss mit 11 Figuren. Lies einen der drei Zettel im Flur, öffne die Salontür und nimm mit E am freien Stuhl Platz. Um 12:00 gehen die Kerzen aus. Wer auf die Platzkarte setzt, kann sie nach dem Siegeln mit E ein zweites Mal benutzen, um die Kleidung zu wechseln.
- **Der Nachtzug** fährt in 32 Spielminuten von Kaltbrunn nach Marenz. 35 Figuren reisen mit. Im ersten Schlafwagen mit E ans linke Fenster treten und nach vorne schauen. Um 12:00 beginnt der Tunnel. Beim Halt in Marenz endet der Auftrag auch dann, wenn du noch im Zug bist.

Insgesamt gibt es in Akt I fünf Aufträge, 19 Gelegenheiten, 14 Ausgänge und 24 Kostüme. Die Uhr zeigt die verstrichene Spielzeit. Halte T im Stand zum Warten. Die Simulation läuft weiter. Bei Bewegung, Alarm, einer Ansprache oder kurz vor dem besonderen Moment geht die Zeit wieder normal.

| Eingabe | Aktion |
|---|---|
| W A S D, Umschalt, Strg oder rechte Maustaste | Laufen, gehen, schleichen |
| Linke Maustaste ziehen, Q oder R | Kamera drehen, zur Seite lehnen |
| E | Aktion am nächsten Objekt, Tür oder Truhe öffnen und schließen, Versteck verlassen |
| F | In eine offene Truhe steigen, Kostüm wechseln, vorbereitete Bühnenkiste verschieben |
| X | Getragene Person ablegen |
| B | Blick des Magiers mit Tätigkeiten und Verdachtsstufen |
| T halten | In Ruhe zwölfmal schneller warten |
| 1–4, G | Zauber, Große Nummer |
| 5–7 oder Mausrad und kurzer Linksklick | Requisite einsetzen |
| M, Esc | Karte, Pause und Hilfe |

![Aurel auf der Bühne, im Lichtstreifen steht Kessel, rechts fallen die Karten.](preview/beifall.png)

## Entwicklungsstand M3

Wachen kontrollieren ihre Posten, das Personal wechselt mit dem Ablauf der Vorstellung den Einsatzort. Bei einer Untersuchung besucht ein Ermittler den Fundort und holt Zeugenaussagen ein. Nach 90 Sekunden kann eine Fahndung, eine örtliche Sperre oder die Einstellung der Untersuchung folgen. Auf eine Kontrolle antwortest du mit 1 oder 2.

Im [Bewegungsvergleich](preview/bewegung.mp4) läuft Aurel zweimal mit denselben Eingaben über die Zeltwiese. Links ist der bisherige Stand zu sehen, rechts die überarbeitete Bewegung. Die seitliche Prüfkamera zeigt, wie die Füße abrollen, der Oberkörper beim Laufen nach vorne geht und Aurel beim Schleichen die Knie beugt. Die anderen Figuren verwenden denselben Bewegungsablauf.

Die [Figuren](assets/ensemble/QUELLEN.md) verwenden sechs angepasste Modelle. Gesichtsform, Hautton, Bartschatten, Körpermaße, Stoffe und Gesten variieren. Die Porträts und der Film der beiden Schauplätze stammen aus dem ersten M2-Stand. Die Haaransätze sind noch hart, Gesichter wiederholen sich und die Hände treffen Instrumente nur näherungsweise. Derzeit gibt in der Oper ein kurzer Schlag den Takt vor. Der Orchesterton steht aus.

Die Porträts entstanden mit einer eigenen Prüfkamera im Varieté. Die Szenenbilder zeigen die normale Spielkamera aus einem Entwicklerstart kurz vor dem Einsatz. Die stummen Filme sind Aufnahmen mit festem Zeitschritt in Godot. Für Bildzeiten gibt es eigene Messläufe.

[Bruno Kessel](preview/kessel.png) · [Kessel in Bewegung](https://raw.githubusercontent.com/GodModeAI2025/hitman/main/preview/kessel.mp4) · [Der Beifall im Spiel](https://raw.githubusercontent.com/GodModeAI2025/hitman/main/preview/beifall.mp4)

![Der Takt im Opernhaus](preview/takt.png)

## Direkt zur Bühne und zu den Tests

```sh
godot --path . -- --dev --venue=salon --moment
godot --path . -- --dev --venue=train --moment
godot --path . -- --dev --venue=opera --moment
godot --path . -- --dev --venue=circus --moment
godot --path . -- --dev --venue=opera --way
godot --headless --path . --script tests/run_tests.gd
godot --path . --script tests/play_story.gd -- --dev
godot --headless --path . --fixed-fps 30 -- --dev --venue=opera --play --route=zug
godot --path . --resolution 1920x1080 -- --dev --venue=opera --normal --long
godot --path . --resolution 1920x1080 -- --dev --venue=circus --bench
```

- `--dev` öffnet alle fünf Aufträge und schreibt keinen Fortschritt. `--venue` wählt `opening`, `opera`, `circus`, `salon` oder `train`. Mit `--moment` beginnt der Auftrag vier Sekunden vor der jeweiligen Szene.
- In Akt I bleiben die späteren Künste gesperrt. Zum Erproben funktioniert `--way` mit `--dev`. Taste 1 springt zum sichtbaren Ziel, 2 setzt eine Marke, Umschalt+2 ruft die erste und Umschalt+Alt+2 die zweite auf. Taste 3 nimmt beim Schritt einen kleinen Gegenstand mit. G löst die Große Reise zur ersten Marke aus, Alt+G zur zweiten. Mit `--still` ist G die Große Stille.
- `--play` verwendet beschleunigte Wege und Wartezeiten. Im Varieté funktionieren `trap`, `loge` oder `wash`. Im Salon sind es `zug`, `kasse` und `seil`. In Oper, Zirkus und Nachtzug sind es `zug`, `kasse`, `seil` oder `pass`. Der Menütest `play_story.gd` simuliert die Auftragsergebnisse und prüft die Kapitelübergänge. Grafische Durchläufe mit `--play` schreiben nach `user://selfcheck/`. Das Skript `tests/check_selfcheck.gd` prüft das separate lokale Bildarchiv.
- `--normal --long` misst den Moment und drei Hin- und Rückwege mit normaler Besetzung, `--bench` den Moment mit 120 Figuren. Einzelne lange Bilder sind noch möglich. Die Windows-Messung mit RTX 3060 oder RX 6600 steht aus.
- Bei der Navigation meldet Godot Rundungen für Agentenradius und maximale Stufenhöhe.

Der ursprüngliche [Korridor aus M0](preview/der-erste-blick.png) bleibt über `godot --path . res://scenes/venues/toolchain_test.tscn` spielbar.
