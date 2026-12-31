# Das Skelett der drei Wachen

Das [Grundmodell](../art/skeleton.glb) zeigt ein aufrecht stehendes erwachsenes
Skelett in seiner Ruhehaltung. Es enthält 206 benannte Netze in 15 Gelenkgruppen.
Jeder Knochen hat seinen Drehpunkt in der Mitte seiner eigenen Begrenzungsbox.
Die Seitenangaben `_L` und `_R` gelten aus Sicht des Skeletts.

## Anatomische Vorlage

Die Einteilung folgt der [Cleveland Clinic](https://my.clevelandclinic.org/health/body/22344-axial-skeleton)
und dem Anatomielehrbuch der Oregon State University zum
[Arm](https://open.oregonstate.education/anatomy/chapter/8-2-bones-of-the-upper-limb/)
und zum [Bein](https://open.oregonstate.education/anatomy/chapter/8-4-bones-of-the-lower-limb/).

| Bereich | Knochen | Aufteilung |
| --- | ---: | --- |
| Kopf und Zungenbein | 29 | 8 Hirnschädelknochen, 14 Gesichtsschädelknochen, 6 Gehörknöchelchen und das Zungenbein |
| Wirbelsäule | 26 | 7 Hals-, 12 Brust- und 5 Lendenwirbel, Kreuzbein und Steißbein |
| Brustkorb | 25 | 12 Rippenpaare und Brustbein |
| Schultergürtel, Arme und Hände | 64 | Je Seite Schlüsselbein, Schulterblatt, Oberarmknochen, Elle, Speiche und 27 Handknochen |
| Beckengürtel, Beine und Füße | 62 | Je Seite Hüftbein, Oberschenkelknochen, Kniescheibe, Schienbein, Wadenbein und 26 Fußknochen |

Die Geometrie ist für das Spiel vereinfacht. Zähne bleiben am jeweiligen
Kiefer, die vorderen Knorpel an den ersten sieben Rippenpaaren. Das Brustbein
fasst Griff, Körper und Schwertfortsatz zusammen. Das Steißbein ist an der
Einschnürung des gemeinsamen Netzes vom Kreuzbein getrennt. Hammer, Amboss
und Steigbügel sind beidseits nach der [Beschreibung des Mittelohrs](https://www.ncbi.nlm.nih.gov/books/NBK482338/)
vereinfacht ergänzt. Kleine isolierte Fragmente der ursprünglichen Segmentierung
entfallen. Das Modell dient der Darstellung im Spiel.

## Im Spiel

Die [Aufhängung](../art/anatomy.gd) ordnet die Gruppen vom Handgelenk zur
Schulter und vom Knöchel zur Hüfte an. Für die Spielkamera sind Oberkörper
und Kopf leicht vergrößert. Die internen Kennungen und die Reihenfolge
pro Seed bleiben erhalten. Helme, Augen, Waffen und Gelenke sind von den
Knochen getrennt.

Auf einer Skelettfigur lässt sich etwa `figure.anatomy.bones[&"Mandible"]`
einzeln bewegen. Der Aufruf `figure.anatomy.detach(parent)` hängt alle
Knochen unter einen separaten `Node3D` im Szenenbaum um und erhält ihre
Welttransformationen. Die ursprüngliche Figur kann danach entfernt werden.

Die [Modelltests](../tests/test_anatomy.gd) prüfen unter anderem Anzahl,
Drehpunkte, unabhängige Bewegung und die Pose beim Lösen. Die
[Figurentests](../tests/test_figure.gd) prüfen Waffenlängen, Handkontakt,
Reichweite und Pfeilflug. Der [Gangtest](../tests/test_gait.gd) misst den
Bodenkontakt an der Geometrie beider Füße.

## Zerfall beim letzten Treffer

Der [Modellimport](../tools/horde.gd) bereitet die Horde in Godot vor.
Auf einer Kopie legt er die [Finger um den Griff](../art/grip.gd) und fasst
die 206 Knochen zu 15 gemeinsam genutzten Gelenknetzen zusammen.
Der [Geometrietest](../tests/test_batches.gd) vergleicht Anzahl und
Ausdehnung der Eckpunkte mit der Einzelfigur. Beim Betreten der Vorkrypta
können die Wachen die vorbereiteten Netze direkt verwenden.
Die Gliedmaßen fallen dann als Gruppen. Bei einzelnen Wachen und Paaren
übernimmt die [Animation](../art/collapse.gd) alle 206 Knochen und die
Waffe in der letzten Kampfpose. Auch der Helm und ein sichtbarer Pfeil
fallen einzeln. Die Augen erlöschen und der Langbogen entspannt sich.
Ein Schwert trennt den Oberkörper ab, eine Axt schleudert die Knochen
in Schlagrichtung, ein Hammer sprengt sie auseinander. Stangenwaffen
stoßen die Wache zurück. Für andere Todesarten mischt am Eingang
der Vorkrypta ein eigener Zufallsgenerator die drei
Varianten für jeweils drei besiegte Skelette neu. Bei den späteren Wachen
bestimmt die Rolle der Wache den Eintrag. Bei gleichem Seed bleibt die
Reihenfolge auch nach dem Laden erhalten.

| Variante | Bewegung |
| --- | --- |
| Einknicken | Die Beine geben zuerst nach. Brustkorb und Schädel fallen auf einen engen Haufen. |
| Rückstoß | Der Oberkörper fliegt in Schlagrichtung weiter als die Beine. |
| Wirbel | Die Knochen steigen kurz auf und drehen sich in einem Bogen nach außen. |

Die Teile drehen sich um ihre jeweilige Mitte. Die Waffe federt beim
Aufprall schwächer zurück als die Knochen. Für die Landung berücksichtigt
die Animation Bodenhöhe, Stufen und den verfügbaren Platz im Raum.
Die einzelnen Teile kollidieren nicht miteinander und können sich überlagern.

Die [Kampfszene](../game/duel.gd) hält den Zerfall in der Spielpause an.
Knochen und Ausrüstung bleiben auch beim Wechsel der Gegnerwelle liegen.
Sie blockieren keine Wege und zählen nicht als Beute. Beim Verlassen des
Raums oder einem Neustart verschwinden sie. Die [Tests](../tests/test_collapse.gd)
decken jede Waffe mit allen drei Varianten ab.

## Waffen und Maßstab

Im Kampf steht das Skelett ohne Helm rund 1,78 m hoch. Die Längen
beziehen sich auf die komplette Waffe, beim Bogen in Ruhe auf den
Abstand der Spitzen. Die [Angriffsreichweite](../game/enemy.gd) gilt
ab der Position der Wache.

| Wache | Modell | Länge | Angriff |
| --- | --- | ---: | --- |
| Hornschütze | Langbogen mit separatem Pfeil | 1,72 m | Schuss bis 5,20 m |
| Speerwache | Flügelspeer mit breitem Blatt | 2,30 m | Stoß bis 2,06 m |
| Knochenwache | Zweihandschwert | 1,42 m | Hieb im Kreis mit 1,85 m Radius |

Die [Waffenführung](../art/skeleton_arms.gd) hält die Griffe beim
Schwert 14,5 cm und beim Speer 36 cm auseinander. Die Griffpunkte
bestimmen die Stellung der Handgelenke. Die Armlängen bestimmen die
Beugung der Ellenbogen. Der Formschlüssel `Draw` biegt die Wurfarme
und bewegt die Sehne. Beim Lösen folgt der Pfeil der Sehne, während
die Zughand an der Wange bleibt. Für den Treffer gilt die beim
Ausholen festgelegte Richtung.

Die vier Netze in [skeleton_weapons.glb](../art/skeleton_weapons.glb)
lassen sich unabhängig vom Körper mit dem [Waffenskript](../tools/skeleton_weapons.py)
in Blender 5.3.1 aus dem Projektordner neu erzeugen.

```sh
blender -b --factory-startup --python-exit-code 1 --python tools/skeleton_weapons.py
"$GODOT" --headless --path . --import
```

## Herkunft und erneuter Export

BodyParts3D, © The Database Center for Life Science licensed under CC Attribution 4.0 International

[Datensatz und Download](https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html) ·
[Nutzungshinweise](https://dbarchive.biosciencedbc.jp/en/bodyparts3d/lic.html) ·
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

Das [Blender-Skript](../tools/skeleton.py) verwendet die Elementnummern aus
[isa_element_parts.txt](https://dbarchive.biosciencedbc.jp/data/bodyparts3d/LATEST/isa_element_parts.txt).
Es vereinfacht die Oberflächen, gruppiert und trennt die oben beschriebenen
Teile, setzt Gelenke und Drehpunkte und ergänzt Farben und Materialwerte.
Die Quellenangabe steht auch in der GLB-Datei und im macOS-Export.

Für den normalen Spielstart reicht das mitgelieferte Modell. Nur zum
Neuerzeugen das [OBJ-Archiv für Version 4.0](https://dbarchive.biosciencedbc.jp/data/bodyparts3d/LATEST/isa_BP3D_4.0_obj_99.zip)
unverändert herunterladen. Das Skript prüft vor dem Lesen die SHA-256-Prüfsumme
und liest die benötigten Einträge direkt aus dem Archiv. Mit Blender 5.3.1 und
[Godot 4.8](../README.md) im Projektordner ausführen.

```sh
blender -b --factory-startup --python-exit-code 1 --python tools/skeleton.py -- "$HOME/Downloads/isa_BP3D_4.0_obj_99.zip"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script tests/run.gd
```
