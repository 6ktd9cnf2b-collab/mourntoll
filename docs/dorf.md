# Dorfplatz, Mühlensteg und Totengarten

Eine Spur aus Bronzestaub führt vom Start über den gepflasterten Platz
zum aufgebrochenen Brunnen. Dort steigen goldene Partikel über den
freigelegten Stufen auf. Nach der Rückkehr steht die Figur näher an der
Treppe und kann direkt wieder absteigen.

Links arbeitet Raban mit Hammer und Amboss an der Esse. Rechts verkauft
Enna ihre Waren unter dem gestreiften Vordach. Odo mit der Laterne steht
am Zaun. Handel und Gespräch sind freiwillig.

Die beiden Wegweiser am Bildrand führen zum Mühlensteg im Westen und
zum Totengarten im Osten. Am Wasser dreht sich das Schaufelrad hinter
Jara. Auf der anderen Seite wartet Ivo an der Kapelle zwischen Gräbern
und Schlehdorn. Beide erzählen nach dem Ende der Hauptgeschichte mehr.
Ein Klick auf **Dorfplatz** führt von beiden Vierteln zurück. An den
beiden Kais legen die Fähren zu den [Nebenpfaden](ebenen.md#nebenpfade)
ab. Ein Klick auf **Erlenbruch** oder **Frostchor** führt automatisch
zum Boot und startet den Ausflug.

## Andenken aus der Vorkrypta

Nach einer gelösten [Aufgabe in der Grabkammer](ebenen.md#spuren-in-der-grabkammer)
und der Heimkehr steht bei Jara am Mühlensteg ein gefülltes Handbecken
oder bei Ivo im Totengarten ein Abdruck der Inschrift. Beide Andenken
bleiben bei weiteren Abstiegen und nach dem Laden erhalten. Pro Geschichte
gibt es genau ein Andenken. Ein Besuch durch das Tor bringt noch keines.

## Die Rückkehr der Hüter

Wenn du den Moorhirsch im Faulgrund befreit hast, findest du ihn nach
der Heimkehr am Waldrand neben der Mühle. Der Eisuhu aus dem Blauen Dom
lässt sich auf einem Grabstein im Totengarten nieder. Jara und Ivo
erzählen dir, was seitdem im Dorf geschehen ist. Beide Tiere bleiben
auch nach dem Laden. Auf weiteren Ausflügen kannst du ihre Schatten
erneut herausfordern. Die Hauptgeschichte bleibt unabhängig davon.

Mit dem Moorhirsch an der Mühle bietet dir Jara kostenlos das
[Lockgeläut](gegner.md#lockgeläut) an. Nach der Rettung des Eisuhus
unterrichtet dich Ivo im Totengarten kostenlos im Gebrauch des
[Reifankers](faehigkeiten.md#reifanker). Sprich nach der regulären Heimkehr
mit ihnen, solange kein Tor offen ist. Nach dem Unterricht öffnet sich die
Zauberleiste. Ist sie voll, kannst du einen Platz neu belegen oder mit
**Esc** alle vier Plätze behalten. Auch dann bleibt der Zauber gelernt.

Sobald der Moorhirsch zurück ist, kannst du bei Jara auch **Zum Schöpfwerk**
wählen. Der [Rundweg unter dem Mühlensteg](ebenen.md#das-schöpfwerk)
steht dir mit und ohne Lockgeläut offen. Während eines Torbesuchs wartet
Jara mit beiden Angeboten bis zur nächsten regulären Heimkehr.

Sind beide Hüter zurück, leuchtet der Wegweiser **Odo · Nachtwald**
am Dorfplatz golden. Wähle im Gespräch **Zum Nachtwald**. Mit **Zurück**
oder **Esc** kannst du wie bisher im Dorf bleiben. Besiegst du den
Nachtpfau in der Purpurkrone und kehrst heim, flattert er in der Nähe
von Odos Laterne. Odo bringt dich auf Wunsch erneut in den Wald.

Der [Szenentest](../tests/test_landscapes.gd) spielt beide Ausflüge
bis zur Heimkehr, lädt den Dorfstand und beginnt eine neue Reise.
Der [Speichertest der Nebenpfade](../tests/test_expeditions.gd)
prüft frühe Rückkehr, wiederholte Siege, das Laden eines Siegs aus
Version 6 und beschädigte Einträge.

## Aufbau und lokale Prüfung

Die [Dorfansicht](../art/village.gd) und ihre [Bauteile](../art/village_parts.gd)
sind eigene GDScript-Modelle. Holz und Pflaster nutzen denselben
[Materialatlas](raumteile.md#quellen-und-prüfung) wie das Gewölbe.
Die fünf [Dorfbewohner](../art/resident.gd) tragen Schürze, Schultertuch
oder Mantel. Jara hält eine Garbe in den Händen. Bei Ivo hängen drei
Schlüssel am Gürtel. Er stützt sich auf einen Spaten. Die Spielfigur
senkt die Klinge und hält lange Waffen aufrecht. Beim Abstieg wechselt
sie in Kampfhaltung. Eine Einheit entspricht einem Meter.

Im Gespräch und beim Handel zeigen die [Porträts](../art/portrait.gd)
dieselben Gesichter wie im Dorf. Jede Aufnahme entsteht beim ersten
Öffnen und bleibt dann verfügbar. Die [Haube mit Zöpfen und die
Filzkappe](../art/riverfolk.glb) gehören zu den [Gesichtern](../tools/faces.py)
von Jara und Ivo. Der [Bewohnertest](../tests/test_resident.gd) prüft
fünf verschiedene Modelle und die Wiederverwendung im Dialog.

Die [Wege](../game/village_paths.gd) verbinden fünf konvexe Flächen.
Ein Klick am anderen Ufer setzt automatisch die nötigen Zwischenziele
auf die Stege. Auch unterwegs lässt sich das Ziel ändern. Die Kamera
bleibt auf dem Dorfplatz ruhig und folgt der Figur über die Brücken.
Beim Abstieg verschwinden die Lichter des Dorfs. Die Bewegung von
Bronzestaub, Wasserrad und Gischt pausiert.

In der Kapelle bilden Bleiruten und farbige Scheiben eine
[Fensterrose und zwei Spitzbögen](../art/stained_glass.gd). Auf dem
[Wasser](../art/current.gdshader) spiegeln sich die Laternen am Kai und
am Boot. Während die Schaufeln ins Gerinne eintauchen, spritzt
[Gischt](../art/mill_spray.gdshader) in kurzen Bögen über den Schaum.

Das [Modell des Schlehdorns](../art/blackthorn.glb) entsteht aus einem
[eigenen Blender-Skript](../tools/blackthorn.py). Die Verzweigung folgt
dem Wuchs eines windschiefen Baums mit freigespülten Wurzeln, Flechten
und Baumpilzen. Um den Baum und die [beiden neuen Köpfe](../tools/riverfolk.py)
mit Blender 5.3.1 neu zu erzeugen, im Projektordner ausführen und
anschließend das Projekt in Godot importieren.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/blackthorn.py
blender --background --factory-startup --python-exit-code 1 --python tools/riverfolk.py
```

Der [Vierteltest](../tests/test_districts.gd) prüft 289 Wege zwischen
Zielen, Brücken und Ufern. Er prüft auch Kamerafahrt, Rückkehr, Wegweiser
sowie die Fenster, Spiegelungen und die Bewegung von Rad und Gischt.
Die beiden Ufer, die Übergänge und die Porträts wurden mit Godot 4.8
und Metal bei 1280 × 800 und 960 × 540 geprüft.

Der [Dorftest](../tests/test_village.gd) prüft die Wege zwischen den sechs
Haltepunkten, die Grenzen des Platzes und das Aus- und Einblenden der
Szene. Für die Grafikprüfung wurden die sechs Positionen in einer
isolierten Szene mit Godot 4.8 und Metal bei 1280 × 800 angesehen.
Dabei wurden störende Bäume an den Dächern versetzt und die Stufen
mit hellen Kanten vom Brunnenboden abgehoben.
