# Spielstand und Wiederherstellung

Mourntoll führt eine lokale Reise. **Fortsetzen** zeigt Ort, Stufe und
Münzen. **Neues Spiel** fragt bei vorhandenem Stand nach, bevor die
neue Reise im Dorf den bisherigen Fortschritt ersetzt.

## Wo geht es weiter?

| Zeitpunkt | Sicherer Stand |
| --- | --- |
| Neues Spiel | Dorfplatz mit Startausrüstung, Wuchtstoß und 30 Münzen |
| Im Dorf | Nach Gespräch, Handel und Änderungen im Inventar oder an der Fähigkeit |
| Abstieg und Raumwechsel | Am sicheren Eintrittspunkt des jeweiligen Raums |
| Während eines laufenden Kampfes | Stand vor dem Kampf, einschließlich der damals vorhandenen Heilmittel |
| Sieg | Besiegter Hüter, Erfahrung, Münzen und gegebenenfalls ein Fund am Boden |
| Nach einem Kampf | Auch Änderungen an Beute, Ausrüstung, Rucksack und Fähigkeitsauswahl |
| Rückkehr | Am Dorfbrunnen mit allem, was du trägst. Der nächste Abstieg hat einen neuen Seed. |

Du kannst das Fenster schließen. Das Spiel schreibt bei den genannten
Ereignissen. Es speichert keine laufende Bewegung oder Schlaganimation.
Nach einer Niederlage stellt **R** den letzten sicheren Stand im Speicher
wieder her. Nach dem Beenden lädt **Fortsetzen** den letzten erfolgreich
geschriebenen Stand. Mitgebrachte Ausrüstung und besiegte Hüter bleiben
erhalten. Was nach der Rückkehr noch im alten Gewölbe liegt, bleibt zurück.

## Dateien und Fehler

Godot speichert unter `user://journey.json`. Unter macOS liegt die Datei
normalerweise in `~/Library/Application Support/Godot/app_userdata/Mourntoll/`.
Der [Speichercode](../game/save_store.gd) schreibt zuerst `journey.json.tmp`,
liest die Datei zurück und prüft Inhalt und Spielregeln. Erst dann verschiebt
er den gültigen Hauptstand nach `journey.json.bak` und setzt die geprüfte
Datei an dessen Stelle. Eine unvollständige temporäre Datei wird beim
Laden ignoriert.

Fehlt die Hauptdatei oder ist sie beschädigt, bietet das Spiel die letzte
gültige Sicherung mit einem Hinweis an. Bei einem Schreibfehler bleibt die
Reise im Arbeitsspeicher spielbar. **Nicht gespeichert** warnt vor dem
Beenden. Nach einem vorübergehenden Schreibfehler versucht es das Spiel
am nächsten sicheren Punkt erneut.

Erkennt das Spiel eine neuere Datei- oder Generatorversion, eine nicht
lesbare Datei oder eine Datei über 64 KiB, sperrt es Schreibzugriffe.
Das gilt auch für die Sicherung. Verwende bei einer neueren Version die
passende Spielfassung. **Ohne Speichern spielen** lässt die Dateien unberührt.

## Datenformat

[Version 2](../game/checkpoint.gd) ist JSON. `hero` bezeichnet den Pilger
(`pilgrim`), `quest` den Auftrag (`find_bell`). `returned` und `spoke`
beschreiben Rückkehr und Gespräch. `xp` bestimmt die freigeschalteten
Fähigkeiten. `active` ist die ID der gewählten Fähigkeit. `gold` enthält
die Münzen. Jeder Gegenstand speichert Vorlage, Zusatz und Bonus sowie
Ausrüstungsplatz oder Rasterposition. Kampfwerte werden daraus berechnet.

Im Dorf ist `level` leer. Unter der Erde sichern Seed und Generatorversion
den Plan. Raum-IDs, besuchte Räume, die verbleibende Wache, Lebenspunkte
und Bodenfunde bestimmen den Zustand. Beim Laden prüft das Spiel unter
anderem Wertebereiche, bekannte IDs, belegte Felder und begehbare Orte.

Die unterstützte Vorversion 1 enthält noch keine Felder für die aktive
Fähigkeit und das Gespräch. Beim Laden gelten Wuchtstoß und ein ausstehendes
Gespräch. Erst beim nächsten Speichern entsteht Version 2. M2 hatte noch
keine Spielstanddatei.
