# M2 · Der erste Abstieg

Der Weg führt von der Vorkrypta über die Wegscheide zum Glockenschacht.
Die Grabkammer ist ein freiwilliger Umweg. Die Rückkehr beendet die Runde.
Beim nächsten Abstieg bleibt der Besitz erhalten und der Seed steigt um eins.
Nach einer Niederlage gilt wieder der Besitz vom Beginn der Runde.

## Durchläufe zu #12

Godot 4.8 stable mit Metal auf einem Apple M2 Pro. Ein lokales Testskript
hat im Spielfenster Mausklicks auf Gegner, Boden, Funde, Inventarknöpfe,
Durchgänge und Treppe ausgelöst. Die Zeiten zählen Simulationsschritte bei
60 Hz ab dem ersten Angriff einschließlich der kurzen Inventarpausen.
Ein Mensch braucht zusätzlich Zeit für Orientierung und Entscheidungen.

| Seed v1 | Ton | Weg | Zeit | Ergebnis |
| --- | --- | --- | ---: | --- |
| 1873 | an | mit Grabkammer | 36,50 s | Rückkehr mit 22 Schaden und 124 Leben |
| 2828 | aus | direkt, Ersatzplan | 30,87 s | Rückkehr mit 20 Schaden und 100 Leben |
| 42 | aus | mit Grabkammer | 36,15 s | Rückkehr mit 24 Schaden und 146 Leben |
| 7 | an | mit Grabkammer | 36,63 s | Rückkehr mit 24 Schaden und 136 Leben |
| 1873 | an | neu geladen, ohne Ausweichen | 5,95 s | Niederlage, Neustart mit vollem Leben und demselben Plan |
| 1873 | aus | mit Grabkammer | 36,50 s | Gleicher Fund und gleiche Werte wie mit Ton |

Nach jeder Rückkehr begann über den Knopf „Neuer Abstieg“ eine andere
Ebene mit der angelegten Waffe. Ein erster Versuch mit Seed 42 endete
vorzeitig ohne Abschlussmeldung. Die Tabelle enthält den vollständigen
Wiederholungslauf. Der Grund für den Abbruch blieb unklar.

## Beobachtungen

- **Orientierung.** Die Karte markiert den aktuellen Raum mit einem Ring.
  An der Wegscheide weist die Glocke zum Schacht. Der Zusatz „Rüstung“
  erklärt den Umweg. Auch stumm ließ sich die Rückkehr über die
  beschrifteten Ziele und die sichtbaren Wellen erreichen.
- **Lesbarkeit.** Anfangs überdeckten Türnamen die ankommende Figur.
  Die Schilder weichen ihr jetzt aus. Die erneute Bildkontrolle zeigte
  die Figur frei. Die Tests liefen bei 1280 × 800 und 960 × 540.
- **Kampftempo.** Beim ersten Hüter dauerte es mit Ausweichen rund
  13,5 Sekunden bis zur Siegkontrolle. Beim zweiten waren es mit dem
  Zweihänder rund 9,6 Sekunden. Ohne Ausweichen tötete bereits der
  dritte Hammerschlag die Figur in der Startausrüstung.
- **Wert der Beute.** Bei Seed 1873 erhöht der Zweihänder den Schaden
  von 15 auf 22. Das spart zwei von sieben Treffern. Das Ringhemd hebt
  das maximale Leben von 100 auf 124. Damit überlebt die Figur einen
  weiteren Hammerschlag. Nach der Aufnahme genügt bei beiden Funden
  ein Klick auf „Anlegen“.

Für die [Demo](spielkonzept.md) bleiben ein Dorf mit zwei Händlern, eine
Klasse mit sechs Fähigkeiten, drei Ebenen, sechs bis acht Gegnertypen,
ein Boss und 30 bis 50 Basisgegenstände als Richtwerte bestehen. Schon
zwei Kämpfe zeigen den Nutzen eines Waffenwechsels. Beide Hüter verlangen
aber dasselbe Ausweichmanöver. Vor dem Ausbau der Beutetabelle sollte
ein zweiter Gegnertyp eine andere Reaktion verlangen. Ob der volle
Umfang trägt, bleibt bis zum ersten unbegleiteten Spieltest offen.

## Technische Prüfung

Der [lokale Testlauf](../README.md) meldete in einem frischen Klon
601 Prüfungen und null Fehler. Auch der Import und der anschließende
Abstieg mit Seed 1873 und Ton gelangen dort. Git blieb sauber.

- **#7 und #8** · Der [Raumtest](raumteile.md) ergänzt die Prüfung von
  128 festen Seeds auf identische Wiederholung, freie Startpunkte,
  passende Türen, überschneidungsfreie Räume und erreichbare Ziele.
  Seed 2828 erschöpft alle 16 Versuche. Die Warnung mit Seed ist erwartet.
  Der [Regressionstest](../tests/test_dungeon.gd) prüft den Ersatzplan.
- **#9 und #10** · Getestet wurden [Würfe und Grenzen](../tests/test_loot.gd),
  [volle Taschen und Tauschvorschau](../tests/test_inventory.gd) sowie
  [beide Kämpfe mit echten Schadenswerten](../tests/test_descent.gd).
  Die Inventarpause verhindert Laufbefehle durch das offene Menü.
- **#11** · Im Stereosignal wechselte die Glocke beim Vorbeilaufen
  die Seite. Bei wiederholten gleichzeitigen Geräuschen blieb der
  gemessene Spitzenwert unter 0,19 bei einer Vollaussteuerung von 1.
  Stummschalten und Beenden ergaben Stille. Die [Szenentests](../tests/test_scene.gd)
  deckten zwei Fehler auf. Die Glocke lief in der Inventarpause weiter
  und der letzte Treffer wurde abgeschnitten. Beide Fälle bestehen jetzt.

## Offene Abnahme

1. **#11** · Die [Hörprobe mit Kopfhörern](klang.md) steht aus.
   Dabei prüfen, ob das Schaben des Hammers auch während des Läutens
   gut zu hören ist.
2. **#12** · Eine Person ohne Vorwissen soll ohne Anleitung starten.
   Beobachten, ob sie den Hüter findet und besiegt, den Fund anlegt
   und die Rückkehr erreicht. Seed, Zeit und erste Hürde festhalten.
   Bei Schwierigkeiten die betreffende Bedienung vereinfachen und
   dieselbe Stelle erneut testen.
