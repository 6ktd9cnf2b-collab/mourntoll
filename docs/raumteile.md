# Raumteile des Gewölbes

## Maßstab und Aufbau

Eine Godot-Einheit entspricht einem Meter. Im [Grundriss](../game/room.gd)
sind die beiden Koordinaten X und Z der Szene. Y gibt die Höhe an. Der
Ursprung liegt in der Mitte des 16 × 14 Meter großen Raums.

Die [Krypta](../art/crypt.gd) setzt Bodenplatten im Meterraster zusammen.
Die Lage der 1,5 Meter breiten Säulen, der Trennwand und der Durchgänge
kommt aus demselben Grundriss wie die Wegsuche. An der Mitte jeder
verbundenen Außenwand bleiben zwei Meter offen. Der Klickpunkt liegt
60 Zentimeter vor der Schwelle. Die Steine dahinter zeigen die Richtung
zum Nachbarraum. Der Übergang erfolgt am Klickpunkt.

Die kamerafernen Mauern tragen Bögen und Banner. Vorne lassen niedrige
Sockel den Blick auf die Wege frei. Verdeckt eine Säule oder Innenwand
eine Figur, einen Fund oder das Laufziel, bleibt nur ihr Sockel stehen.
Der Sockel zeigt weiterhin den gesperrten Bereich.

Feuerschalen rahmen die Durchgänge ein. Die Ausgangstreppe unterscheidet
sich von der Eingangstreppe durch zwei Feuer auf den oberen Pfosten.
Beide Treppen haben sieben Stufen mit je vier Zentimetern Höhe. Die Figur
und der [Beutebeutel](../art/pouch.gd) stehen auf der Höhe des jeweiligen
Tritts. Die Beutel erkennt man am gebundenen Hals und zwei hellen Rauten.

## Motive der Ebenen

| Ebene | Wandnischen | Boden |
| --- | --- | --- |
| Vorkrypta | Banner zwischen den Steinbögen | Messingring um den ersten Pfeiler |
| Salzstollen | Fächer aus türkisfarbenen Salzkristallen | Gebogene Salzadern mit kleinen Rauten |
| Glutgießerei | Kupferne Ofengitter im Feuerschein | Rechtwinklige Gussrinnen mit glühendem Kern |

Die Einlagen liegen flach unter den Lauf- und Angriffsmarkierungen.
Kristalle und Öfen sitzen an den kamerafernen Mauern. Die Formen
unterscheiden die Ebenen auch ohne Farbe. Am letzten Ausgang hängt
über der Treppe eine Glocke am Joch. Ihr Umriss entsteht aus dem
Querschnitt von Klöppel, Schlagring, Flanke und Krone.

## Quellen und Prüfung

Modelle, Materialfarben und Licht der Raumteile und Beutel entstehen aus
eigenem GDScript mit Godots Grundformen. Die Skripte sind die Quelldateien.
Es gibt keine externen Modelle oder Texturen, zusätzliche Lizenzen oder
separate Exportdateien für diese Teile. Der [Projektimport](../README.md)
genügt. Beim Spielstart und Raumwechsel baut Godot die Modelle aus den
Skripten auf. Der Raum-Seed bestimmt die Plattenfolge und das Geröll.

Der [Geometrietest](../tests/test_crypt.gd) tastet die Steine an allen vier
Wänden ab und prüft freie Sicht, Stufen und Beutel beim Raumwechsel. Im
lokalen Grafiktest mit Godot 4.8 und Metal auf dem M2 Pro erreichte die
Figur in vier Raumvarianten zehn Türziele und beide Treppen. Die Wege
wurden im isolierten Aufbau mit 60 Simulationsschritten pro Sekunde
abgelaufen. Anhand der Bilder wurden die vordere Ecke geschlossen und
die Bögen neben den Durchgängen abgestützt. Der zweite Durchlauf zeigte
die Figur an allen vier Türseiten und auf beiden Treppen.
