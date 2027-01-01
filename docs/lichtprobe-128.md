# Lichtprobe im zweiten Schacht

Die Spielszene lief stumm in Godot 4.8 mit Metal Mobile auf einem M2 Pro.
Ein Skript stellte mit Seed 1873 die gewünschten Zustände her und nahm
beide Zoomstufen bei 1280 × 800 und 960 × 540 auf. Diese Sichtprüfung
ergänzt die [Lichtprobe der drei Gewölbe](lichtprobe-119.md).

## Die neun Wechsel im selben Raum

Für den Vergleich blieb der Pilger am Start im leeren Eingang AE der
ersten Ebene stehen. Schiefer und Kamera blieben gleich. Ausgeblendet
waren HUD, Gegner, lokale Lampen, Nebel, Wasser und die Lichtspuren
der Aufgaben. Das Pilgerlicht blieb an. Für jede der 40 Ebenen kamen
die jeweilige Farbreihe und die Stärke des Streulichts aus
[VaultLight](../art/vault_light.gd) zum Einsatz.

Die Tabelle zeigt bei 1280 × 800 die **mittleren Grauwerte von 0 bis 255**
im zentralen Ausschnitt. Die Messung erfasst entlang beider Achsen jeden
dritten Bildpunkt zwischen 10 und 90 % der Breite und 24 und 74 % der Höhe.
Ein Bildpunkt zählt mit 0,2126 R + 0,7152 G + 0,0722 B des sRGB-Bildes.
Der Mittelwert erfasst auch kleine Änderungen, bei denen der Median
auf demselben Grauwert bleibt.

| Ebenen | Wechsel | Streulicht | Nah | Übersicht |
| --- | --- | ---: | ---: | ---: |
| 04 → 05 | Mondstahl → Knochenasche | 96 → 95 % | 21,442 → 21,341 | 9,891 → 9,741 |
| 08 → 09 | Knochenasche → Salz und Asche | 92 → 91 % | 21,199 → 21,189 | 9,508 → 9,485 |
| 12 → 13 | Salz und Asche → Mondstahl | 88 → 87 % | 21,023 → 20,974 | 9,216 → 9,191 |
| 16 → 17 | Mondstahl → Nachtviolett | 84 → 83 % | 20,815 → 20,786 | 8,970 → 8,800 |
| 20 → 21 | Nachtviolett → Grünspan | 80 → 79 % | 20,621 → 20,519 | 8,577 → 8,531 |
| 24 → 25 | Grünspan → Knochenasche | 76 → 75 % | 20,367 → 20,346 | 8,280 → 8,128 |
| 28 → 29 | Knochenasche → Nachtviolett | 72 → 71 % | 20,176 → 20,078 | 7,880 → 7,855 |
| 32 → 33 | Nachtviolett → Grünspan | 68 → 67 % | 19,888 → 19,886 | 7,606 → 7,508 |
| 36 → 37 | Grünspan → Salz und Asche | 64 → 63 % | 19,708 → 19,613 | 7,257 → 7,161 |

Die rein lineare Farbkorrektur hellte die Nahansicht von Ebene 24 auf
25 um 0,04 auf. Seit die Abstimmung den linearen Grauwert doppelt und
den des angezeigten Farbtons einfach gewichtet, sank der Mittelwert in
dieser Probe bei jedem Schritt. Bei 960 × 540 sank er von Ebene 01 bis
40 in der Nähe von 20,297 auf 18,079 und in der Übersicht von 9,404
auf 6,401. Einzelne Schritte sind mit bloßem Auge kaum zu unterscheiden.
Im Spiel ändern auch Material, Fackeln und Bewegung die Helligkeit.

## Kämpfe und Rückkehr

Mit HUD und regulärer Ausstattung wurden die Eingänge, die erste Torhalle
jeder Ebene und die zehn Schlusskämpfe aufgenommen. Weitere Aufnahmen
zeigen die wechselnden Angriffsbahnen und freien Ziele in Graustufen.
Das Skript setzte die Figur dazu an den jeweils geforderten Ort.

- Auf der Waage verdeckte ein Brunnen die freie Schale. Die Sichtfreigabe
  erfasst nun auch die Ziele. Am Gussbett und bei den Hämmern trennt die
  neue Höhe die Beschriftung von Zielring und Lebensbalken.
- Am Bogen geben gesetzte Stützen den Blick auf Figur und Laufziel frei.
  Beim Steuermann unterscheiden sich Schwenk, Rücklauf und gerader Stoß.
  Das Münzloch bleibt bei den vier Drehungen zu erkennen.
- Beim Käufer bleibt der dunkle Faden zwischen den hellen Rändern sichtbar.
  Bei Ebbe und Flut unterscheiden sich Insel, Steg und Riegel. In der
  letzten Schicht bleiben die vier Griffe und der freie Tritt voneinander
  getrennt. Kleine Zahlen und Kerben sind in der Nahansicht deutlicher.

Die [automatischen Prüfungen](../tests/test_shaft_light.gd) vergleichen
das Streulicht beider Zoomstufen mit der Glutgießerei, die Farbtöne aller
40 Ebenen und in jedem der zehn Level das Dorflicht beim Torbesuch sowie
die Beleuchtung nach Laden und Rückkehr.
