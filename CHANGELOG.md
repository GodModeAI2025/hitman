# Änderungen

## 26.12.2026 · M0 · Der erste Blick

- Begehbarer Korridor mit zwei Türen, Kollisionsflächen, Navigation und einer Sichtprüfung.
- Auflösung des Startfensters auf 2560 × 1440 erhöht. Figuren mit Kopf-, Rumpf-, Arm- und Beinbewegungen versehen.
- Farbige Glasprojektionen, gerichtete Schatten, volumetrischer Nebel, indirektes Licht und Materialreflexionen ergänzt.
- Physikbewegung interpoliert, Worker-Zahl begrenzt und den Sichtkegel vor dem ersten Einsatz vorbereitet. Seine Randstrahlen werden pro Bild höchstens einmal berechnet.
- Wiederholbare Kamerafahrt, Funktionstests, Lastmessung, PNG-Aufnahmen und stumme Videovorschau ergänzt.
- VSync aktiviert. Der Messtest erfasst zusätzlich das 99. Perzentil der Bildzeiten, langsame Bilder und die Renderzeiten von CPU und GPU. Zwei weitere Tests prüfen Armbewegung und Schleichhaltung.
