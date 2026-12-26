# Kunststück

Ein 3D-Schleichspiel über den Bühnenmagier Aurel Sand. Im ersten spielbaren Techniktest führt sein Weg durch einen beleuchteten Korridor voller Gäste. Wer geradeaus auf die erste Tür rechts zuläuft, sieht, wie ein Beobachter heraustritt, sich umdreht und den Magier entdeckt.

[**Fünf Sekunden aus dem Spiel ansehen**](https://raw.githubusercontent.com/GodModeAI2025/hitman/main/preview/korridor.mp4) · [4K-Bild öffnen](preview/der-erste-blick.png)

![Der Beobachter in der rechten Tür entdeckt den Magier im Licht der Glasfenster.](preview/der-erste-blick.png)

## Starten

Godot 4.8 Stable mit Forward+ und Jolt verwenden. Das Projekt läuft ohne Add-ons oder externe Spieldaten. Im Projektmanager `project.godot` importieren und F5 drücken. Alternativ im Projektordner starten, wenn Godot im Suchpfad liegt.

```sh
godot --path .
```

| Eingabe | Aktion |
|---|---|
| W, A, S, D | Laufen |
| Umschalttaste halten | Gehen |
| Strg oder rechte Maustaste halten | Schleichen |
| Mit linker Maustaste ziehen | Kamera drehen |
| Escape | Probe schließen |

## Aktueller Umfang

M0 umfasst den Korridor, zwei Türen, 60 Pfadfiguren und zehn Navigationsagenten. Die Figuren bewegen sich mit animierten Skeletten. Missionen, Magie, Spielstände und Ton folgen in späteren Entwicklungsständen.

Die Sonne fällt durch fünf Rosettenfenster. Zwischen den Bleifassungen entstehen farbige Lichtstreifen auf Marmor und Teppich. Beim Öffnen der Tür wandert der Schatten des Türflügels über den Boden.

Sobald der Beobachter den Magier entdeckt, läuft ein goldener Lichtbogen durch sein Sichtfeld. Beim Kontakt leuchtet die Stickerei auf dem Rücken des Magiers kurz auf. Der Bodenkeil bleibt sichtbar, solange der Blickkontakt besteht. Im Clip ist der Effekt ab etwa 2,2 Sekunden zu sehen.

Das Fenster startet mit 2560 × 1440 Pixeln, sofern die Anzeige es erlaubt. Der stumme Clip wurde mit Godots Filmaufnahme bei festem Zeitschritt erzeugt. Die Wiedergabe mit 60 Bildern pro Sekunde ist kein Leistungstest.

## Prüfen

```sh
godot --headless --path . --script tests/run_tests.gd
godot --path . --resolution 1920x1080 -- --dev --normal
godot --path . --resolution 1920x1080 -- --dev --bench
godot --path . --resolution 1920x1080 -- --dev --hd
```

- Der erste Befehl prüft Spielmechanik, Lichtquellen und den Ablauf des Sichtimpulses ohne grafische Ausgabe.
- `--normal` läuft mit 70 Figuren für 300 Physiktakte nach der Aufwärmphase. `--bench` misst 300 gerenderte Bilder mit 120 Figuren rund um den ersten Blick. Beide schreiben Bildzeiten, Anzahl der Bilder über 16,67 und 33 ms, Sichtstrahlen und Zeichenaufrufe ins Terminal.
- `--hd` speichert vier PNGs im ausgegebenen Benutzerordner. Das Auslesen der Grafikkarte kann einzelne Bilder verzögern.
- `tests/check_selfcheck.gd` prüft das lokale Abnahmearchiv mit den ursprünglichen Vergleichsbildern und dem Bericht. Diese Unterlagen sind vom öffentlichen Projekt getrennt.

Die Bildausgabe ist mit dem Bildschirm synchronisiert. Die gerenderten Kurztests liefen auf einem Apple M5 Max. Die Windows-Messung mit RTX 3060 oder RX 6600 steht aus. Beim Backen des Navigationsnetzes meldet Godot zwei Rundungen für Agentenradius und Stufenhöhe.
