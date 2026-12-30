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
| Vorkrypta | Geflügelte Trauernde auf dem [Steinsarg](../art/tomb.gd), Grabnischen und vergitterte Arkaden | Abgetretene Steinplatten, Wachsreste, Messingring und ausgefranste Läufer |
| Salzstollen | [Salzlore](../art/mine.gd) mit Spitzhacke, gebrochene Felswände, Grubenholz und Seillampen | Salzkrusten, Geröll und Gleise zwischen den Felsinseln |
| Glutgießerei | [Kipptiegel](../art/foundry.gd) mit Handrad und fließender Schmelze, Ofenrohre und Feuer hinter Rosten | Genietete Randplatten, Ölflecken und Gussrinnen unter begehbaren Rosten |

Die Einlagen liegen flach unter den Lauf- und Angriffsmarkierungen.
Vier Grundrisse je Ebene bestimmen die Laufwege. Begonnene Abstiege
behalten die [Geometrie ihrer Generatorversion](spielstand.md).
Am letzten Ausgang hängt
über der Treppe eine [Glocke](../art/bell.gd) am Joch. In der Glockenkammer
schwingen Flanke, Schlagring und Krone gemeinsam. Der Klöppel pendelt separat.

Der [Oberflächenshader](../art/masonry.gdshader) nutzt eine einmal pro Prozess
erzeugte Körnung und einen Atlas mit Kalkstein, Salzgestein, Eisen und Eiche.
Die [Steine](../art/ashlar.gd) haben abgeschrägte Kanten. Relief und
Rauheit folgen den Poren, Rissen und Ablagerungen des Materials.
An abgenutzten und feuchten Stellen reflektiert der Boden das Licht stärker.
Die [Flammen](../art/flame.gdshader) flackern in zwei übereinander aufsteigenden
Schichten. Ein warmes Licht folgt dem Pilger. In diesem Licht werfen
nur die Figuren Schatten, damit Mauern neben dem Pilger ihn nicht
verdunkeln. Mit einem verdeckenden Aufbau
verschwindet dessen eigenes Licht. Jeder Raum hat ein gerichtetes Licht über der nächsten
Schwelle. Die Position folgt demselben Ziel wie das sichtbare Glockensignal.
Weiche Schatten direkt unter dem Pilger und bis zu zwei Gegnern ergänzen
den gerichteten Schattenwurf. Beutel und Laufziele lösen nur die Sichtfreigabe aus.

## Quellen und Prüfung

Der [Projektimport](../README.md) genügt zum Spielen und Testen.
Godot baut die [Rückwände](../art/architecture.gd), die [Gegenstände am Rand](../art/relics.gd)
und die übrigen Raumteile aus eigenen Skripten auf. Der Raum-Seed bestimmt
die Plattenfolge, die Ablagerungen und das Geröll.

Der [Materialatlas](../art/surfaces.png) entstand mit dem integrierten
Werkzeug OpenAI Imagegen für Mourntoll, ohne Bildvorlage. Die
[Grabfigur](../art/mourner.glb) wurde mit einem eigenen
[Blender-Skript](../tools/mourner.py) modelliert. Es erzeugt das Netz
und die Farbwerte der Oberflächen. Beide Dateien liegen mitsamt den
Godot-Importvorgaben im Repository. Das Spiel benötigt keine Verbindung
zu einem Bilderdienst. Zur erneuten Erzeugung der GLB-Datei im Projektordner
mit Blender 5.3.1 genügt folgender Aufruf.

```sh
blender -b --factory-startup --python-exit-code 1 --python tools/mourner.py
```

Danach den Godot-Import wiederholen. Der [Materialtest](../tests/test_materials.gd)
prüft die Kanten der Steine, die Schattenebenen und die Ausdehnung der
Grabfigur einschließlich ihrer Flügel.

Der [Geometrietest](../tests/test_crypt.gd) tastet die Steine an allen vier
Wänden ab und prüft freie Sicht, Stufen und Beutel beim Raumwechsel. Im
lokalen Grafiktest mit Godot 4.8 und Metal auf dem M2 Pro erreichte die
Figur in vier Raumvarianten zehn Türziele und beide Treppen. Die Wege
wurden im isolierten Aufbau mit 60 Simulationsschritten pro Sekunde
abgelaufen. Anhand der Bilder wurden die vordere Ecke geschlossen und
die Bögen neben den Durchgängen abgestützt. Der zweite Durchlauf zeigte
die Figur an allen vier Türseiten und auf beiden Treppen.

