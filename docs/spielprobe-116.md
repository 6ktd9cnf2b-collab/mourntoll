# Spielprobe zu „Die Namen im Erz“

**Enthält die Auflösung.** Am 1. Januar 2027 erreichten alle zwölf
Kombinationen aus Seed und Fenstergröße den Brunnen. In allen zwölf
Fällen stellte **Fortsetzen** den gespeicherten Stand wieder her.
Die persönliche Befragung zweier unvorbereiteter Menschen aus
[#116](https://github.com/tokenanvil/mourntoll/issues/116) steht noch aus.

## Zwei Wege bis zum Brunnen

Zwei voneinander unabhängige Sprachmodelle sahen die Geschichte vorab
nicht. Jedes wählte anhand der laufenden Spielansicht seine eigenen
Wege, Gespräche, Funde und Eingaben. Die Szene wartete zwischen den
Eingaben. Ein Testskript übernahm die Kämpfe. Beide spielten stumm bei
1280 × 800 und hielten bei der ersten Rückkehr am Brunnen an.
Die folgenden Beobachtungen betreffen eine Zwischenfassung von #116.

**Direkter Weg, 1873.** Der Pilger folgte dem Glockenschacht, nahm
Zweihänder und Brustpanzer mit und las keine der vier Platten. Trotz
der Lichtspur zur Grabkammer war der weitere Weg klar. Am Brunnen
konnte das Modell Ketil als letzten Glöckner benennen und die vier
Zeichen den Namen zuordnen. Es erkannte, warum die Äcker volllaufen
und wer jetzt schöpfen muss. Unklar blieben der Schlag am Kai und
die Rolle der eigenen Figur. Die Heimkehr nennt inzwischen Odos
Hammer. Die erste Seite der Tafel sagt, wer sie heraufgebracht hat.

**Mit Umwegen, 1874.** Das zweite Modell kehrte von den beiden
Spiegelungen sofort zu Odo zurück. Ivos Geschichte vom Messer in der
Fischhütte ließ es vermuten, dass jemand die Arbeit der Toten übernehmen
muss. Es las alle vier Inschriften. Beim Anblick des überlaufenden
Brunnens erklärte es die Ablösung und den Verlust der trockenen Äcker.
Auf die Frage nach einem Fund vermutete es, die **Eisenpike** gehöre zu
einer Truppe aus dem Krieg am Wasser. Den Ausschlag gaben die zweite
Reihe bei Ebbe und der lange Spieß auf dem Knochenkarren am Glockentor.

Drei Stellen führten zu unnötigen Umwegen oder offenen Fragen.

| Beobachtung | Änderung im Spiel |
| --- | --- |
| Odo bat auch im zweiten Gespräch darum, die Lichter zu zählen. | Beim zweiten Gespräch spricht er von der Leiter. Die Brücke bleibt freiwillig. |
| Nach dem Lösen des Keils versuchte das Modell mehrfach, die Schale zu bedienen, und kehrte später dorthin zurück. | „Rinne gelöst“ und „Nische gelöst“ bleiben sichtbar. **L** erklärt, wer bei der Heimkehr mehr weiß. |
| Der Splitter, Jons Schuh und der Zeitpunkt von Odos Antwort blieben unklar. | Arnt erzählt vom Pfeifen vor dem Einbruch und von den Bohlen, die seinen Fuß einklemmen. Unter **Der erste Schlag** erzählt Odo vom abgelaufenen Kaufbrief. |

## So lässt sich die Probe mit Personen wiederholen

Zwei getrennte, leere Testprofile verwenden. Die Spielenden vorher
weder diesen Bericht noch die Erzählung lesen lassen. Einer Person
den direkten Weg als Ziel geben, die andere selbst entscheiden lassen,
was sie unterwegs untersuchen möchte. Keine Lösung vorsagen.
Am Brunnen vor dem Nachlesen fragen.

1. Wer hat geläutet?
2. Was gewinnt das Dorf, was verliert es?
3. Beim zweiten Durchlauf zusätzlich einen Fund nennen lassen. Wo könnte er
   herkommen? Woran war das zu erkennen?

Die erste freie Antwort, übersehene Hinweise, Fehlklicks und nötige
Hilfen mit Seed und Stand in #116 festhalten. Für den weitergehenden
Vergleich aus [#68](https://github.com/tokenanvil/mourntoll/issues/68)
die Reihenfolge der Fassungen zwischen den Personen tauschen und
fragen, welche sie wieder spielen würden und warum.

## Technischer Vergleich

Godot `4.8.stable.official.6b1d9928d`, ohne Ton, eigenes Profil je Lauf.
Die Fassung von #116 baut auf
[`52e7469`](https://github.com/tokenanvil/mourntoll/tree/52e746937c81b95bc45cb733caf5e1c472c674bf)
auf. Den älteren Vergleichsstand
[`acc5d7b`](https://github.com/tokenanvil/mourntoll/tree/acc5d7b33c8a86c931a3ff0b5ce2daaa8b7fe880)
nennt #68. Dort stammen die Räume noch aus Generator 5 und der
Doppelschlag fehlt. Die Unterschiede zu diesem Stand umfassen auch
die seitdem geänderten Räume, Gegner und Beutetabellen.

Ein temporäres Skript schickte simulierte Maus- und Tastatureingaben
an die Spielszene. Es verwendete die Positionen von Schaltflächen,
Gegnern und Gefahren. Jeder Tabellenwert nennt die **Kampfzeit in
Sekunden und die Treffer**. Gemessen wurden 60 Physikschritte pro
Sekunde. Gleichzeitige Lebensverluste zählen als ein Treffer. Die
Kamera und damit die verfügbaren Klickziele ändern sich mit dem Fenster.

| Seed, Klasse und Weg | 960 × 540 | 1280 × 800 | 720 × 1080 | Gold |
| --- | ---: | ---: | ---: | ---: |
| 13 · Eisenwacht, direkt | 219,11 / 3 | 216,65 / 3 | 216,65 / 3 | 158 |
| 1873 · Pilger, direkt | 234,18 / 0 | 236,00 / 0 | 236,00 / 0 | 142 |
| 1874 · Pilger, Eisenpike und Rinne | 184,65 / 4 | 189,33 / 4 | 189,90 / 4 | 136 |
| 2828 · Dornläufer, Ersatzplan | 245,09 / 3 | 253,13 / 2 | 253,75 / 2 | 150 |

Alle zwölf Läufe endeten mit 500 EP ohne Neustart. Das Spiel wies
keinen der Kampf- und Bewegungsklicks ab. Absichten hinter Fehlklicks
oder die Verständlichkeit der Treffer lassen sich daraus nicht ablesen.
Auf dem direkten Weg genügten Grundwaffe, Angriff und Ausweichen.
Bei 1874 las der Pilger die Herkunft der Eisenpike, alle vier Platten
und sechs Raumspuren. Er lernte vier Bücher. Fünf Feuerbälle kosteten
60 Mana, das Tor weitere 15.

### Vergleich je Kampf

Für **sechs Wege** ergaben sich mit #116 und `52e7469` dieselben
Raumzeiten, Kampfeingaben, Treffer, Neustarts, Gold, EP, Waffen,
Spuren, Andenken und Zauber. Es folgen die gemeinsamen Werte beider
Fassungen in Sekunden. Ein Stern bezeichnet einen absichtlichen
Neustart mit **R** im ersten Raum. Er zählt separat. Alle weiteren
Räume gelangen beim ersten Versuch.

| Weg | Eingang 1 | Schacht 1 | Eingang 2 | Schacht 2 | Eingang 3 | Tor | Ketil | Treffer nach Ort |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 1873 direkt, 1280 × 800 | 20,48 | 17,75 | 55,10 | 39,92 | 48,98 | 31,72 | 22,05 | keine |
| 13 direkt, 960 × 540 | 20,65 | 18,47 | 53,23 | 34,95 | 39,75 | 30,13 | 21,93 | Schacht 2 zweimal, Tor einmal |
| 2828 direkt, 720 × 1080 | 20,35 | 13,00 | 64,07 | 42,93 | 47,15 | 43,68 | 22,57 | Eingang 3 zweimal |
| 1874 Rinne, 960 × 540 | 17,65 | 11,25 | 43,25 | 34,05 | 39,65 | 26,50 | 12,30 | Eingang 2 einmal, Eingang 3 dreimal |
| 1873 Nische, 1280 × 800 | 20,48* | 13,10 | 29,83 | 29,38 | 22,25 | 20,33 | 12,22 | keine |
| 13 Generator 9, 960 × 540 | 20,48* | 17,30 | 48,85 | 34,45 | 50,60 | 24,02 | 18,68 | Eingang 2 zweimal |

Auf `acc5d7b` brauchte der direkte Pilger 257,90 s und der Dornläufer
286,67 s. Beide mussten am Eingang der dritten Ebene erneut beginnen.
Die Eisenwacht kam mit 208,26 s ohne Neustart durch. Mit Ausrüstung
und Zaubern waren es 207,39 s bei 1874 und 181,11 s bei 1873. Bei
1873 kam zum absichtlichen Neustart eine Niederlage am zweiten Schacht
hinzu. Die alte Fassung hat keine Nische und keine Rinne.

### Speichern und Heimkehren

| Fall | Ergebnis |
| --- | --- |
| 1873, beide Spiegel, Zweihänder | Die Lösung überstand **P** und Laden. Erst die reguläre Heimkehr brachte Ivos Abdruck. Mit Feuerball und Tor waren 75 Mana verbraucht, 141 Gold blieben. |
| 1873, Niederlage in der Kammer | **Fortsetzen** vor und nach dem Sieg lud den gespeicherten Zustand. **R** erneuerte den Kampf, alle vier Inschriften blieben erhalten. |
| 1873, erst ohne Platten, dann nur die Kelle | Vier Namen, Apfelzettel, Westbrücke und erster Schlag waren sofort da. Beim freien Abstieg blieb die Kammer leer. Nur die sechs Raumprämien kamen hinzu, von 142 auf 214 Gold. Veits Erinnerung wurde zur fünften Seite. |
| 13, Format 18, Generator 9 | Ein erzeugter alter Spielstand ohne Inschriftenliste ließ sich laden und nach Niederlage mit **R** fortsetzen. Alte Räume bis zur Heimkehr, keine Rille oder zweite Schlagphase, 156 Gold. |
| 2828, Ersatzplan | Die erwartete Warnung erschien bei Erzeugung und Prüfung des Plans. Der Weg zum Brunnen blieb frei. |

### Weitere Wege

Eine zweite Szenenprobe prüfte 22 Fälle je Fenstergröße. Sie startete
mit gesetztem Fortschritt vor oder nach dem Hauptsieg. Simulierte
Maus- und Tastatureingaben steuerten die Figur, der Pilgrim-Helfer
übernahm die Gruppenkämpfe. In 66 Abläufen bestanden 6.027 Prüfungen.

- Alle drei Hüter ließen sich befreien. Die Herkunft der drei Wegfunde
  war lesbar. Beide Lehrenden und beide Ufer blieben zugänglich.
- Der Ansturm führte bis zur fünften Welle. Der Gießerschatten
  änderte den Stand der Hauptgeschichte in keinem der beiden Profile.
- Nach dem Sieg waren beide Varianten von **Tor halten** spielbar.
  Bei **Form bergen** wartete die Belohnung auch mit vollem Rucksack
  an der Treppe und ließ sich nachträglich abholen.

## Dauerhafte Prüfungen

Im [lokalen Testlauf](../README.md#lokal-starten-und-testen) bestanden
21.323 Prüfungen in 76 Testsuiten. Die vier Warnungen betrafen den
erwarteten Ersatzplan bei Seed 2828. Für Eingabe, Layout und Lesen
bestanden zusätzlich je 2.225 Prüfungen in den drei genannten
Fenstergrößen und bei 1728 × 800.

Bei den ersten Versuchen fehlten die
Unterscheidung zwischen Einzelstück und gewöhnlicher Vorlage, der
Hinweis nach Befreiung eines Hüters und die Lesemöglichkeit am Brunnen.

- [Auswahl der Texte](../tests/test_lore.gd) und [Weg zur Glocke](../tests/test_boss.gd)
  prüfen die Heimkehr mit null und vier Platten, spätes Lesen, alte
  Kammern sowie die Wege mit [Pilgrim](../tests/pilgrim.gd).
- [Funde und Zauber](../tests/test_item_lore.gd) vergleichen dieselbe
  Vorlage mit und ohne Einzelstück, auch beim Verkauf, nach dem
  Anlegen, mit vollem Rucksack und nach einem Klassenwechsel. Die
  vier Bücher zeigen am Fundort dieselben Notizen wie beim Zauber.
- [Leseansicht](../tests/test_reading.gd) und [Dorf](../tests/test_village.gd)
  prüfen Vorlesetext, Seitenränder, Rückgabe des Fokus, Klickziele,
  **E**, **L**, **Esc** und die Rückmeldung beider Rätsel.
- [Kulissen](../tests/test_story_scenery.gd) prüfen die einzelne Lampe,
  die zwei Spiegelungen, beide Ufer, die Bodenrille und die Änderungen
  am Brunnen. Die [eigenen Modelle](../tools/story_props.py) lassen
  sich mit Blender neu erzeugen.

Die Bildkontrolle unter Metal zeigte zu wenig Rand an mehrzeiligen
Seiten und einen zu schwachen Kontrast über dem hellen Bodengitter.
Der Rahmen richtet sich jetzt nach der längsten Seite. In der Kammer
liegt eine dunkle Fläche unter der Zahl der gelesenen Platten. Eine
Aufnahme wechselte mitten im Kampf ins Vollbild und brach bei einem
offenen Menü ab. Der direkte Durchlauf bei fester Fenstergröße gelang.

Die Kontrolle der Vorlesetexte vergleicht die hinterlegten Beschreibungen
mit der Anzeige. Ein persönlicher Durchlauf mit VoiceOver steht aus.
