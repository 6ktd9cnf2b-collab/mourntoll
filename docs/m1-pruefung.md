# M1 – Das erste Duell prüfen

Godot 4.8.stable.official.6b1d9928d, macOS 27.3, Apple M2 Pro,
Mobile-Renderer mit Metal. Die [Befehle](../README.md#lokal-starten-und-testen)
gelten auch für einen frischen Klon.

## Lokale Ergebnisse nach Issue

| Issue | Prüfung | Beobachtung |
| --- | --- | --- |
| #2 | [Skizze](spielkonzept.md) gedanklich durchgespielt | Der Hammer und der sich füllende Kreis kündigen den Schlag an. Hinter der Tür lockt in der geplanten Demo eine bessere Klinge. |
| #3 | Import, Start und [Testprogramm](../tests/run.gd) | Eine absichtlich falsche Prüfung lieferte Status 1. Nach Entfernen der Probe bestanden 73 Prüfungen einschließlich vier Kontrollen, dass die Testdateien ausgeführt wurden. |
| #4 | [Raum](../tests/test_room.gd) und [Klicks](../tests/test_scene.gd) | Ein zweiter Klick ersetzt das Ziel. Die Figur umgeht die Säule und erreicht die Ecke durch den schmalen Durchgang. Ein unerreichbarer Klick blockiert die nächste Eingabe nicht. |
| #5 | [Kampfregeln](../tests/test_fighter.gd) | Ein Schlag trifft höchstens einmal. Entfernung, Hindernis und Abbruch wirken bis zum Trefferzeitpunkt. Ein tödlicher Treffer löst den Tod einmal aus. |
| #6 | [Begegnung](../tests/test_encounter.gd) und Spielszene | Ununterbrochener Angriff führte zur Niederlage. Sechsmaliges Ausweichen mit anschließendem Konter führte zum Sieg ohne Lebensverlust. Neustart per Schaltfläche und dreimal mit R geprüft. |

Die ersten Testläufe meldeten fehlende Kampfregeln, Wegfindung, Begegnung
und Startszene. Die Klicktests zeigten anschließend sieben Fehler bei
Bildausschnitt, verdeckten Zielen und sofortigem Neustart. Nach Korrektur
blieben Figur und Laufziel sichtbar, die alte Trefferreaktion verschwand.

## Im Spiel nachstellen

1. Im Spiel bei 1280 × 800 und 960 × 540 je drei Bodeneinheiten vom
   Startpunkt gerade nach vorn laufen. Unterwegs das Ziel wechseln und
   dann zwischen den Feuerschalen hindurchlaufen. Im lokalen Versuch mit
   simulierten Mausklicks dauerte die gerade Strecke rund 0,6 Sekunden bei
   120 und bei 30 Bildern pro Sekunde. Die Projektion wurde zusätzlich
   ohne Grafikfenster bei 720 × 1080 geprüft.
2. Den Hüter einmal anklicken und abwarten. Er hat mit 2,15 Einheiten mehr
   Reichweite als das Schwert mit 1,65. Drei Hammertreffer besiegen die
   Spielfigur. Nach dem Neustart haben beide wieder 100 Leben.
3. Beim Ausholen auf freien Boden außerhalb des Kreises klicken. Dafür
   bleiben 0,95 Sekunden. Während der 1,1 Sekunden Erholung erneut auf
   den Hüter klicken. Ein Bodenklick unterbricht auch den eigenen Anlauf
   oder das Ausholen. Die Erholung nach einem Schlag bleibt erhalten.

## Grenzen

Die grafischen Läufe verwendeten simulierte Eingaben. Die Beobachtung einer
Person ohne Vorwissen gemäß #1 steht aus. Vor weiteren Räumen prüfen, ob sie
den Wechsel zwischen Angriff und Ausweichen selbst entdeckt und die Warnzeit
ausreicht. Ein separater Linter und eine prozentuale Abdeckungsmessung sind
im Projekt nicht eingerichtet.
