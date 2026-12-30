# Bis zum Glockentor

Der Seed auf der Karte bestimmt die gesamte Reise. Jede Ebene besteht
aus Eingang, Wegscheide, Grabkammer und Ausgang. Der Eingang führt
nach oben, der Glockenschacht nach
unten. Hinter dem letzten Tor liegt die Glockenkammer.

| Ebene | In der Umgebung sichtbar | Wachen am Eingang | Wachen am Ausgang | Münzen pro Raumkampf |
| --- | --- | --- | --- | ---: |
| 1 · Vorkrypta | Steinplatten und goldene Intarsien | Glockenhüter | Glockenhüter | 8 |
| 2 · Salzstollen | Kristalle und gebogene Salzadern | Ascheschütze, dann Gratspieß | Kantor | 12 |
| 3 · Glutgießerei | Gussrinnen und Öfen | Wegschneider, dann Hetzer | Ascheschütze mit Hetzer, danach Gratspieß mit Kantor | 16 |

Die Kampfregeln bleiben gleich. Die [Wachen](gegner.md) greifen erst an,
wenn du näher kommst. Nach einem Sieg über eine Gruppe hast du wieder
volles Leben und volle Kraft für die nächste. Eine Waffe am Eingang und
eine Rüstung in der freiwilligen Grabkammer sind garantiert. Besiegte
Wachen und aufgehobene Funde bleiben bei der Rückkehr verschwunden.

## Reproduzierbare Wege

[FloorState](../game/floor_state.gd) leitet für jede Ebene einen eigenen
Seed ab. Ebene 1 nutzt den ursprünglichen Wert. Pro weiterer Ebene kommen
104729 hinzu, nach 999999999 geht es bei 0 weiter. Der Raumgenerator
verwendet weiterhin Version 1. Der [Spielstand](spielstand.md) enthält
pro Ebene die bereits besuchten Räume und die noch liegenden Gegenstände.

## Lokale Prüfung mit Godot 4.8

Der [Testpilger](../tests/pilgrim.gd) bewegt sich und greift an. Er kauft
nichts, legt keine Beute an und nutzt keine Fähigkeit. Für die beiden Paare
in der letzten Halle brauchte er bei Seed 13 etwa 36,7 Sekunden und traf
22 Ausweichentscheidungen. Die zwei Säulen stehen dort oben rechts und
unten links. Bei Seed 42 waren es 29,9 Sekunden und 14 Entscheidungen.
Die Zeiten sind Simulationswerte bei 60 Schritten pro Sekunde.

Im Metal-Fenster führte Seed 13 vom Dorf bis zum Glockentor und über
alle drei Ebenen zurück. Die Wegweiser wurden mit simulierten Mausklicks
gewählt. Die Kämpfe liefen mit dem Testpilger. Nach dem Rückweg lagen
102 Münzen und 500 EP im gespeicherten Dorfstand. Die [Tests der
Spielstände](../tests/test_save.gd) prüfen zusätzlich ältere Formate,
Abbrüche und erneutes Betreten der Ebenen.
