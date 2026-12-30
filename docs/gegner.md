# Wachen im Gewölbe

Klicke zum Angriff direkt auf einen Gegner. Gegen ein Paar markiert eine
Raute unter dem Lebensbalken dein Ziel. Ein Klick auf den anderen Gegner
wechselt das Ziel. Nach einem Sieg über einen von beiden wählst du den
verbleibenden Gegner mit einem neuen Klick. Du kannst jederzeit auf den
Boden klicken, um dich aus der Gefahrenzone zu bewegen.

| Wache | Erkennungszeichen | Reaktion |
| --- | --- | --- |
| Glockenhüter | Hebt den Hammer über den Kopf | Den Kreis verlassen und in der Erholung zuschlagen. |
| Ascheschütze | Spannt den Bogen, eine gestrichelte Linie zeigt die Flugbahn | Seitlich aus der schmalen Schussbahn treten. |
| Gratspieß | Richtet die Lanze aus | Neben die breite Stoßbahn laufen, auch an der Spitze Abstand halten. |
| Kantor | Ein heller Ring breitet sich aus | In den freien Bereich in der Mitte laufen. |
| Wegschneider | Legt einen Kreis auf deinen Weg | Nach Beginn der Warnung die Richtung wechseln. |
| Hetzer | Schneller Anlauf und kurzer Biss | Einen Schritt zurückweichen und sofort kontern. |

Die helle Kante begrenzt die gefährliche Fläche. Wenn die wandernde Linie
den Rand erreicht, trifft der Angriff. Die Angreifer eines Paars holen
nacheinander aus. Der Boden bleibt frei begehbar. Die Warnung, der
Reaktionshinweis und die Erholung sind auch ohne Ton erkennbar.

## Herkunft und Prüfung

Die [Figuren](../art/figure.gd) bestehen aus eigenen, beweglichen
[Körperteilen](../art/sculpture.gd). Modelle einer Rolle teilen sich
die Netze. Für Stahl, Leder und Stoff speichert jeder Eckpunkt Rauheit
und Metallanteil. Die Körnung im [Shader](../art/raiment.gdshader)
bewegt sich mit den Gliedmaßen. Die Bewegungen folgen der
Kampfphase. Beim Wechsel vom Ausholen zur Erholung erreicht die Figur ihre
Trefferpose. Es gibt keine importierten Figurmodelle oder Animationen.
[warning.gd](../art/warning.gd) zeichnet die Warnung mit den Abmessungen,
die [enemy.gd](../game/enemy.gd) beim Ausholen festlegt und beim Treffer
auswertet.

Die lokalen Tests prüfen [Kampf und Ausweichen](../tests/test_enemies.gd),
[Posen](../tests/test_figure.gd), [Bogenhand und Trefferlicht](../tests/test_sculpture.gd),
[Warnflächen](../tests/test_warning.gd)
und [Reihenfolge und Belohnungen](../tests/test_waves.gd).
