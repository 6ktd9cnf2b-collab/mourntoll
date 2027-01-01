# Bestiarium · Die Namen im Erz

[Auswahltafel öffnen](Auswahl.jpg) · [Blender-Datei öffnen](Bestiarium.blend)

Diese 20 Gegner kämpfen in Mourntoll. **Alle erscheinen unvermittelt.**
Kein Ton, kein Licht und keine Markierung am Boden oder auf dem
Bildschirm kündigen sie an.
Die Nummern gehören nur zur Galerie.

Die [Spielprofile und Konter](../../gegner.md#das-bestiarium) beschreiben
die umgesetzten Angriffe. Die folgenden Entwürfe und die Texte in Blender
zeigen die ursprünglichen Ideen, einschließlich zusätzlicher Geländeeffekte.
Die Felsplatten dienen nur dem Vergleich.

[![Die 20 Gegner in vier Reihen, von links oben nach rechts unten nummeriert](Auswahl.jpg)](Auswahl.jpg)

## Im Gewölbe

[![24 Gegner in der Vorkrypta bei Seed 1873](Vorkrypta.png)](Vorkrypta.png)

Die Spielaufnahme zeigt die erste Horde 2,1 Sekunden nach Kampfbeginn.
Ein gemeinsames Netz pro Art enthält Farben, Materialwerte und die
beweglichen Teile. Die Galerie oben zeigt die hochauflösenden Vorlagen.

## In Blender auswählen

- **Vergleichen.** Szene 00 zeigt alle Figuren. Öffne oben rechts die
  Szenenauswahl und wähle eine Nummer von 01 bis 20 für das einzelne Modell.
- **Bearbeiten.** In der nummerierten Sammlung im Outliner liegen Figur und
  Sockel getrennt. Wähle das übergeordnete Objekt mit dem Gegnernamen.
  Unter Objekteigenschaften findest du die benutzerdefinierten Eigenschaften
  mit dem Kampfprofil. Änderungen am Modell erscheinen auch in Szene 00.
- **Ansehen.** Im Arbeitsbereich „Bilder“ findest du die fertigen Aufnahmen
  im Bildeditor. Wähle das Motiv in der Bilderliste. F12 rendert
  die aktive Szene mit Cycles neu. Die Tafel misst 5120 × 4096 Pixel, jedes
  Einzelbild 2048 × 2048 Pixel.

## Spuren der Jahrhunderte

Am [Pestvogt](13.jpg) lassen sich die Rundungen gut prüfen. Hutkrone,
Krempe, Nähte und Schließe sind im Outliner getrennt vom Kopf auswählbar.
Die Krempe hat 192 Segmente pro Umlauf. Viele weitere Rundungen lassen
sich über den Modifikator „Rundungen · Catmull-Clark“ bearbeiten.

Für die Patina öffne die gerenderte Ansicht oder den Arbeitsbereich
„Bilder“. Auf dem [Ritter](01.jpg) rostet das Eisen, auf der Bronze
des [Golems](02.jpg) wächst Grünspan. Die Materialien steuern Farbe,
Rauheit und Relief. Gespinste der [Dornwitwe](06.jpg), Baumpilze am
[Wurzelgreis](16.jpg) und Seepocken der [Tiefenkrake](19.jpg) haben
eigene Geometrie.

## Kampfprofile

Die Blender-Modelle sind statische Vorlagen. Der [Export](../../../tools/menagerie.py)
erstellt daraus das gemeinsame Spielarchiv. Dazu im Projektstamm
`blender -b --factory-startup --python-exit-code 1 -P tools/menagerie.py`
mit Blender 5.3.1 ausführen. Godot animiert die Figuren im Spiel.
Der Arbeitsbereich „Kampfprofile“ enthält diesen Katalog als Text.
Zur Auswahl genügt die zweistellige Nummer. Die Namen unten öffnen die
Einzelbilder.

## Ritter, Riesen und Rudel

### [01 · Schwarzer Ritter](01.jpg)

*Glockentor · Schildwache*

- **Stärke** — Der Schild fängt Frontalangriffe ab. Ein Treffer darauf löst einen kurzen Gegenstoß aus.
- **Schwäche** — Beim Stoß dreht er sich nicht mehr. Weiche zur Schwertseite aus und triff ihn von hinten.

### [02 · Glockengolem](02.jpg)

*Glutgießerei · Brecher*

- **Stärke** — Sein Schlag schickt zwei Druckwellen über den Boden und lässt sich nicht durch Rückstoß stoppen.
- **Schwäche** — Zwischen seinen Fäusten liegt das Loch in der Glocke. Ein Treffer dort richtet doppelten Schaden an, solange der Golem die Arme hebt.

### [03 · Brückentroll](03.jpg)

*Mühlgraben · Wegsperre*

- **Stärke** — Mit einem breiten Schub drängt er dich zurück. Solange er den Übergang hält, erholt er sich.
- **Schwäche** — Locke ihn auf das Steinpflaster am Brückenkopf. Dort rutscht der Pfahl ab und die Heilung setzt aus.

### [04 · Dunkelwolf](04.jpg)

*Nachtwald · Rudeljäger*

- **Stärke** — Ein Wolf bindet dich von vorn, während ein zweiter von der Seite zubeißt und dich zu Boden reißt.
- **Schwäche** — Zieh dich in einen schmalen Durchgang zurück. Ohne freien Seitenweg bleibt ihm nur ein einzelner Biss.

### [05 · Riesenratte](05.jpg)

*Schöpfwerk · Schwarm*

- **Stärke** — Der Biss hinterlässt eine Witterung. Andere Ratten nehmen die Spur auch hinter Mauern auf.
- **Schwäche** — Lauf durch das seichte Wasser, um die Spur zu verlieren. Die erste Ratte ist dann kurz allein.

## Unter der Erde und im Moor

### [06 · Dornwitwe](06.jpg)

*Vorkrypta · Fallenstellerin*

- **Stärke** — Ein gespannter Faden hält dich beim Überqueren fest und löst den Sprung der Spinne aus.
- **Schwäche** — Zerschlage einen der beiden Anker. Der Faden schnellt zurück und wickelt sich um ihre Vorderbeine.

### [07 · Salzskorpion](07.jpg)

*Salzstollen · Giftjäger*

- **Stärke** — Die Scheren halten dich vor dem Giftstich fest. Der Stachel reicht über die Scheren hinaus.
- **Schwäche** — Locke den Stich auf eine Salzplatte und tritt seitlich weg. Der Stachel bleibt darin stecken.

### [08 · Erzschröter](08.jpg)

*Salzstollen · Panzerknacker*

- **Stärke** — Seine Zangen verkeilen sich im Schild und verhindern eine zweite Parade.
- **Schwäche** — Die Naht zwischen den Flügeldecken ist ungeschützt. Ein Treffer dort löst beide Zangen.

### [09 · Schachtfledermaus](09.jpg)

*Glockenschacht · Sturzflug*

- **Stärke** — Sie ortet dich auch im Dunkeln und stößt aus dem Schacht steil auf dich herab.
- **Schwäche** — Ein Pfeiler wirft ihr Echo zurück. Such dahinter Deckung, bis sie sich auf den Stein stürzt.

### [10 · Moorunke](10.jpg)

*Erlenfurt · Zungenfang*

- **Stärke** — Die Zunge zieht dich aus sicherer Entfernung direkt zwischen die Zahnreihen.
- **Schwäche** — Tritt aus der schmalen Zungenbahn und schlage auf die ausgestreckte Zunge. Der Treffer hindert sie am Absprung.

## Verfluchte und Fallen

### [11 · Scherbenhexe](11.jpg)

*Frostchor · Spiegelzauber*

- **Stärke** — Der geschlossene Scherbenkranz wirft Geschosse auf ihren Absender zurück.
- **Schwäche** — Nähere dich für einen Hieb auf die Maske. Der Kranz zerfällt und Geschosse kommen wieder durch.

### [12 · Kettenbüßer](12.jpg)

*Grabkammer · Kettensog*

- **Stärke** — Beim Einholen der Kette zieht er alle Getroffenen in den Schwung des Morgensterns.
- **Schwäche** — Bleib dicht an der Hand mit der losen Kette. Dort unterläufst du die Kugel und kannst während der Drehung zuschlagen.

### [13 · Pestvogt](13.jpg)

*Nebenpfade · Seuchenträger*

- **Stärke** — Aus der Laterne zieht eine Giftfahne langsam über den Rückweg.
- **Schwäche** — Nähere dich gegen den Wind, damit dir das Gift fernbleibt. Ein Treffer auf die Laterne stoppt den Ausstoß.

### [14 · Dochtmutter](14.jpg)

*Kapellenruine · Totenruferin*

- **Stärke** — Für jede brennende Grabkerze kann sie einmal eine gefallene Wache zurückholen.
- **Schwäche** — Zertritt die Kerzen auf den Gräbern. Jede erloschene Flamme nimmt ihr eine Wiederbelebung.

### [15 · Münzfresser](15.jpg)

*Schatzkammer · Hinterhalt*

- **Stärke** — Mitten zwischen den Münzen klafft unvermittelt ein Maul auf. Sein Deckel schnappt nach allem vor dem Schloss.
- **Schwäche** — Greif von der Scharnierseite an. Dort erreicht dich der Deckel nicht. Ein Schlag aufs Scharnier klemmt ihn in offener Stellung fest.

## Wächter der Tiefe

### [16 · Wurzelgreis](16.jpg)

*Nachtwald · Gebietskontrolle*

- **Stärke** — Wurzeln wachsen quer zu deinem Laufweg und teilen den Raum in schmale Streifen.
- **Schwäche** — Jede Wurzel wächst nur in Erde. Wechsle auf eine Steinplatte und triff die eingegrabenen Finger.

### [17 · Frostnatter](17.jpg)

*Frostchor · Kältestoß*

- **Stärke** — Jeder Biss verlangsamt dich. Ein zweiter Biss vor dem Auftauen friert dich fest.
- **Schwäche** — Locke die Natter zum Biss in die Flammenwand. Der Eiskamm taut ab und die nächste Attacke verliert ihre Frostwirkung.

### [18 · Schlackeneber](18.jpg)

*Gussrinne · Rammbock*

- **Stärke** — Beim Ansturm bricht er durch Holzdeckungen. Heiße Schlacke versperrt die Spur hinter ihm.
- **Schwäche** — Lenke ihn gegen einen steinernen Pfeiler. Der Aufprall sprengt die Rückenplatten ab und legt die Flanken frei.

### [19 · Tiefenkrake](19.jpg)

*Schöpfwerk · Greifer*

- **Stärke** — Ein Arm umschlingt dich, während der andere deinen Fluchtweg abschneidet.
- **Schwäche** — Schlage auf die freiliegenden Saugnäpfe des haltenden Arms. Der Krake zieht beide Arme zugleich ein.

### [20 · Aschedrache](20.jpg)

*Glutgießerei · Hüter*

- **Stärke** — Der Feueratem streicht im Halbkreis durch die Halle. Direkt hinter ihm schlägt der Schwanz zu.
- **Schwäche** — Unter dem Flügelgelenk liegt ein schmaler Bereich außerhalb von Feuer und Schwanzschlag. Von dort erreichst du die dünnen Halsplatten.

## Herkunft

Die Modelle, prozeduralen Materialien und Aufnahmen entstanden für diese
Galerie in Blender 5.3.1. Die folgenden Fotos dienten der Formstudie.
Die Datei enthält keine übernommenen Fotos oder fremden 3D-Modelle.

- Der [Schaller mit Visier](https://www.metmuseum.org/art/collection/search/34275)
  im Metropolitan Museum of Art war Vorbild für den engen Sehschlitz.
- [Grauwolf mit geöffnetem Fang](https://commons.wikimedia.org/wiki/File:Jaws_of_gray_wolf.jpg)
  von Æ Thomson diente als Referenz für Kiefer und Fangzähne.
- Bei der [Wanderratte](https://animaldiversity.org/collections/contributors/cal_photos/00952/)
  aus CalPhotos im Animal Diversity Web ging es um Rückenlinie und Schnauze.
- Die [Große Hufeisennase](https://commons.wikimedia.org/wiki/File:Greater_horseshoe_bat_%28Rhinolophus_ferrumequinum%29_Hrdovicka.jpg)
  von Charles J. Sharp lieferte die Vorlage für Ohrmuscheln und Nasenblatt.

Für die Beschriftung der Galerie ist Grenze Gotisch von Omnibus-Type
eingebettet. Copyright 2020 The Grenze Gotisch Project Authors.
Die SIL Open Font License 1.1 liegt als Text in der Blender-Datei.
