# Wachen im Gewölbe

Klicke zum Angriff direkt auf einen Gegner. Gegen ein Paar markiert eine
Raute unter dem Lebensbalken dein Ziel. Ein Klick auf den anderen Gegner
wechselt das Ziel. Nach einem Sieg über einen von beiden wählst du den
verbleibenden Gegner mit einem neuen Klick. Du kannst jederzeit auf den
Boden klicken, um dich aus der Gefahrenzone zu bewegen.

| Wache | Erkennungszeichen | Reaktion |
| --- | --- | --- |
| Glockenhüter | Hebt den Hammer über den Kopf | Den Kreis verlassen und in der Erholung zuschlagen. |
| Knochenwache | Blanker Schädel, hebt den Zweihänder über die Schulter | Aus dem Kreis treten und nach dem Hieb kontern. |
| Speerwache | Spitzhelm, senkt das breite Speerblatt zum Stoß | Seitlich aus der kurzen Stoßbahn treten. |
| Hornschütze | Hörnerhelm, zieht die Sehne bis zur Wange | Der langen Schussbahn seitlich ausweichen und die Erholung zum Näherkommen nutzen. |
| Ascheschütze | Spannt den Bogen, eine gestrichelte Linie zeigt die Flugbahn | Seitlich aus der schmalen Schussbahn treten. |
| Gratspieß | Richtet die Lanze aus | Neben die breite Stoßbahn laufen, auch an der Spitze Abstand halten. |
| Grubengnom | Kleine Gestalt mit Zipfelmütze und Dolch, schneller Anlauf | Kurz zurückweichen und die eigene Reichweite nutzen. |
| Kantor | Ein heller Ring breitet sich aus | In den freien Bereich in der Mitte laufen. |
| Steintroll | Hauer und schwere Keule, weiter Schwung | Früh aus dem großen Kreis laufen. In der Erholung angreifen. |
| Wegschneider | Legt einen Kreis auf deinen Weg | Nach Beginn der Warnung die Richtung wechseln. |
| Hetzer | Schneller Anlauf und kurzer Biss | Einen Schritt zurückweichen und sofort kontern. |
| Vampir | Breitet den Mantel aus und legt den Blutkreis an deinen Standort | Aus dem Kreis laufen. Ein Treffer heilt den Vampir um bis zu 10 Lebenspunkte. |

Die helle Kante begrenzt die gefährliche Fläche. Wenn die wandernde Linie
den Rand erreicht, trifft der Angriff. Die Angreifer eines Paars holen
nacheinander aus. Der Boden bleibt frei begehbar. Die Warnung, der
Reaktionshinweis und die Erholung sind auch ohne Ton erkennbar.

## Herkunft und Prüfung

Die [Figuren](../art/figure.gd) verbinden [bewegliche Gliedmaßen](../art/sculpture.gd)
mit 26 eigenen Modellteilen aus Blender. Das [Bestiarium](../art/bestiary.gd)
ergänzt 17 Teile und das [Skelett mit 206 Einzelknochen und eigenen Waffen](skelett.md).
Die [Aufhängung](../art/wardrobe.gd)
teilt Netze zwischen Instanzen. Blickrichtung, Lidschlag, Faltenwurf
und Trefferlicht bleiben für jede Figur unabhängig. Die Schulterplatten
folgen der Drehung der Oberarme und behalten ihre Größe. Beim Übergang
vom Ausholen zur Erholung erreicht die Waffe die Trefferpose.

[Gesichter und Schädelmasken](../tools/faces.py), [Platten und Wams](../tools/harness.py),
[Helme, Kapuze und Mäntel](../tools/headgear.py) sowie die
[Köpfe der Kreaturen](../tools/creature_heads.py) lassen sich mit Blender
5.3.1 aus dem Projektordner neu erzeugen.

```sh
blender -b --factory-startup --python-exit-code 1 --python tools/characters.py
blender -b --factory-startup --python-exit-code 1 --python tools/bestiary.py
"$GODOT" --headless --path . --import
```

