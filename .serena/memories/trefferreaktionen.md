# Trefferreaktionen

- In `game/duel.gd` führen `_hit` und `_react` zum Effekt in `art/battle_effects.gd`. `_enter_room` richtet die Bodenhöhe ein. `_clear_remains` räumt die Spuren beim Ortswechsel auf.
- `art/hit_particles.gd` bündelt Flugbahnen und Blutspuren getrennt. Beide Shader verwenden `art/hit_trajectory.gdshaderinc` für übereinstimmende Auftrefforte. Die Spielzeit steuert die Trocknung. Beim Unterqueren der Brücke verschwinden die Spuren mit dem Deck.
- `tests/test_hit_response.gd` prüft auch einen Ansturm mit Blut. Instanzdaten lassen sich nur mit Grafikgerät zurücklesen. Die macOS-Messprobe in `tests/measure.gd` füllt die Reserve überwiegend mit Skeletten.
