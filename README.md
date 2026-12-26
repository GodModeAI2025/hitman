# Kunststück

Aurel Sand ist für einen Abend im Kaltbrunner Varieté „Zum Goldenen Ärmel“ gebucht. Zwischen Kasse, Loge und Bühne folgt er dem Direktor Bruno Kessel. Während seiner Nummer darf er auf die Bühne. Dann schauen allerdings auch alle hin.

[**Kessel in Bewegung**](https://raw.githubusercontent.com/GodModeAI2025/hitman/main/preview/kessel.mp4) · [Der Beifall im Spiel](https://raw.githubusercontent.com/GodModeAI2025/hitman/main/preview/beifall.mp4) · [Bühnenbild in 4K](preview/beifall.png)

![Bruno Kessel vor dem Publikum im Varieté](preview/kessel.png)

## Spielen

Das eigenständige 3D-Schleichspiel läuft mit **Godot 4.8 Stable**, Forward+ und Jolt ohne Add-ons. Im Projektmanager `project.godot` importieren und F5 drücken oder im Projektordner starten.

```sh
godot --path .
```

Der erste Auftrag „Der Eröffnungstrick“ enthält vier Bereiche, 45 Nichtspielerfiguren, vier Gelegenheiten, drei Ausgänge und fünf Kostüme. Wähle im Koffer vier Zauber, drei Requisiten und eine Große Nummer. Wer ohne Zauber spielen will, kann sich zuerst beim Gast links im Saal umhören. Mit dem Abschluss der Mission wird der Fortschritt lokal in `user://kampagne.json` gespeichert.

| Eingabe | Aktion |
|---|---|
| W A S D, Umschalt, Strg oder rechte Maustaste | Laufen, gehen, schleichen |
| Linke Maustaste ziehen, Q oder R | Kamera drehen, zur Seite lehnen |
| E | Aktion am nächsten Objekt, Tür oder Truhe öffnen und schließen, Versteck verlassen |
| F | In eine offene Truhe steigen, Kostüm wechseln, vorbereitete Bühnenkiste verschieben |
| X | Getragene Person ablegen |
| B | Blick des Magiers |
| 1–4, G | Zauber, Große Nummer |
| 5–7 oder Mausrad und kurzer Linksklick | Requisite einsetzen |
| M, Esc | Karte, Pause und Hilfe |

![Aurel auf der Bühne, im Lichtstreifen steht Kessel, rechts fallen die Karten.](preview/beifall.png)

## Entwicklungsstand M1

Die [Figuren](assets/ensemble/QUELLEN.md) verwenden sechs angepasste Modelle mit verschiedenen Frisuren, Stoffen und Körpermaßen. Haut, Augen, Lider, Mundwinkel und Hände sind Teil der animierten 3D-Modelle. In der Nähe fallen noch wiederkehrende Gesichter, scharfe Haaransätze und vereinfachte Handbewegungen auf. Die Räume sind unterschiedlich weit ausgestaltet. Der Ton steht aus.

Für die Porträtaufnahme steht Kessel vor einer eigenen Prüfkamera im Spielraum. Beim Beifall läuft die normale Spielkamera. Die beiden stummen Filme entstehen mit festem Zeitschritt in Godots Filmaufnahme. Die Wiedergabe mit 60 Bildern pro Sekunde ist kein Leistungstest.

## Direkt zur Bühne und zu den Tests

```sh
godot --path . -- --dev --moment
godot --headless --path . --script tests/run_tests.gd
godot --headless --path . --fixed-fps 30 -- --dev --play --route=trap
godot --path . --resolution 1920x1080 -- --dev --normal --long
godot --path . --resolution 1920x1080 -- --dev --bench
```

- `--moment` beginnt vier Sekunden vor dem Beifall. Im Entwicklermodus bleibt der Spielstand unberührt.
- Die automatisierte Route akzeptiert `trap`, `loge` oder `wash`. Sie nutzt beschleunigte Spielzeit für Wartezeiten und Wege. Grafische Durchläufe schreiben Bilder nach `user://selfcheck/M1/`. Das Skript `tests/check_selfcheck.gd` dient der Prüfung eines separaten lokalen Bildarchivs.
- `--normal --long` misst den Beifall und drei Wege durch den Saal mit 45 Figuren. `--bench` belastet dieselbe Szene mit 120 Figuren. Einzelne Bilder überschreiten 16,67 ms auf dem getesteten M5 Max. Die Windows-Messung mit RTX 3060 oder RX 6600 steht aus.
- Bei der Navigation meldet Godot Rundungen für Agentenradius und maximale Stufenhöhe.

Der ursprüngliche [Korridor aus M0](preview/der-erste-blick.png) bleibt über `godot --path . res://scenes/venues/toolchain_test.tscn` spielbar.
