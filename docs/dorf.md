# Der Dorfplatz

Eine Spur aus Bronzestaub führt vom Start über den gepflasterten Platz
zum aufgebrochenen Brunnen. Dort steigen goldene Partikel über den
freigelegten Stufen auf. Nach der Rückkehr steht die Figur näher an der
Treppe und kann direkt wieder absteigen.

Links arbeitet Raban mit Hammer und Amboss an der Esse. Rechts verkauft
Enna ihre Waren unter dem gestreiften Vordach. Odo mit der Laterne steht
am Zaun. Handel und Gespräch sind freiwillig.

## Aufbau und lokale Prüfung

Die [Dorfansicht](../art/village.gd) und ihre [Bauteile](../art/village_parts.gd)
sind eigene GDScript-Modelle. Holz und Pflaster nutzen denselben
[Materialatlas](raumteile.md#quellen-und-prüfung) wie das Gewölbe.
Die drei [Dorfbewohner](../art/resident.gd) tragen Schürze, Schultertuch
oder Mantel. Der Pilger senkt die Klinge und hält lange Waffen aufrecht.
Beim Abstieg wechselt er in Kampfhaltung. Eine Einheit entspricht einem Meter.

Alle Laufziele liegen auf einem konvexen Platz. Deshalb kann die Figur
zwischen beliebigen Zielen geradeaus laufen. Die Personen und der Brunnen
stehen außerhalb des begehbaren Bereichs. Wer sie anklickt, läuft bis
zum zugehörigen Haltepunkt. Beim Abstieg verschwinden die Lichter des
Dorfs und die Bewegung des Bronzestaubs pausiert.

Der [Dorftest](../tests/test_village.gd) prüft die Wege zwischen den sechs
Haltepunkten, die Grenzen des Platzes und das Aus- und Einblenden der
Szene. Für die Grafikprüfung wurden die sechs Positionen in einer
isolierten Szene mit Godot 4.8 und Metal bei 1280 × 800 angesehen.
Dabei wurden störende Bäume an den Dächern versetzt und die Stufen
mit hellen Kanten vom Brunnenboden abgehoben.
