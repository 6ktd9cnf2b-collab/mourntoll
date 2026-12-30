# Mourntoll

> Seit hundert Jahren hat das Dorf keine Glocke mehr.
> Gestern Nacht hat sie wieder geläutet. Von unten.

Mourntoll ist ein eigenständiges, isometrisches Dark-Fantasy-Action-Rollenspiel.
Im Mittelpunkt stehen die Erkundung unterirdischer Gewölbe, Kämpfe in Echtzeit
und die Entwicklung der Spielfigur durch Ausrüstung und Fähigkeiten.

## Den ersten Abstieg spielen

Du beginnst an der Treppe in der Vorkrypta. Folge der Glocke durch das
Gewölbe und erreiche die Rückkehrtreppe im Glockenschacht.

1. **Klicke auf den Boden**, um zu laufen. **Klicke auf den Glockenhüter**,
   um dich zu nähern und wiederholt zuzuschlagen. Sobald er ausholt, klicke
   außerhalb des Warnkreises auf den Boden. Greife in seiner Erholung erneut an.
2. **Klicke auf den Fund** und vergleiche Schaden und Platz im Rucksack.
   Wähle **Anlegen**, um die Waffe zu benutzen. **I** öffnet und schließt
   das Inventar. Solange es offen ist, pausiert das Spiel. **Esc** schließt es ebenfalls.
3. **Klicke auf den Namen eines Durchgangs.** An der Wegscheide kannst du
   in der Grabkammer eine Rüstung holen oder direkt zum Glockenschacht gehen.
   Vor jedem neuen Kampf füllt sich dein Leben. **M** schaltet den Ton um.
   Sichtbare Wellen zeigen auch stumm die Richtung der Glocke.
4. **Besiege den zweiten Hüter** und wähle **Rückkehr** an der Treppe.
   Mit **R** beginnst du einen neuen Abstieg mit deiner Ausrüstung und
   dem Inhalt des Rucksacks. Nach einer Niederlage wiederholt **R** den
   gescheiterten Abstieg mit dem Besitz vom Beginn dieses Versuchs.

Der Fortschritt bleibt bis zum Schließen des Spiels erhalten. Das Dorf
und dauerhafte Spielstände folgen später. Das [Spielkonzept](docs/spielkonzept.md)
beschreibt die geplante Demo.

## Lokal starten und testen

Verwende Godot **4.8 stable** in der Standardausgabe mit GDScript.
Der Mobile-Renderer lief auf dem Mac mit Metal. Die feste orthografische
3D-Kamera zeigt das Gewölbe aus einem schrägen Blickwinkel. Alle Modelle,
Materialien und Markierungen entstehen aus eigenem Code in [art](art/).
Für Text nutzt das Spiel vorhandene Systemschriften und Godots Standardschrift.
Weitere Pakete oder Exportvorlagen sind zum Spielen und Testen nicht nötig.

Im Stammordner des Klons unter macOS den Pfad zur lokalen Godot-App anpassen
und die Befehle nacheinander ausführen. Der letzte Befehl öffnet das Spiel.

```sh
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --version
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script tests/run.gd
"$GODOT" --path .
```

Alternativ im Projektmanager [project.godot](project.godot) importieren
und mit F5 starten. Der Testlauf ohne Editor führt alle `tests/test_*.gd`
aus und liefert bei Fehlern einen von null verschiedenen Status.

Die Karte oben rechts zeigt den Seed und die Generatorversion. Der erste
Abstieg startet mit `1873`. Für einen bestimmten Grundriss übergib nach
`--` eine Zahl mit einer bis neun Ziffern. Mit `2828` lässt sich der
spielbare Ersatzplan samt erwarteter Warnung aus dem Testlauf aufrufen.

```sh
"$GODOT" --path . -- --seed=2828
```

## Spielinhalte und Prüfergebnisse

- [Raumteile, Maßstab und Licht](docs/raumteile.md)
- [Beute, Inventar und Werte](docs/beute.md)
- [Klänge und Richtungsprüfung](docs/klang.md)
- [Erster Abstieg in M2](docs/m2-pruefung.md) und [erstes Duell in M1](docs/m1-pruefung.md)

## Mit dem Projekt arbeiten

- [Entwicklungsrichtlinien](CONTRIBUTING.md) für Code, Spielinhalte und lokale Prüfungen
- [Codex-Anweisungen](AGENTS.md) für die Arbeit im Repository
- [Projektkonfiguration](.codex/config.toml) für das native [ECC-Plugin](https://github.com/affaan-m/ECC)

Öffne den Stammordner dieses Klons in Codex. Die Projektkonfiguration aktiviert
`ecc@ecc`, sobald das Projekt als vertrauenswürdig gilt. Auf einem neuen Rechner
lässt sich ECC bei Bedarf in der Codex-CLI einrichten.

```sh
codex plugin marketplace add affaan-m/ECC
codex plugin add ecc@ecc
codex plugin list --json
```

Die Spielentwicklung und alle Prüfungen erfolgen lokal. Das private Repository
enthält keine CI-Pipeline.
