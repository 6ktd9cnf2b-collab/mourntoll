# Raumteile des Gewölbes

## Maßstab und Aufbau

Eine Godot-Einheit entspricht einem Meter. Im [Grundriss](../game/room.gd)
sind die beiden Koordinaten X und Z der Szene. Y gibt die Höhe an. Der
Ursprung liegt in der Mitte des 16 × 14 Meter großen Raums.

Die [Raumdarstellung](../art/crypt.gd) übernimmt Lage und Größe von
Säulen, Felsen, Öfen, Trennwänden und Durchgängen aus demselben Grundriss
wie die Wegsuche. An der Mitte jeder
verbundenen Außenwand bleiben zwei Meter offen. Der Klickpunkt liegt
60 Zentimeter vor der Schwelle. Die Steine dahinter zeigen die Richtung
zum Nachbarraum. Der Übergang erfolgt am Klickpunkt.

An den kamerafernen Mauern stehen die hohen Bauten. Vorne lassen niedrige
Sockel den Blick auf die Wege frei. Verdeckt ein Hindernis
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
| Vorkrypta | [Steinsarg](../art/tomb.gd) mit gebrochenem Nimbus, Grabkreuz und Kerzen unter Spitzbögen | Steinplatten, Messingring und ausgefranste Läufer |
| Salzstollen | [Salzlore](../art/mine.gd) mit Spitzhacke, Felsinseln, Grubenholz und Seillampen | Durchgehender Fels mit Salzadern und Gleisen zwischen den Inseln |
| Glutgießerei | [Kipptiegel](../art/foundry.gd) mit Handrad, Ketten und Schmelze, seitliche Öfen und Glockenformen | Genietete Randplatten und Gussrinnen unter begehbaren Rosten |

Die Einlagen liegen flach unter den Lauf- und Angriffsmarkierungen.
Vier Grundrisse je Ebene bestimmen die Laufwege. Begonnene Abstiege
behalten die [Geometrie ihrer Generatorversion](spielstand.md).
Am letzten Ausgang hängt
über der Treppe eine Glocke am Joch. Ihr Umriss entsteht aus dem
Querschnitt von Klöppel, Schlagring, Flanke und Krone.

Der [Oberflächenshader](../art/masonry.gdshader) nutzt eine einmal pro Prozess
erzeugte, nahtlos wiederholbare Körnung und ein Netz aus feinen Rissen.
An abgenutzten und feuchten Stellen reflektiert der Boden das Licht stärker.
Die [Flammen](../art/flame.gdshader) flackern in zwei übereinander aufsteigenden
Schichten. Ein warmes Licht folgt dem Pilger. Mit einem verdeckenden Aufbau
verschwindet dessen eigenes Licht. Jeder Raum hat ein gerichtetes Licht über der nächsten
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
Im Stollen liegt jetzt ein Fels an dieser Stelle. Dort startete der
Pilger in beiden Durchläufen bei (0,25 m, −3,55 m) und griff das Ziel
bei (1,04 m, −4,94 m) an.
Nach 14 Bildern wurden 180 aufeinanderfolgende Zeitabstände zwischen
`RenderingServer.frame_post_draw` erfasst. Die Simulation lief in Echtzeit
ohne `--fixed-fps`. Die Tabelle zeigt das 95. Perzentil in Millisekunden.

| Ebene | Eingang vorher | Eingang nachher | Ausgang vorher | Ausgang nachher |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 13,88 | 14,11 | 13,21 | 13,82 |
| Salzstollen | 13,45 | 13,39 | 13,57 | 12,46 |
| Glutgießerei | 13,43 | 10,95 | 12,77 | 14,02 |

Je nach Raum lagen nach dem Umbau 176 bis 179 von 180 Bildern bei
höchstens 16,7 ms. Damit erreichten alle sechs Stichproben auf diesem Mac
das Ziel von 95 %.

Im nativen Vollbild des MacBook Pro mit 3456 × 2168 Pixeln blieben in
denselben sechs Kampfszenen alle 1080 gemessenen Bildabstände unter
16,7 ms. Das 95. Perzentil lag je nach Szene zwischen 4,46 und 6,82 ms.
Die kurzen Messungen beschreiben diese Kämpfe ohne VSync. Sie treffen
keine Aussage über die Bildrate bei längeren Spielsitzungen.

Die erste Sichtprobe in Graustufen zeigte zu ähnliche Räume. Auch nach einer
Änderung der Grundrisse wirkten sie auf die Testperson wie Gruft oder Höhle.
Daraufhin bekamen die Ebenen jeweils einen eigenen Aufbau mit Grabkreuz,
Lore oder Gusstiegel und eine überarbeitete Beleuchtung. Auch beim dritten
Versuch konnte die Testperson die sechs unbeschrifteten Graustufenbilder
nicht zuordnen. Das Kriterium zur Erkennbarkeit bleibt offen.
