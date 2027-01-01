# Arbeitsanweisungen für Mourntoll

Diese Hinweise gelten für das gesamte Repository. Lies vor Änderungen die
[Entwicklungsrichtlinien](CONTRIBUTING.md) und die betroffenen Dateien.

## Vorgehen

1. Prüfe mit `git status --short --branch` den Ausgangszustand. Bewahre fremde
   Änderungen. Kläre vor der Umsetzung, woran sich der Erfolg beobachten lässt.
2. Erstelle für jede Änderung einen eigenen Branch vom aktuellen `main`.
   Bearbeite die Aufgabe in kleinen, nachvollziehbaren Schritten. Ändere nur
   betroffene Dateien. Lass bei neuen Werkzeugen und Bibliotheken den konkreten
   Nutzen und die Folgekosten in die Entscheidung einfließen.
3. Verwende die tatsächlich im Projekt verfügbaren lokalen Prüfungen. Richte
   keine CI-Pipeline ein. Setze keine globale Konfiguration und erteile keine
   pauschalen Freigaben für Hooks.
4. Befolge nach jeder Änderung den [Abschluss](CONTRIBUTING.md#abschluss-jeder-änderung),
   auch ohne Issue und bei reiner Dokumentation. Prüfe den vollständigen Diff
   einschließlich neuer Dateien. Merge den Branch nach erfolgreichem Review
   in `main`, erstelle und prüfe einen neuen lokalen Build aus `main` und pushe
   `main` nach `origin`. Ersetze die alten Spielbuilds durch den neuen Build.
   Lösche den lokalen Arbeitsbranch erst nach bestätigtem Push und Buildwechsel.
5. Berichte auf Deutsch über Ergebnis, Review, ausgeführte Prüfungen, Push, Build und
   verbleibende Risiken. Nenne bei nicht ausgeführten Prüfungen den Grund.

## ECC in Codex

Nutze je nach Aufgabe passende Skills des Plugins `ecc@ecc`.

| Aufgabe | ECC-Skill |
| --- | --- |
| Code strukturieren oder vereinfachen | `ecc:coding-standards` |
| Tests entwerfen und Fehler reproduzieren | `ecc:tdd-workflow` |
| Spielstände, Ladefehler und ungültige Daten behandeln | `ecc:error-handling` |
| Bedienbarkeit und Barrierefreiheit prüfen | `ecc:accessibility` |
| Neue Dateiformate oder externe Eingaben überprüfen | `ecc:security-review` |
| Ergebnis und Testabdeckung zum Abschluss prüfen | `ecc:verification-loop` |

Übertrage die Prinzipien auf den verwendeten Technologie-Stack. Beispiele aus
anderen Sprachen begründen keine zusätzlichen Abhängigkeiten. Ist ein Skill
nicht verfügbar, nutze die lokalen Projektregeln und nenne relevante Grenzen.
