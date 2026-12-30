# Mourntoll

> Seit hundert Jahren hat das Dorf keine Glocke mehr.
> Gestern Nacht hat sie wieder geläutet. Von unten.

Mourntoll ist ein eigenständiges, isometrisches Dark-Fantasy-Action-Rollenspiel.
Im Mittelpunkt stehen die Erkundung unterirdischer Gewölbe, Kämpfe in Echtzeit
und die Entwicklung der Spielfigur durch Ausrüstung und Fähigkeiten.

## Erstes Duell spielen

Der Prototyp startet direkt in der Vorkrypta. Besiege den Glockenhüter mit
dem Schwert. Ein Treffer seines Hammers kostet mehr als ein Drittel des Lebens.

- **Klicke auf den Boden**, um zu laufen. Ein weiterer Klick ersetzt das Ziel.
- **Klicke auf den Hüter**, um dich zu nähern und wiederholt anzugreifen.
- **Klicke außerhalb des Warnkreises auf den Boden**, sobald er ausholt.
  Greife während seiner Erholung erneut an.
- **Wähle „Erneut kämpfen“ oder drücke R** nach Sieg oder Niederlage.

Der Raum mit der offenen Tür ist der Kampftest für M1. Der weitere Abstieg,
Beute, Ton, Dorf und Spielstände folgen später. Das
[Spielkonzept](docs/spielkonzept.md) beschreibt die geplante Demo.
Die [lokalen Prüfergebnisse](docs/m1-pruefung.md) zeigen den Stand der Abnahme.

## Lokal starten und testen

Verwende Godot **4.8 stable** in der Standardausgabe mit GDScript.
Der Mobile-Renderer lief auf dem Mac mit Metal. Die feste orthografische
3D-Kamera zeigt das Gewölbe aus einem schrägen Blickwinkel. Alle Modelle,
Materialien und Markierungen entstehen aus eigenem Code in [art](art/).
Für Text nutzt das Spiel vorhandene Systemschriften und Godots Standardschrift.
Weitere Pakete oder Exportvorlagen sind für M1 nicht nötig.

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
