# M3 · Dorf und dauerhafter Fortschritt

Die lokale Prüfung lief mit Godot 4.8 stable und Metal auf einem Apple
M2 Pro. Ein frischer Klon ließ sich importieren. Der [Testlauf](../README.md)
meldete **897 Prüfungen und null Fehler**. Die Warnung bei Seed 2828 gehört
zum vorgesehenen Ersatzplan. Der anschließende Spielstart und zweite
Abstieg veränderten keine versionierten Dateien.

## Spielwege mit simulierten Eingaben

Getrennte Godot-Prozesse verwendeten isolierte Testdateien. Die Eingaben
gingen im Spielfenster an die sichtbaren Ziele und Bedienelemente.

| Lauf | Beobachtung |
| --- | --- |
| 1873, Dorf | Odo angesprochen, Rabans Auslage angesehen und bei Enna einen Heiltrank für 8 Münzen gekauft. Nach Prozessneustart blieben Gespräch, Trank und 22 Münzen erhalten. |
| 1873, Vorkrypta | Wuchtstoß im Kampf eingesetzt, Zweihänder angelegt und Bannschlag gewählt. An der Wegscheide beendet. |
| 1873, Fortsetzen | Die Wegscheide lud mit 100 EP, Bannschlag, 22 Schaden und 30 Münzen. In der Grabkammer das Ringhemd angelegt und beim zweiten Hüter den Hammerschlag unterbrochen. |
| 1873, Rückkehr | Nach erneutem Prozessstart im Dorf auf Stufe 3 mit 38 Münzen, beiden Ausrüstungsteilen und dem Heiltrank. |
| 1874, nächster Abstieg | Den Dorfstand im frischen Klon fortgesetzt, direkt wieder abgestiegen und mit Stufe 5, 54 Münzen und einer seltenen Eisenpike zurückgekehrt. |
| 42, direkter Weg | Ohne Ton, Gespräch oder Kauf beide Kämpfe mit normalen Angriffen und Ausweichen gewonnen. Rückkehr mit 46 Münzen. |
| 42, Niederlage | Ohne Ausweichen verloren. „Erneut versuchen“ stellte den bewachten Eingang mit vollem Leben und ohne alten Fund her. |

Die Bildkontrolle umfasste 1280 × 800 und 960 × 540. Im Dorf enden die
Zeiger jetzt über den Köpfen der Personen. Die Treppe trägt eine eigene
Beschriftung. Die [Dorfprüfung](dorf.md) beschreibt die sechs Haltepunkte.

## Abdeckung der Issues

- **#13** · [Aufstiege und Fähigkeiten](../tests/test_skills.gd) prüfen
  mehrere Schwellen auf einmal, Auswahl per Klick und Tab, Kosten,
  fehlende Kraft, Wartezeit, Entfernung und Sichtlinie. Nach einem Aufstieg
  war die neue Fähigkeit zuerst nicht per Tab erreichbar. Die korrigierte
  Fokusreihenfolge ist durch einen Test abgesichert.
- **#14** · [Dorf](../tests/test_village.gd) und [Startszene](../tests/test_scene.gd)
  prüfen den direkten Zugang, die Rückkehr und den sicheren Neustart.
  Nach einer Niederlage blieben anfangs zwei Aktionsknöpfe sichtbar.
  Jetzt steht nur der Neustart zur Verfügung.
- **#15** · [Katalog](../tests/test_loot.gd) und [Handel](../tests/test_trade.gd)
  prüfen 30 Vorlagen, eigene Symbole, Preise, Kauf, Verkauf, Abbruch,
  Doppelklick, Geld- und Platzgrenzen sowie Heilmittel. Nach dem Kauf
  öffnet **I** den Rucksack jetzt direkt aus der Händleransicht.
- **#16** · [Spielstandtests](../tests/test_save.gd) prüfen die Migration
  von Version 1, unzulässige Daten, eine blockierte Schreibstelle,
  einen abgebrochenen Schreibvorgang, beschädigtes JSON und den Rückgriff
  auf die Sicherung. Die Sperre für neuere Versionen erfasst nun auch
  die Sicherung und den Dungeon-Generator. Nach Fortsetzen und Niederlage
  im Glockenschacht bleiben der erste Hüter besiegt und seine Belohnungen
  genau einmal vorhanden.

## Offene Abnahme

Für die Roadmap fehlt weiterhin ein unbegleiteter Spieltest mit einer
Person ohne Vorwissen. Besonders beobachten, ob sie den Weg am Brunnen
erkennt, den ersten Kampf gewinnt, den Fund anlegt und nach dem Neustart
die Reise fortsetzt. Die simulierten Eingaben erlauben keine Aussage
darüber, wie leicht das beim ersten Versuch fällt.

Eine prozentuale Testabdeckung und ein separater GDScript-Linter sind im
Projekt nicht eingerichtet. Die Tests simulieren Schreibfehler und
unvollständige Dateien. Ein Stromausfall während eines Dateisystemzugriffs
wurde nicht erprobt.
