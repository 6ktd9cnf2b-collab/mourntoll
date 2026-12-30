# Raumteile des Gewölbes

## Maßstab und Aufbau

Eine Godot-Einheit entspricht einem Meter. Im [Grundriss](../game/room.gd)
sind die beiden Koordinaten X und Z der Szene. Y gibt die Höhe an. Der
Ursprung liegt in der Mitte des 16 × 14 Meter großen Raums.

Die [Krypta](../art/crypt.gd) setzt den Boden aus einen Meter tiefen Platten zusammen.
Die Lage der 1,5 Meter breiten Säulen, der Trennwand und der Durchgänge
kommt aus demselben Grundriss wie die Wegsuche. An der Mitte jeder
verbundenen Außenwand bleiben zwei Meter offen. Der Klickpunkt liegt
60 Zentimeter vor der Schwelle. Die Steine dahinter zeigen die Richtung
zum Nachbarraum. Der Übergang erfolgt am Klickpunkt.

An den kamerafernen Mauern stehen die hohen Bauten. Vorne lassen niedrige
Sockel den Blick auf die Wege frei. Verdeckt eine Säule oder Innenwand
eine Figur, einen Fund oder das Laufziel, bleibt nur ihr Sockel stehen.
Der Sockel zeigt weiterhin den gesperrten Bereich.

Feuerschalen rahmen die Durchgänge ein. Die Ausgangstreppe unterscheidet
sich von der Eingangstreppe durch zwei Feuer auf den oberen Pfosten.
Beide Treppen haben sieben Stufen mit je vier Zentimetern Höhe. Die Figur
und der [Beutebeutel](../art/pouch.gd) stehen auf der Höhe des jeweiligen
Tritts. Die Beutel erkennt man am gebundenen Hals und zwei hellen Rauten.

## Motive der Ebenen

| Ebene | Architektur | Boden |
| --- | --- | --- |
| Vorkrypta | Spitzbögen, gebrochene Grabplatten, Kerzen und viereckige Pfeiler | Abgegriffener Stein und Messingring |
| Salzstollen | Gestaffelte Bruchflächen und Kristallfächer auf geschichteten Sockeln | Ungleich breite Platten und gebogene Salzadern |
| Glutgießerei | Gesprungene Öfen, hängende Glockenformen und achteckige Tiegel | Genietete Randplatten, Lüftungsschlitze und Gussrinnen |

Die Einlagen liegen flach unter den Lauf- und Angriffsmarkierungen.
Kristalle und Öfen sitzen an den kamerafernen Mauern. Die Formen
unterscheiden die Ebenen auch ohne Farbe. Am letzten Ausgang hängt
über der Treppe eine Glocke am Joch. Ihr Umriss entsteht aus dem
Querschnitt von Klöppel, Schlagring, Flanke und Krone.

Der [Oberflächenshader](../art/masonry.gdshader) nutzt eine einmal pro Prozess
erzeugte, nahtlos wiederholbare Körnung. Er betont Kanten, Salzablagerungen
und Ruß am Mauerwerk. Jeder Raum hat ein gerichtetes Licht über der nächsten
Schwelle. Die Position folgt demselben Ziel wie das sichtbare Glockensignal.
Weiche Schatten direkt unter dem Pilger und bis zu zwei Gegnern ergänzen
den gerichteten Schattenwurf. Beutel und Laufziele lösen nur die Sichtfreigabe aus.

## Quellen und Prüfung

Modelle, Materialfarben und Licht der Raumteile und Beutel entstehen aus
eigenem GDScript, Shadercode und Godots Grundformen. Die Skripte sind die Quelldateien.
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

### Vergleich der Architektur in #27

Auf dem M2 Pro mit Godot 4.8, Metal und 1280 × 800 wurden der Eingang
(Seed 13) und der Ausgang (Seed 42) aller drei Ebenen mit dem Stand
`f4e8448` verglichen. Die Kamera blieb gleich. Für die Sichtprobe entstand
je Raum eine Aufnahme ohne HUD, zusätzlich in Graustufen.

Für die Messung mit eingeblendetem HUD und deaktiviertem VSync griff der
Pilger von (0,55 m, 0,20 m) das erste Ziel bei (1,70 m, −1,15 m) an.
Nach 14 Bildern wurden 180 aufeinanderfolgende Zeitabstände zwischen
`RenderingServer.frame_post_draw` erfasst. Die Simulation lief in Echtzeit
ohne `--fixed-fps`. Die Tabelle zeigt das 95. Perzentil in Millisekunden.

| Ebene | Eingang vorher | Eingang nachher | Ausgang vorher | Ausgang nachher |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 13,91 | 13,45 | 12,91 | 8,86 |
| Salzstollen | 13,10 | 8,52 | 14,16 | 8,56 |
| Glutgießerei | 13,12 | 8,63 | 13,44 | 15,21 |

Alle sechs Stichproben blieben im Ziel von 16,7 ms für mindestens 95 %
der Bilder. Das Ergebnis gilt für diese Szenen auf dem geprüften Rechner.
Eine unabhängige KI-Sichtprüfung ordnete alle sechs unbeschrifteten Bilder
anhand der Architektur richtig zu. Die menschliche Sichtprobe steht noch aus.
