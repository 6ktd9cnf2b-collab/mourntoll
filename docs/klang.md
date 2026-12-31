# Der Klang von Mourntoll

## Musik und Herkunft

Die fünf Instrumentalstücke wurden für Mourntoll mit OpenAI Sound erzeugt.
Es wurden keine fremden Aufnahmen, Samples oder musikalischen Vorlagen
eingesetzt. Für die Nutzung der generierten Ausgabe gelten die Bedingungen
des verwendeten OpenAI-Kontos. Der Build enthält nur die folgenden eigenen
Bearbeitungen im Ordner [audio/music](../audio/music).

| Ort | Datei | Abschnitt der Aufnahme | Verstärkung |
| --- | --- | --- | --- |
| Dorf | village.mp3 | 0–24 s | 4,5 dB |
| Vorkrypta | crypt.mp3 | 24–48 s | 15 dB |
| Salzstollen | salt.mp3 | 48–72 s | 16,9 dB |
| Glutgießerei | foundry.mp3 | 72–96 s | 11,2 dB |
| Glockenkammer | bell.mp3 | 96–120 s | 11,9 dB |

Die Abschnitte wurden mit FFmpeg auf vergleichbare Lautstärke gebracht,
über 90 ms ein- und 450 ms ausgeblendet und mit libmp3lame als Stereo-MP3
mit 48 kHz und 160 kbit/s gespeichert. Godot wiederholt sie per Importvorgabe.
Der [Musikspieler](../audio/score.gd) wechselt die Musik über 1,4 Sekunden.
Beim Ausholen eines Gegners senkt er sie kurzfristig auf 32 Prozent ab.

## Geräusche

Die [Klangsynthese](../audio/effects.gd) erzeugt alle Geräusche im Spiel
aus Schwingungen und gefiltertem Rauschen. Die zehn Effekte verwenden
Seed 1873. Für die acht Umgebungen kommt der jeweilige Ortsindex von −1 bis
6 hinzu. Godot hält die Monosignale mit 22.050 Hz und 16 Bit im Speicher.
Vom knisternden Dorfherd geht es durch die hallende Krypta, vorbei an den
Tropfen im Stollen und dem Dampf der Gießerei bis zum Luftzug in der Kammer.

Die drei [Nebenpfade](ebenen.md#nebenpfade) haben eigene Geräusche.
Im Erlenbruch gluckert Wasser unter den Stegen. Im Frostchor knackt
das Eis im Wind. Im Nachtwald raschelt trockenes Laub in Böen. Die
Musik der Vorkrypta läuft auch auf diesen Wegen. Vor jeder ungeschützten
Falle hörst du am Ort der Markierung zwei kurze Knacklaute. Der Schrein
lässt diese Warnung verstummen. Die sichtbaren Flächen bleiben erhalten,
weil die Falle noch immer Gegner trifft.

Die [Tonsteuerung](../audio/soundscape.gd) setzt die Glocke an den
weiterführenden Weg. Beim Vorbeilaufen wandert das Läuten im Stereobild.
Schritt, Schwung, Warnung, Treffer und Fund haben je eine eigene
Stimme. Der Schritt erklingt beim Auftreten des Fußes. Mit schweren
Zweihandwaffen folgt er dem langsameren Gang des Pilgers. In der Kammer
schlägt der Gegner selbst die Glocke an.

Beim Treffer klingt die Klinge hell nach. Beim Stoß knackt der Schaft,
der schwere Schlag klingt tief und dumpf. Die drei Klänge werden beim
Start vorbereitet und teilen sich die Trefferstimme mit dem Geräusch für
erlittenen Schaden. Die Warnung läuft dabei in unveränderter Lautstärke weiter.

## Manuelle Abnahme

Der Projektverantwortliche hat den Musiktest (#20) und die Kopfhörerprobe
(#11) als bestanden bestätigt. Die Hörprobe umfasste die Richtung des
Läutens und die Hörbarkeit der Warnsignale im Vergleich zum stummen Spiel.

## Lokal prüfen

1. Mit Kopfhörern am ersten Durchgang vorbeilaufen und Richtung sowie
   Lautstärke mit dem sichtbaren Glockenhinweis vergleichen. Der erste
   Schlag kommt nach 0,7 Sekunden, weitere folgen in der Vorkrypta alle
   zehn Sekunden. Im Salzstollen sind es acht, in der Glutgießerei sechs
   Sekunden. Bei gleicher Entfernung klingt die Glocke dort jeweils näher.
2. Nacheinander mit Grabdolch, Eisenpike und Glockenbrecher denselben Hüter
   angreifen. Trefferklang und Lebensabzug vergleichen. Bei abgebrochenem
   Schlag darf nur der Schwung zu hören sein. Das Schaben beim Ausholen
   des Hüters muss auch während eines Treffers erkennbar bleiben. Mit
   **M** stummschalten und den Kampf allein mit Warnkreis und Text spielen.
3. Während des Läutens mehrfach den Raum wechseln. Beim Wechsel endet der
   alte Nachhall. Nach dem Einschalten bleiben zurückliegende Treffer stumm.

4. Mit **T** die Musik auf null setzen. Nach dem Neustart muss nur die
   Geräuschkulisse zu hören sein. Die drei Regler und die Stummschaltung
   liegen getrennt vom Spielstand in `user://audio.json`. Im Tonmenü läuft
   der Ton zur Kontrolle weiter, im Inventar pausiert er.

Die [Mischpulttests](../tests/test_mix.gd) und die [lokalen Tests](../tests/test_sound.gd)
prüfen unter anderem Raumwechsel, Stummschaltung, Signalrichtung und Spitzenpegel
sowie Einsatz und Höhenanteil der Trefferklänge. Der [Umgebungstest](../tests/test_ambience.gd)
prüft die Lautstärke und die Übergänge der Schleifen. Er prüft auch
die Fallenwarnung mit und ohne Schutz sowie bei stummem Spiel.
