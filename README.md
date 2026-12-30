# Mourntoll

> Seit hundert Jahren hat das Dorf keine Glocke mehr.
> Gestern Nacht hat sie wieder geläutet. Von unten.

Mourntoll ist ein eigenständiges, isometrisches Dark-Fantasy-Action-Rollenspiel.
Im Mittelpunkt stehen die Erkundung unterirdischer Gewölbe, Kämpfe in Echtzeit
und die Entwicklung der Spielfigur durch Ausrüstung und Fähigkeiten.

## Entwicklungsstand

Das Repository enthält die Projektkonfiguration und die Entwicklungsrichtlinien.
Ein spielbarer Build liegt noch nicht vor. Godot 4 mit GDScript ist als technische
Ausgangsbasis vorgesehen. Die genaue Engine-Version und die Start- und Testbefehle
werden mit dem ersten lauffähigen Projekt festgehalten.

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