### Erster Vergleich der Architektur in #27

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
nicht zuordnen.

### Zweiter Vergleich mit neuen Modellen und Materialien

Der Vergleich mit `ad3dca9` nutzt dieselben Positionen, Seeds, Auflösungen
und Messintervalle. Im Gewölbe blickt die Kamera nun unter einem Winkel
von 30 Grad auf den Boden. Im Dorf bleibt der bisherige Winkel erhalten.
Für die sechs Bildpaare bei 1280 × 800 wurde auch der alte Stand in
einer separaten Kopie mit 30 Grad aufgenommen. Die Zeitmessungen nutzen
jeweils den regulären Kamerawinkel der beiden Versionen.

Die Tabelle zeigt das 95. Perzentil der Bildzeiten in Millisekunden
bei 1280 × 800 und den Anteil bis einschließlich 16,7 ms nach dem Umbau.

| Ebene | Seed | Vorher | Nachher | Im Zeitbudget |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 13 | 13,48 | 13,17 | 178/180 |
| Vorkrypta | 42 | 8,52 | 13,10 | 179/180 |
| Salzstollen | 13 | 13,59 | 10,71 | 178/180 |
| Salzstollen | 42 | 8,50 | 13,74 | 178/180 |
| Glutgießerei | 13 | 8,47 | 13,61 | 178/180 |
| Glutgießerei | 42 | 8,54 | 13,47 | 176/180 |

Alle sechs Stichproben auf dem M2 Pro erfüllen die Grenze von 95 %.
Bei 3456 × 2168 im Vollbild lagen alle 1080 Zeitabstände unter
16,7 ms, das 95. Perzentil je nach Szene zwischen 5,83 und 6,67 ms.
Bei einer zusätzlichen Sichtprobe blieben im Titelbild, im Dorf, beim
Angriff, im Inventar und im Pausenmenü alle sichtbaren Schaltflächen
innerhalb des Bildschirms.

Die neue Sichtprobe umfasst die sechs Räume in Graustufen ohne HUD.
Die Zuordnung aller sechs Bilder durch eine Testperson steht noch aus.

### Kampf mit Blender-Figuren

Die [neuen Figuren](gegner.md#herkunft-und-prüfung) wurden im gleichen
Aufbau mit `4cc5583` verglichen. Die Kamera, die Kampfregeln und die
Positionen blieben unverändert. Die Zeitwerte sind das 95. Perzentil in
Millisekunden bei 1280 × 800 auf dem M2 Pro.

| Ebene | Seed | Vorher | Nachher | Bis 16,7 ms nachher |
| --- | ---: | ---: | ---: | ---: |
| Vorkrypta | 13 | 12,78 | 12,90 | 178/180 |
| Vorkrypta | 42 | 13,54 | 13,27 | 179/180 |
| Salzstollen | 13 | 13,32 | 13,11 | 179/180 |
| Salzstollen | 42 | 13,64 | 11,01 | 178/180 |
| Glutgießerei | 13 | 13,37 | 11,15 | 178/180 |
| Glutgießerei | 42 | 13,39 | 13,96 | 176/180 |

Im Vollbild mit 3456 × 2168 lagen alle 1080 Zeitabstände unter 16,7 ms.
Das 95. Perzentil lag je nach Szene zwischen 5,87 und 6,76 ms.
Die Stichprobe misst Abstände zwischen gerenderten Bildern ohne VSync.
Sie sagt nichts über die Bildwiederholrate des Displays aus.

### Kampfbewegungen

Nach der Überarbeitung der [Angriffe](gegner.md#herkunft-und-prüfung)
erfüllten alle sechs Szenen mit denselben Seeds und Kameras auf dem
M2 Pro erneut die Vorgabe. Bei 1280 × 800 lagen je Szene mindestens
178 von 180 Bildabständen bei höchstens 16,7 ms. Das 95. Perzentil lag
zwischen 10,64 und 14,03 ms. Bei 3456 × 2168 im Vollbild blieben alle
1080 Bildabstände unter der Grenze, das 95. Perzentil lag je nach
Szene zwischen 5,87 und 6,77 ms.
