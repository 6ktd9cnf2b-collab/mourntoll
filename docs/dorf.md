# Das Novemberdorf

Vom Start blickst du über die schlammige Weggabelung auf eine dachlose
Kirche. Durch beide Spitzbögen sieht man die kahlen Bäume. Vor der Ruine
führt die offene Treppe in die Krypta. Nach der Rückkehr stehst du näher
an der Treppe und kannst direkt wieder absteigen.

Klicke direkt auf die Person, die du ansprechen möchtest. Fährst du mit
der Maus über eine Person, erscheint ihr Name unten rechts. An der
Weggabelung wartet Odo. Links hinter der offenen Hütte steht Jara am
Mühlgraben. Rechts von der Kirche findest du Ivo bei den schiefen
Grabsteinen.

Die beiden Händler arbeiten an entgegengesetzten Enden des Dorfs.
Folge der Fahrspur vor den Hütten nach Westen, bis du die Glut der
Schmiede siehst. Raban steht rechts neben dem Amboss. Im Osten verkauft
Enna ihre Waren auf zwei Holztischen im Freien. Klicke unterwegs auf den
nächsten sichtbaren Wegabschnitt. Die Kamera folgt dir durch die Gassen.
Alle Wege liegen auf einer gemeinsamen Fläche und du kannst dein Ziel
jederzeit wechseln.

