# Lichtprobe am Glockentor und unter den zwölf Häusern

Godot 4.8 stable, Metal Mobile, M2 Pro, stumm mit getrenntem Testprofil.
Verglichen wurden der Stand `f292b8a` und der Arbeitsstand zu #119 in der
Spielszene. Der Aufbau erfolgte per Skript. Eingang, Wegscheide, Torhalle und
Glockenkammer wurden mit fester Figur und Kamera in Nahansicht und Übersicht
aufgenommen. Für die bisherigen Gewölbe blieb das HUD dabei aus. Der zentrale
Ausschnitt reicht von 10 bis 90 % der Breite und 24 bis 74 % der Höhe. Jeder
dritte Bildpunkt geht mit 0,2126 R + 0,7152 G + 0,0722 B in den Median ein.

## Helligkeitsmediane auf der Skala 0 bis 255

Jeweils **vorher → nachher**, Seed 1873, 1280 × 800.

| Ort | Eingang nah | Eingang Übersicht | Wegscheide nah | Wegscheide Übersicht |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 28,2 → 22,4 | 23,0 → 19,4 | 19,6 → 15,2 | 24,1 → 19,6 |
| Salzstollen | 19,4 → 14,6 | 22,6 → 16,3 | 15,2 → 10,1 | 22,8 → 16,3 |
| Glutgießerei | 20,2 → 11,0 | 12,4 → 10,4 | 17,6 → 9,1 | 13,3 → 11,4 |

Mit Seed 13 lagen die drei Eingänge in der Nahansicht bei 22,6 / 14,6 / 10,8
und die Wegscheiden bei 15,2 / 10,1 / 6,7. Bei 960 × 540 mit Seed 1873 waren
es 19,2 / 11,4 / 9,7 und 15,2 / 10,1 / 7,0. Die Reihenfolge blieb in beiden
Zoomstufen auch in der Graustufenprobe erkennbar. An der Gießerei bleiben die
Rinnen und der Gussstrahl warm, die Fugen zeigen in der Übersicht einen kalten
Saum. Beim Doppelschlag wurden mit beiden Kampflichtoptionen je drei Bilder
während des Ausweichens verglichen. Schraffur, unmarkierter Schutz hinter
beiden Formen und Hammersilhouette blieben getrennt.

Die Bildzeit der drei Eingänge lag nach 24 Vorlaufbildern über je 90 Bilder
bei 16,67 / 16,67 / 16,67 ms vor und 16,66 / 16,67 / 16,67 ms nach dem
Umbau. Das Limit von 60 Bildern pro Sekunde war aktiv. Godot meldete
5,88 / 4,91 / 8,03 bzw. 6,69 / 5,31 / 4,85 GPU-ms. Das sind einzelne lokale
Messungen, keine belastbare Aussage über die Leistung auf anderen Geräten.

## Mondstahl

Bei 1280 × 800 und 960 × 540 wurden die vier Eingänge, die jeweils erste
Torhalle mit Werkzeugen und der Pfahlzieher bei halber Lebenskraft mit HUD
geprüft. Der nahe Fensterreflex zerfällt zwischen den Bohlen. Am letzten Riegel
bleibt ein Strich. Im Kampf unterscheiden sich die gestraffte Gerade, der
Durchhang der übrigen Seile und die Markierungen I und II auch ohne Farbe.
Die Übersicht zeigt die Wegführung. Für den Vergleich feiner Kerben ist die
Nahansicht günstiger.

[Die automatischen Lichtprüfungen](../tests/test_shaft_light.gd) prüfen unter
anderem die Faktoren 99 bis 96 % gegenüber der Gießerei, die Sichtfreigabe
der Lampen, die Heimkehr und das Fortsetzen beim Torbesuch. Ein Prozentpunkt
beim Streulicht führt bei wechselnden Wachen, Fackeln und Blickwinkeln nicht
immer zu einem messbaren Unterschied im gerundeten Median eines Einzelbilds.
