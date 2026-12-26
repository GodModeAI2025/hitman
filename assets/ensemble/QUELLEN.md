# Darsteller in Kunststück

Die sechs bekleideten Spielfiguren verwenden CC0-Daten der MakeHuman Community. Die verarbeiteten Netze und Texturen liegen direkt als Godot-Ressourcen vor.

- [MakeHuman System Assets, CC0](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) und [Archiv](https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip)
- [MPFB-Daten](https://github.com/makehumancommunity/mpfb2/tree/master/src/mpfb/data), [Lizenz der Assets](https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.ASSETS.md) und [Hinweise zu den erzeugten Modellen](https://static.makehumancommunity.org/mpfb/faq/can_i_sell_models.html)

| Datei | Inhalt und Anpassung |
|---|---|
| `role0.res` bis `role5.res` | Ausgangsnetz base.obj mit Körperformen aus macrodetails, Augen, Haaren, Brauen, Kleidung und Schuhen. An das 13-Gelenk-Skelett des Spiels angepasst, Haut unter Kleidung entfernt, Gewichte und Detailstufen erzeugt. Die Verschiebungen für den Lidschluss und die Mundwinkel aus [expression/units](https://github.com/makehumancommunity/mpfb2/tree/master/src/mpfb/data/targets/expression/units) stecken in den Vertexfarben der Haut. |
| `map1_*.res` | Auf die benötigten Partien maskierte Hauttexturen |
| `map2_0.res` | high-poly eyes mit brown_eye |
| `map3_*.res` | short01–04 und bob01–02 |
| `map5_*.res` | male_elegantsuit01 und female_elegantsuit01, Farbvarianten im Shader. shoes04 und shoes06 verwenden Vertexfarben. |
| `map6_*.res` | eyebrow001 und eyebrow005 |

| Rolle | Körperform | Haut | Haar |
|---|---|---|---|
| 0 | caucasian-male-young | young_caucasian_male | short02 |
| 1 | caucasian-male-old | old_caucasian_male | short04 |
| 2 | african-male-young | young_african_male | short01 |
| 3 | caucasian-female-young | young_caucasian_female | bob02 |
| 4 | asian-female-young | young_asian_female | bob01 |
| 5 | caucasian-male-young | middleage_caucasian_male | short03 |

Die Rollennummern bezeichnen die Modelle. Figuren, Namen, Kostümteile wie Zylinder, Ansteckblume und Stickerei sowie die Bewegungsabläufe entstehen im Projekt. Das Spiel benötigt weder MakeHuman noch MPFB zur Laufzeit.

Für die beiden neuen Hauptrollen in M2 bilden Modell 5 (Roth) und Modell 2 (Brandt) die Grundlage. Brillenfassung, Fliege, Tuch, Knöpfe, die Anpassungen der Gesichter und die Materialeffekte entstehen in `figure.gd` und `cloth.gdshader`. Die Porträts in der Vorschau sind Renderbilder der Spielmodelle.