Der [erste Export](../tools/characters.py) ersetzt [characters.glb](../art/characters.glb),
der [zweite](../tools/bestiary.py) ersetzt [bestiary.glb](../art/bestiary.glb).
Jedes Teil hat sein lokales Gelenk im Ursprung. Die Quellen verwenden Meter,
Y nach oben und −Z nach vorn. Der Export rechnet für Blender nach Z oben um.
Eckpunktfarben liefern den Grundton, die UV-Koordinaten nach dem Import
Rauheit und Metallanteil. Der [Shader](../art/raiment.gdshader) legt die
Körnung in lokalen Koordinaten auf die Oberfläche. Die Formschlüssel
`Blink` und `Billow` schließen die Lider und heben den Mantelsaum.
`Spread` spannt den Vampirmantel beim Blutentzug auf.

Die [Schrittsteuerung](../art/gait.gd) berechnet die Fußstellung aus der
zurückgelegten Strecke und löst die Kniebeugung über die beiden Beinlängen.
Beim Anhalten setzen die Füße nacheinander auf. Im Geradeauslauf des Pilgers
bei 5,2 m/s über 240 Schritte der Simulation mit 60 Hz sank der größte
Versatz von Absatz oder Spitze zwischen zwei aufeinanderfolgenden Bildern
mit Bodenkontakt von 213,3 auf 1,94 mm. Als Kontakt gelten höchstens 3 mm
Bodenabstand. Die Messung gilt für ebenen Boden und gleichbleibende Richtung.

Beim [Hammerschlag](../art/hammer.gd) holt der Glockenhüter über Kopf
aus, der Erzgießer weiter seitlich. Steht der Pilger nah, führen beide
den Stiel quer vor den Körper. Bei voller Reichweite prallt der Hammer
vom Boden ab. Der Bannschlag lässt die Wachen die Waffe aus der aktuellen
Haltung senken. Ein Treffer bewegt den Oberkörper in Schlagrichtung.
Die Warnfläche und der Zeitpunkt der Schadensberechnung bleiben gleich.

Die [Angriffstests](../tests/test_strikes.gd) prüfen unter anderem den
Phasenwechsel, die Armlängen und den Abbruch beim Loslaufen. In einer
Messreihe mit 60 Hz aus dem Stand und nach dem Anlaufen wurden die
Startklinge und zwölf Fundwaffen mit je drei Schilden kombiniert.
Bei der Pike im Stand sank der größte Versatz eines Ellenbogens zwischen
zwei Bildern gegenüber `b50e8cb` von 54,4 auf 14,8 cm, bei der Hellebarde
nach dem Anlaufen von 60,4 auf 12,5 cm. Die [Hammertests](../tests/test_hammer.gd)
prüfen zusätzlich die Höhe des Hammerkopfs, den Rückprall und den Griff
beider Wachen bei einem Gegentreffer.

[warning.gd](../art/warning.gd) zeichnet die Warnung mit den Abmessungen,
die [enemy.gd](../game/enemy.gd) beim Ausholen festlegt und beim Treffer
auswertet.

Die lokalen Tests prüfen [Kampf und Ausweichen](../tests/test_enemies.gd),
[Posen](../tests/test_figure.gd), [Fußkontakt und Abbremsen](../tests/test_gait.gd),
[Gesichter, Gelenke und Mantelsaum](../tests/test_portraits.gd), [Bogenhand und Trefferlicht](../tests/test_sculpture.gd),
[Warnflächen](../tests/test_warning.gd)
und [Reihenfolge und Belohnungen](../tests/test_waves.gd).

Beim ersten Lauf der erweiterten Tests fehlten die neuen Gegner und
Wellen. Mit den Figuren zeigten die [Anzeigetests](../tests/test_hud_layout.gd)
verdeckte Köpfe und überlappende Lebensbalken am Kartenrand. Die
Bewegungstests erfassten den Abstand der Keule zum Trollkopf und den
Bodenkontakt. In den großen Hallen lassen sich beide entfernten Gegner
über ihre Balken anwählen. Beim Herauszoomen verschwinden die Pfeile,
sobald die Figuren im Bild sind. Unter Godot 4.8 liefen alle 4.160
Prüfungen fehlerfrei. Die Anzeige wurde bei 1280 × 800, 1728 × 800
und 1280 × 1280 geprüft, die Kämpfe im Metal-Fenster bei 1600 × 1000.
