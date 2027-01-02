# Trefferreaktionen in der Vorkrypta

[Galerie öffnen](index.html) · [Film](Treffer.mp4) · [Standbild](Einschlag.jpg)

Die Galerie zeigt einen Entwurf. Die Spielregeln und die laufende App bleiben
unverändert. Der Pilger, die Knochenwache, der Hetzer und der Steintroll
reagieren auf einen Stich und einen schweren Hieb. Beim zweiten Treffer
folgt ein Gegenangriff. Damit der Troll seine Keule innerhalb des Films
wieder senkt, spielt sein Gegenangriff mit dem Faktor 1,4.

Wähle eine Figur für die Nahaufnahme. Der Film läuft an derselben Stelle
weiter. Bei laufendem Film zeigen die Sprungtasten auch den Anflug der Klinge.
Pausiere für das genaue Kontaktbild und gehe mit den Pfeiltasten am Regler
einzelne Bilder weiter. Bei reduzierter Bewegung beginnt die Galerie pausiert.

## Aufnahmen erneuern

Nach dem [Godot-Import](../../../README.md#lokal-starten-und-testen) im Projektstamm
mit Grafikbeschleunigung ausführen. Für einzelne Kontrollbilder am Ende
`-- probe` ergänzen. Das Werkzeug gibt den Zielordner der Bildfolgen aus.
Für den folgenden Schritt wird FFmpeg mit libx264 gebraucht.

```sh
"$GODOT" --path . --windowed --resolution 320x200 --audio-driver Dummy \
  --fixed-fps 60 --script tools/trefferprobe.gd
frames="$HOME/Library/Application Support/Godot/app_userdata/Mourntoll/Treffer"
cd docs/galerien/Treffer
ffmpeg -framerate 60 -i "$frames/hero/%04d.jpg" \
  -framerate 60 -i "$frames/skeleton_sword/%04d.jpg" \
  -framerate 60 -i "$frames/hound/%04d.jpg" \
  -framerate 60 -i "$frames/troll/%04d.jpg" \
  -filter_complex "[0:v][1:v]hstack[top];[2:v][3:v]hstack[bottom];[top][bottom]vstack,scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p" \
  -c:v libx264 -preset slow -crf 18 -g 30 -movflags +faststart \
  -colorspace bt709 -color_trc bt709 -color_primaries bt709 -an Treffer.mp4
ffmpeg -ss 2.0333 -i Treffer.mp4 -frames:v 1 -q:v 3 Einschlag.jpg
```

## Prüfung

Der [Galerietest](../../../tests/test_hit_preview.gd) scheiterte zuerst am
fehlenden Vorschauwerkzeug. Mit den neuen Bewegungen prüft er über 336
Bilder pro Figur den Rückstoß, die Fußhöhe, die Kopfdrehung, den Gegenangriff
und die Rückkehr zur Ausgangshaltung. Beide Treffer der Knochenwache werfen
helle Splitter ab. Alle anderen Figuren zeigen Blut. Die 37 Prüfungen im
Einzellauf bestanden. Der Test läuft auch mit `--headless --path . --script tests/run.gd`.

Die Lichtreflexe, Flugbahnen und Bodenspuren wurden in den Metal-Aufnahmen
geprüft. WebKit und Chromium spielten den Film lokal ab. Geprüft wurden
auch die vier Bildausschnitte, Zeitlupe, Einzelbild und der pausierte Start.
Für den Grenztest den Regler mit der Ende-Taste ans Filmende setzen und
ein Bild weiterschalten. Beide Browser bleiben im letzten Bild. Erst
„Abspielen“ startet die Schleife wieder.
Die vielen einzelnen Tropfen sind für Nahaufnahmen gedacht. Die Leistung
in großen Gegnergruppen wurde nicht gemessen.

Es gelten die Hinweise zu [Schriften](../../../art/fonts/README.md) und
[Skelettmodell](../../skelett.md).