Zwei geschnitzte Tiere markieren die [Nebenpfade](ebenen.md#nebenpfade).
Wähle links den Hirsch für **Erlenbruch** oder rechts den Uhu für
**Frostchor**. Deine Figur läuft zum Zeichen und bricht von dort auf.

### Die versetzte Laterne

Odo bittet dich bei der ersten Begegnung, die Lichter zu zählen.
Frag ihn noch einmal und er erzählt dir von der Leiter.
Am Mühlweg hängt die Westlaterne neben dem alten Pfostenloch.
Im Wasser darunter bewegen sich [zwei Lichtspuren](../art/twin_lights.gdshader).
Klicke auf die Lampe oder drücke **L**. Im Gespräch mit Jara kannst du
nach den Füßen fragen, die unter der Bank ins Holz geschnitten sind.
Auch Ivos Muschel, Rabans Bronzevogel und Ennas Mantel haben eine
[eigene Geschichte](erzaehlspuren.md#was-die-kinder-im-dorf-zu-hören-kriegen).
Niemand verlangt dafür einen Fund.

Nach dem Sieg lehnt eine Leiter am Pfosten. Am Brunnen steht Wasser
über den untersten Stufen. Die Eimer hängen still. Klicke direkt auf
die vier Namen über der Treppe. Der Apfelzettel und beide Berichte
sind auch dann da, wenn du nie bei Jara warst. Erinnerungen von den
Steinplatten kommen beim Lesen hinzu, selbst nach dem ersten Sieg.

## Andenken aus der Vorkrypta

Nach einer gelösten [Aufgabe in der Grabkammer](ebenen.md#spuren-in-der-grabkammer)
und der Heimkehr steht bei Jara am Mühlweg ein gefülltes Handbecken
oder neben Ivo an den Gräbern ein Abdruck der Inschrift. Beide Andenken
bleiben bei weiteren Abstiegen und nach dem Laden erhalten. Pro Geschichte
gibt es genau ein Andenken. Ein Besuch durch das Tor bringt noch keines.
Wähle bei Jara oder Ivo **Erzählungen**. Am Handbecken erzählt Jara
vom Staub in Arnts Augen. Auf dem Abdruck erkennt Ivo die ersten
Versuche, eine Flamme in den Stein zu ritzen.

## Die Rückkehr der Hüter

Wenn du den Moorhirsch im Faulgrund befreit hast, findest du ihn nach
der Heimkehr zwischen Mühle und Kirche. Der Eisuhu aus dem Blauen Dom
lässt sich bei Ivo nieder. Jara und Ivo
erzählen dir, was seitdem im Dorf geschehen ist. Beide Tiere bleiben
auch nach dem Laden. Auf weiteren Ausflügen kannst du ihre Schatten
erneut herausfordern. Die Hauptgeschichte bleibt unabhängig davon.

Mit dem Moorhirsch an der Mühle bietet dir Jara kostenlos das
[Lockgeläut](gegner.md#lockgeläut) an. Nach der Rettung des Eisuhus
unterrichtet dich Ivo bei den Gräbern kostenlos im Gebrauch des
[Reifankers](faehigkeiten.md#reifanker). Sprich nach der regulären Heimkehr
mit ihnen, solange kein Tor offen ist. Nach dem Unterricht öffnet sich die
Zauberauswahl. Ist die Leiste voll, kannst du einen Platz neu belegen oder mit
**Esc** alle zehn Plätze behalten. Auch dann bleibt der Zauber gelernt.

Sobald der Moorhirsch zurück ist, kannst du bei Jara auch **Zum Schöpfwerk**
wählen. Der [Rundweg unter der Mühle](ebenen.md#das-schöpfwerk)
steht dir mit und ohne Lockgeläut offen. Während eines Torbesuchs wartet
Jara mit beiden Angeboten bis zur nächsten regulären Heimkehr.

Sind beide Hüter zurück, öffnet Odo den Weg in den Nachtwald.
Wähle im Gespräch **Zum Nachtwald**. Mit **Zurück**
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

Die [Dorfansicht](../art/village.gd) folgt dem Entwurf aus
[Issue #130](https://github.com/tokenanvil/mourntoll/issues/130).
Die [Gebäude](../art/ruins.gd) bestehen aus einzeln gesetzten Steinen,
Balken und Schieferplatten. Der Türsturz liegt 2,16 Meter über dem Boden,
die Traufe bei 2,68 Metern. Die perspektivische Kamera lässt beim Gehen
die nahen Mauern vor der weiter entfernten Kirche vorbeiziehen.

Das [Gelände](../art/november.gd) lässt eine Öffnung für die Kryptatreppe
frei. Boden und Spielfigur verwenden dasselbe Höhenprofil der Karrenspuren.
Die [Schrittanimation](../art/gait.gd) ermittelt die Höhe für jeden Fuß einzeln.
Der [Bodenshader](../art/november.gdshader) legt feuchte Ränder und
Pfützen in die Vertiefungen. Die [Nebelbänke](../art/november_mist.gd)
teilen sich ein MultiMesh. Im [Shader](../art/november_mist.gdshader)
ziehen die feinen Ausläufer schneller als der dichte Kern. In der Pause
und unter der Erde stehen die Schwaden still.

Am [Mühlrad](../art/district.gd) fällt das Wasser von rechts in den Graben
und fließt unter den Schaufeln bis zum gemauerten Ablauf. Die Drehung des
Rads und der Antrieb des Schöpfwerks folgen der [Strömung](../art/current.gdshader).
Fehlt der Zulauf oder der Graben, bleibt das Rad stehen.

Die fünf [Dorfbewohner](../art/resident.gd) tragen Schürze, Schultertuch
oder Mantel. Jara hält eine Garbe in den Händen. Bei Ivo hängen drei
Schlüssel am Gürtel. Er stützt sich auf einen Spaten. Die Spielfigur
senkt die Klinge und hält lange Waffen aufrecht. Beim Abstieg wechselt
sie in Kampfhaltung. Eine Einheit entspricht einem Meter.

Im Gespräch und beim Handel erscheinen [gemalte Porträts](../art/portrait.gd).
Die Fünf behalten ihre [3D-Modelle](../art/residents.glb) im Dorf. Die
[Haube mit Zöpfen und die Filzkappe](../art/riverfolk.glb) gehören zu den
[Gesichtern](../tools/faces.py) von Jara und Ivo. Der
[Bewohnertest](../tests/test_resident.gd) prüft die fünf Modelle, die Zuordnung
der Porträts und die Textbreiten. Die [Galerie](galerien/Nebelsilber/README.md)
zeigt alle fünf Gespräche und Handelsfenster.

Der [Ortsplan](../game/village_paths.gd) begrenzt die Laufwege mit einer
Außenkontur und spart einen Säulenrest und zwei eingestürzte Häuser aus.
Damit wächst die begehbare Fläche von 83,69 auf 585,80 Quadratmeter.
Die Kamera hält am Einstieg die Kirche im Blick und folgt der Figur auf
den äußeren Wegen bis in die Hinterhöfe.
Der [Wegetest](../tests/test_november.gd) prüft jedes Teilstück zwischen
allen Zielpaaren. Der [Szenentest](../tests/test_districts.gd) prüft die
Klickflächen vor und nach der Heimkehr. Der [Grafiktest](../tests/test_village_art.gd)
prüft Gelände, Gebäude, Größen und Bewegung. Die Sichtprüfung mit und ohne
Spielanzeige läuft unter Godot 4.8 mit Metal bei 1280 × 800, 1440 × 810
und 720 × 1080.

### Blender-Modelle des Dorfs

Der [Bausatz für den Dorfplatz](../tools/square.py) enthält das Kryptator,
die Verkaufstische und den [Galgen mit zwei verhüllten Figuren](../tools/gallows.py).
Die [Köpfe von Jara und Ivo](../tools/riverfolk.py), das [Mühlrad](../tools/mill.py),
die [geschnitzten Tiere](../tools/figureheads.py) und die [Gegenstände der
Erzählung](../tools/story_props.py) stammen aus den eigenen Blender-Quellen.
Die Galerien [Eisen und Gold](galerien/Eisen-und-Gold/Vergleich.html) und
[Dorflichter](galerien/Dorflichter/Vergleich.html) zeigen den früheren Platz.

Mit Blender 5.3.1 und Godot 4.8 im Projektordner ausführen, um die
ausgewählten Modelle neu zu erzeugen und das Spiel zu prüfen.

```sh
for kit in square waterfront mill riverfolk story_props; do
    blender --background --factory-startup --threads 5 --python-exit-code 1 \
        --python "tools/$kit.py" || exit 1
done
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script tests/run.gd
```
