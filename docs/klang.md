# Der Klang der Vorkrypta

Alle sieben Geräusche sind Eigenproduktionen für Mourntoll. Die
[Klangsynthese](../audio/effects.gd) erzeugt sie aus Schwingungen und
gefiltertem Rauschen mit festem Seed 1873. Es gibt keine fremden Aufnahmen,
Samples oder zusätzlichen Lizenzbedingungen. Godot hält die erzeugten
Monosignale mit 22.050 Hz und 16 Bit im Speicher.

Zwei leicht gegeneinander verstimmte Schwingungen lassen die Bronze der
Glocke nach dem Schlag pulsieren. Die [Tonsteuerung](../audio/soundscape.gd)
setzt die Glocke an den weiterführenden Weg. Beim Vorbeilaufen wandert das
Läuten im Stereobild. Der Luftzug im Gewölbe bleibt leise und mittig.
Schritt, Schwertschwung, Schaben des Hammers, Treffer und Fund haben je
eine eigene Stimme. Das Schaben ist das lauteste Signal. Die Summe aller
Spitzenpegel bleibt unter Vollaussteuerung.

## Lokal prüfen

1. Mit Kopfhörern am ersten Durchgang vorbeilaufen und Richtung sowie
   Lautstärke mit dem sichtbaren Glockenhinweis vergleichen. Der erste
   Schlag kommt nach 0,7 Sekunden, weitere folgen in der Vorkrypta alle
   zehn Sekunden. Im Salzstollen sind es acht, in der Glutgießerei sechs
   Sekunden. Bei gleicher Entfernung klingt die Glocke dort jeweils näher.
2. Beim Ausholen des Hüters auf das Schaben achten. Mit **M** oder der
   Schaltfläche **Ton an** bzw. **Ton aus** stummschalten. Den Kampf
   allein mit Warnkreis und Text spielen.
3. Während des Läutens mehrfach den Raum wechseln. Beim Wechsel endet der
   alte Nachhall. Nach dem Einschalten bleiben zurückliegende Treffer stumm.

Die [lokalen Tests](../tests/test_sound.gd) prüfen unter anderem Raumwechsel,
Stummschaltung, Signalrichtung und Spitzenpegel.
