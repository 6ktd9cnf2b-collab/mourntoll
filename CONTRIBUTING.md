# Entwicklung von Mourntoll

## Änderungen planen

- Beschreibe das gewünschte Verhalten so, dass es sich im Spiel oder mit einem
  Test überprüfen lässt. Gib bei Fehlern die Schritte zur Reproduktion an.
- Halte Änderungen auf eine Aufgabe begrenzt. Trenne funktionale Änderungen
  von umfangreichen Umbenennungen oder Formatierungen.
- Schreibe Projektdokumentation auf Deutsch und technische Bezeichner auf
  Englisch. Halte Start-, Build- und Testanweisungen mit dem Code aktuell.

## Code und Daten

- Bevorzuge kleine, klar benannte Funktionen, explizite Abhängigkeiten und
  typisierte Schnittstellen. Kommentiere Gründe und fachliche Annahmen.
- Trenne Spielregeln von Darstellung, Audio und Eingabe. Schaden, Beute und
  Fortschritt sollen sich unabhängig von einer Szene testen lassen.
- Halte Werte für Gegenstände und Gegner an einer eindeutigen Stelle. Gib
  Zufallsquellen einen reproduzierbaren Startwert (Seed), damit sich Fehler
  in einem Dungeon oder einer Beutetabelle wiederholen lassen.
- Verwende stabile IDs für gespeicherte Inhalte. Versioniere das Speicherformat
  und teste Änderungen mit alten und beschädigten Spielständen. Erhalte bei
  einem fehlgeschlagenen Schreibvorgang den letzten gültigen Stand.
- Prüfe externe Daten an der Systemgrenze. Mache Fehler verständlich und
  vermeide sensible Informationen in Logs. Halte Zugangsdaten, Signierschlüssel
  und persönliche Einstellungen aus dem Repository heraus.

## Spielinhalte

- Verwende eigene oder nachweislich lizenzierte Grafiken, Musik, Sounds und
  Schriften. Dokumentiere für fremde Inhalte Quelle, Urheber, Lizenz und
  nötige Namensnennung zusammen mit dem jeweiligen Inhalt.
- Verwende portable relative Pfade und beachte Groß- und Kleinschreibung.
  Versioniere Quelldateien und nötige Importvorgaben. Lasse generierte Caches,
  temporäre Exporte und lokale Spielstände weg.
- Halte übersetzbare Texte von der Spiellogik getrennt. Vermittle wichtige
  Hinweise auch ohne Farberkennung oder Ton.

## Lokal prüfen

Alle Prüfungen laufen lokal. Es gibt keine CI-Pipeline. Wähle die Prüfungen
passend zur Änderung und halte bei manuellen Tests das Ergebnis fest.

| Änderung | Geeignete Prüfung |
| --- | --- |
| Dokumentation und Konfiguration | Links und Syntax prüfen, Git-Diff kontrollieren |
| Spiellogik oder Fehlerkorrektur | Normalfall und Grenzfälle testen, behobenen Fehler mit einem Regressionstest absichern |
| Levelgenerierung | Mehrere Seeds prüfen, Erreichbarkeit von Start, Zielen und Ausgang nachweisen |
| Grafik, Audio oder Steuerung | Betroffene Szene im Spiel testen, bei Bedarf Auflösung und Eingabegerät variieren |
| Speicherformat | Speichern und Laden, Migration und Verhalten bei fehlerhaften Daten testen |
| Engine, Abhängigkeiten oder Export | Versionen dokumentieren, sauberen Import und Start des betroffenen Builds prüfen |

Mit dem ersten ausführbaren Stand kommen die konkreten Befehle in die
[README](README.md). Diese Git-Prüfungen sind bereits verfügbar.

```sh
git status --short --branch
git diff --check
git diff --cached --check
```

## Git und Abschluss

- Halte `main` verwendbar. Nutze für größere Änderungen einen kurzlebigen
  Aufgabenbranch. Überschreibe keine fremde Arbeit und vermeide erzwungene Pushes.
- Prüfe vor dem Commit die vorgemerkten Dateien mit `git diff --cached`.
  Fasse zusammengehörige Änderungen mit einer aussagekräftigen Commit-Nachricht
  zusammen. Beschreibe bei der Übergabe die Tests und noch offenen Punkte.
