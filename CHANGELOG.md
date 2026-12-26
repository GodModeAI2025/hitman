# Änderungen

## 26.12.2026 · M0 · Licht und Schatten im Korridor

- Die neue gerichtete Sonne wirft die Schatten der fünf Fensterfassungen und der bewegten Figuren auf den Boden. Glas, Lichtfärbung und Nebel verwenden dieselbe Fensterzeichnung.
- Die Türflügel schirmen zwei Lichtquellen ab. Der Lichtstreifen folgt der Türbewegung.
- Beim Erkennen läuft einmalig ein Lichtbogen über den Boden. Der Goldfaden im Mantel reagiert auf die Ankunft des Bogens. Sichtprüfung und Reichweite bleiben unverändert.
- Acht zusätzliche Tests decken Lichtquellen, Schattenmasken und den Verlauf des Impulses ab. 4K-Bild und Clip aktualisiert.

## 26.12.2026 · M0 · Der erste Blick

- Begehbarer Korridor mit zwei Türen, Kollisionsflächen, Navigation und einer Sichtprüfung.
- Auflösung des Startfensters auf 2560 × 1440 erhöht. Figuren mit Kopf-, Rumpf-, Arm- und Beinbewegungen versehen.
- Farbige Glasprojektionen, gerichtete Schatten, volumetrischer Nebel, indirektes Licht und Materialreflexionen ergänzt.
- Physikbewegung interpoliert, Worker-Zahl begrenzt und den Sichtkegel vor dem ersten Einsatz vorbereitet. Seine Randstrahlen werden pro Bild höchstens einmal berechnet.
- Wiederholbare Kamerafahrt, Funktionstests, Lastmessung, PNG-Aufnahmen und stumme Videovorschau ergänzt.
- VSync aktiviert. Der Messtest erfasst zusätzlich das 99. Perzentil der Bildzeiten, langsame Bilder und die Renderzeiten von CPU und GPU. Zwei weitere Tests prüfen Armbewegung und Schleichhaltung.
