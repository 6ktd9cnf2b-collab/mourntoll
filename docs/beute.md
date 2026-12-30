# Funde im ersten Abstieg

Ein Klick auf einen Fund öffnet nach der Aufnahme die Vorschau. **Anlegen**
tauscht den Gegenstand mit der bisherigen Ausrüstung. **Ablegen** bringt ihn
zurück in den Rucksack. **Auf den Boden** lässt ihn im Raum liegen. Mit **I**
oder **Esc** schließt du die Vorschau ohne weitere Änderungen.

Der Rucksack hat sechs Spalten und vier Reihen. Klicke einen Gegenstand an,
dann ein freies Feld als neue linke obere Ecke. Ein erneuter Klick auf den
Gegenstand hebt die Auswahl auf. Für einen Tausch muss die bisherige
Ausrüstung ins Raster passen. Die frei werdenden Felder zählen dabei mit.

## Werte und Würfe

| Vorlagen-ID | Fund | Felder | Grundbonus | Selten mit Zusatz |
| --- | --- | --- | --- | --- |
| `bronze` | Bronzeklinge | 1 × 2 | +5 Schaden | +7 bis +9 |
| `greatsword` | Zweihänder | 1 × 3 | +7 Schaden | +9 bis +11 |
| `mail` | Ringhemd | 2 × 2 | +24 max. Leben | +30 bis +36 |
| `plate` | Brustpanzer | 2 × 3 | +36 max. Leben | +42 bis +48 |

Der erste Hüter hinterlässt eine Waffe. In der Grabkammer liegt eine
Rüstung. Beim letzten Hüter bleibt der Wurf mit 25 % Wahrscheinlichkeit
leer. Alle für den Wurf passenden Vorlagen sind gleich wahrscheinlich.
Jeder Fund ist mit 25 % Wahrscheinlichkeit selten. Nur Waffen können
„Scharf“ (`sharp`, +2 bis +4 Schaden) erhalten, nur Rüstung „Gefüttert“
(`lined`, +6 bis +12 maximales Leben). Die Grenzen sind eingeschlossen.
Rüstung erhöht das Maximum. Vor einem neuen Kampf wird das Leben aufgefüllt.
Wiederholtes Anlegen heilt keine Wunden.

[Loot](../game/loot.gd) benutzt einen eigenen Zufallsgenerator je Wurf.
[Descent](../game/descent.gd) leitet seinen Startwert aus dem Seed der Ebene
und dem Raum ab. Die Reihenfolge der Besuche beeinflusst weder Funde noch
Grundriss. Zwei gleiche Würfe erzeugen getrennte Gegenstände. Die Vorschau
prüft den Tausch auf einer Kopie des [Inventars](../game/inventory.gd).
