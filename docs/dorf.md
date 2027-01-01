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

### Die versetzte Laterne

Odo bittet dich bei der ersten Begegnung, die Lichter zu zählen.
Frag ihn noch einmal und er erzählt dir von der Leiter.
Am Mühlensteg hängt die Westlaterne neben dem alten Pfostenloch.
Im Wasser darunter bewegen sich [zwei Lichtspuren](../art/twin_lights.gdshader).
Klicke auf die Lampe oder drücke **L**. Im Gespräch mit Jara kannst du
nach den Füßen fragen, die unter der Bank ins Holz geschnitten sind.
Auch Ivos Muschel, Rabans Bronzevogel und Ennas Mantel haben eine
[eigene Geschichte](erzaehlspuren.md#was-die-kinder-im-dorf-zu-hören-kriegen).
Niemand verlangt dafür einen Fund.

Nach dem Sieg lehnt eine Leiter am Geländer. Am Brunnen steht Wasser
über den untersten Stufen. Die Eimer hängen still. Klicke direkt auf
die vier Namen über der Treppe. Der Apfelzettel und beide Berichte
sind auch dann da, wenn du nie am Steg warst. Erinnerungen von den
Steinplatten kommen beim Lesen hinzu, selbst nach dem ersten Sieg.

## Andenken aus der Vorkrypta

Nach einer gelösten [Aufgabe in der Grabkammer](ebenen.md#spuren-in-der-grabkammer)
und der Heimkehr steht bei Jara am Mühlensteg ein gefülltes Handbecken
oder bei Ivo im Totengarten ein Abdruck der Inschrift. Beide Andenken
bleiben bei weiteren Abstiegen und nach dem Laden erhalten. Pro Geschichte
gibt es genau ein Andenken. Ein Besuch durch das Tor bringt noch keines.
Wähle bei Jara oder Ivo **Erzählungen**. Am Handbecken erzählt Jara
vom Staub in Arnts Augen. Auf dem Abdruck erkennt Ivo die ersten
Versuche, eine Flamme in den Stein zu ritzen.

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
Zauberauswahl. Ist die Leiste voll, kannst du einen Platz neu belegen oder mit
**Esc** alle zehn Plätze behalten. Auch dann bleibt der Zauber gelernt.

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

## Aufträge nach dem Sieg

Nach dem ersten Sieg bietet die Treppe zwei Aufträge und den freien Abstieg.
**Esc** bringt dich ohne Entscheidung zurück auf den Dorfplatz.
Raban will für den Antrieb die fehlenden Zähne nachgießen. Während
die Zimmerleute den zweiten Schacht ausbauen, brauchen sie am Tor Schutz.

| Wahl | Ziel | Chance bei erfolgreicher Heimkehr |
| --- | --- | --- |
| Form bergen | Finde die offene Gussform in der Grabkammer der Glutgießerei. | 35 % auf Blutguss |
| Tor halten | Halte den Engpass zwischen den Öfen gegen drei Gruppen. | 35 % auf Stollenecho |
| Tor halten mit Risiko | Zwischen den drei Wellen heilt nur die Hälfte des fehlenden Lebens, abgerundet. | 70 % auf Stollenecho |
| Frei absteigen | Erkunde das Gewölbe mit voller Erholung zwischen den Wellen. | Gewöhnliche Raumfunde |

Für die **Bergung** nimm in der dritten Ebene den Umweg. Die Gussform
steht neben dem Rüstungsfund. Klicke sie an oder drücke **E** und warte,
bis deine Figur sie erreicht. Sie braucht keinen Platz im Rucksack.
Das Licht weist zuerst zur Form und danach zurück zu den Treppen.
Du kannst so die Torwache umgehen.

Bei der **Verteidigung** folgt auf die erste Wache ein Angriff aus dem
Ofengang. Die dritte Gruppe rückt von der Gegenseite an. Suche früh
Deckung gegen den Schützen oder trenne den Hetzer von seiner Wache.
Die Erschwernis gilt nur für die zwei Pausen am Tor. Von 35 aus
erreichst du bei 100 maximalen Lebenspunkten mit Risiko 67 Leben,
ohne Risiko wieder 100. Die Kraft füllt sich wie gewohnt.

Ein erfolgreicher Auftrag bringt bei Heimkehr zusätzlich 24 Gold bis zur
Obergrenze und die angegebene Chance auf ein [Einzelstück](beute.md#waffen-mit-besonderer-wirkung).
Bei zu wenig Platz wartet es an der Treppe. Wähle **Fund abholen**, bevor
du den nächsten Auftrag annimmst. Freie Abstiege bleiben jederzeit möglich.
Das Tor ins Dorf unterbricht einen Auftrag. Wer vor Erreichen des Ziels
regulär heimkehrt, gibt ihn auf und behält die normalen Funde. **R** nach
einer Niederlage startet die Begegnung erneut mit der ersten Gruppe.
Der Erzgießer bleibt besiegt und die Glocke schweigt.

### Lokale Prüfung der Aufträge

Mit vier abgeschlossenen Profilen aus Version 15 lief der Testpilger
jeweils durch Bergung, normale Verteidigung, Verteidigung mit Risiko und
freien Abstieg. Die 16 Rückreisen brachten einschließlich der Raumprämien
jeweils 80, 96, 96 und 72 Gold. Zwischen den Abstiegen wurde neu geladen.

Bei 128 Seeds war die Form stets erreichbar. Jede der drei Klassen
gewann mit ihrer Startwaffe alle 128 Verteidigungen je Risikostufe
und Zugang. Auf dem direkten Weg griff der Testpilger die erste Wache
zuerst an. Über die Bogenhalle lud er den Stand am Tor und griff die
letzte Wache zuerst an. Die [Wellenprobe](../tests/test_waves.gd)
prüft auch die Erholung und den Neustart.

Im stummen Metal-Fenster ließen sich Treppe, Auftrag und Gussform bei
960 × 540, 720 × 1080 und 1280 × 800 per simuliertem Mausklick auswählen.
Bei der Verteidigung mit Risiko und Seed 14 stieg das Leben in den beiden
Pausen von 91 auf 95 und von 95 auf 97. Erst im Dorf gab es 24 Gold
und Stollenecho. Der folgende Vergleich mit Testpersonen steht noch aus.

### Vergleich mit der bisherigen Demo

Für den Spieltest dieselben Personen in beiden Fassungen beobachten.
Die Reihenfolge pro Person wechseln. Jeweils eine eigene Kopie desselben
abgeschlossenen Profils aus Version 15 verwenden. Nach der Heimkehr
fünf Minuten zur freien Verfügung lassen, ohne einen neuen Abstieg oder
die Aufträge vorzuschlagen.

Je Durchgang festhalten, ob die Person erneut hinabsteigt, welchen Weg
und welches Risiko sie wählt, ob sie ihre Fähigkeiten oder Ausrüstung
wechselt und wo sie Hilfe braucht. Auch ein Abbruch ist ein Ergebnis.
Erst danach nach den Gründen fragen. Für Kampfgefühl, Lesbarkeit,
Atmosphäre und Lust auf einen weiteren Abstieg jeweils die bevorzugte
Fassung oder Gleichstand sowie eine konkrete Spielsituation notieren.

## Aufbau und lokale Prüfung

Die [Dorfansicht](../art/village.gd) und ihre [Bauteile](../art/village_parts.gd)
setzen die eigenen Blender-Modelle in Godot zusammen. Das
[Pflaster](../art/paving.gdshader) nutzt denselben
[Materialatlas](raumteile.md#quellen-und-prüfung) wie das Gewölbe.
Die schmalen Adern wechseln von Stein zu Stein. Nasse Stellen setzen
sich über die Fugen hinweg fort und spiegeln das Laternenlicht.
Die [Schieferdächer und die Brunnenverzierung](../tools/square.py) bestehen
aus einzelnen Schindeln und Metallprofilen. Der [Shader für Holz und
Schiefer](../art/joinery.gdshader) legt die Maserung entlang der Balken.
Die [Galerie Eisen und Gold](galerien/Eisen-und-Gold/Vergleich.html)
zeigt den Platz auch mit Spielanzeige.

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

### Blender-Modelle des Dorfs

| Ort | Was sich im Spiel erkennen lässt | Quelle |
| --- | --- | --- |
| Brunnen | Über dem leeren Joch hängen zwei Laternen unter einem Kupferdach. Die Namenstafel passt unter den Giebel. | [Dorfplatz](../tools/square.py) |
| Drei Plätze | Eine gesprungene Glocke, ein Schaufelrad und eine Fensterrose kennzeichnen die Orte im Pflaster. | [Intarsien](../tools/inlays.py) |
| Fachwerkhäuser | Auf den Stegen kommen die Seitenfenster, Läden und Blumenkästen unter den Schieferdächern in Sicht. | [Häuser](../tools/square.py) |
| Schmiede | Amboss im Zunftschild, Klingenständer, glühender Rohling und Flammen über der Esse zeigen Rabans Handwerk. | [Schmiede](../tools/guilds.py) |
| Markt | Die Flasche im Schild weist zu Enna. An der gestreiften Markise trocknen Kräuter über geflochtenen Obstkörben. | [Markt](../tools/guilds.py) |
| Stege | Die Bohlen haben abgenutzte Kanten. Taue und verzierte Metallbögen verbinden die Pfosten. | [Brücken](../tools/waterfront.py) |
| Ufer | Am Mühlensteg steht eine herbstliche Eberesche. Farne, Blüten und Dornsträucher wachsen zwischen den Steinen. | [Pflanzen](../tools/greenery.py) |
| Mühle | Bei Jara stehen ein beladener Kornwagen und ein gerillter Mühlstein. Das neu beschlagene Rad dreht sich auch im Schöpfwerk, sobald die Sperre gelöst ist. | [Mühle](../tools/mill.py) |
| Kapelle | Kerzen flankieren das Spitzbogenportal. In der Fensterrose und den seitlichen Scheiben bricht sich das Licht unterschiedlich. | [Kapelle](../tools/chapel.py) |
| Fähren | Am Westkai trägt das Boot einen Hirsch, am Ostkai einen Uhu. Riemen und Tau liegen über dem geschlossenen Innenboden. | [Galionsfiguren](../tools/figureheads.py) |
| Dorf und Schöpfwerk | Pfosten, Leiter, Eimer, Halme, Türbeschlag, Bank, Muschel, Waage mit Vogel und Mantel | [Neun Modelle der Erzählung](../tools/story_props.py) |

Die [Werkstatt](../tools/workshop.py) verdunkelt enge Fugen ausgewählter
Bauteile bereits in Blender mit kurzen Sichtstrahlen. Dieser Schattenanteil
steckt in den Scheitelpunktfarben. In Godot teilen sich die Lichtkränze und
die Kontaktschatten jeweils ein MultiMesh pro Baugruppe.

Im Projektordner mit Blender 5.3.1 und Godot 4.8 ausführen. Die sechs
Skripte schreiben die gleichnamigen GLB-Dateien unter `art/` neu.

```sh
for kit in square flora waterfront mill chapel story_props; do
    blender --background --factory-startup --threads 5 --python-exit-code 1 \
        --python "tools/$kit.py" || exit 1
done
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script tests/run.gd
```

Der [Grafiktest](../tests/test_village_art.gd) prüft unter anderem die freien
Wege vor den Läden, den Abstand der Intarsien zum Fußring und die Wasserlinie
in vier offenen Fächern beider Fähren während einer Schaukelbewegung.
Bei der Sichtprüfung mit Metal in 960 × 540 und 1280 × 800 blieben die Ziele
erkennbar. Für die freigespielten Zustände wurden auch die Namenstafel und
die Standorte von Hirsch und Uhu geprüft.
