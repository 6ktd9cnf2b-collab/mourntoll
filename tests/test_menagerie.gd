extends RefCounted

const Arena = preload("res://game/arena.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const KINDS := [
	"black_knight", "bell_golem", "bridge_troll", "dark_wolf",
	"giant_rat", "thorn_widow", "salt_scorpion", "ore_beetle",
	"shaft_bat", "bog_toad", "shard_witch", "chain_penitent",
	"plague_reeve", "wick_mother", "coin_eater", "root_elder",
	"frost_serpent", "slag_boar", "deep_kraken", "ash_drake",
]


func run(check: Callable) -> void:
	for kind in KINDS:
		check.call(Enemy.STATS.has(kind) and Enemy.SPEED.has(kind) and Enemy.NAMES.has(kind),
			"Kampfprofil, Tempo und Name für " + kind)
	for seed_value in [42, 1874, 32107]:
		var seen := {}
		for depth in 3:
			var run := Descent.new(seed_value)
			if depth > 0:
				run.depth = depth
				run.restore(Dungeon.ENTRY, [], true, 100)
				run._wave = run._waves.size() - 1
				run._setup_wave()
			run.game.alert = true
			var start := run.game.enemies.size()
			var count := 0
			for i in 420:
				run.game.advance(Pilgrim.STEP)
				for index in range(start, run.game.enemies.size()):
					var foe := run.game.enemies[index]
					if foe.kind in KINDS:
						count += 1
						seen[foe.kind] = true
						check.call(foe.emergence == 0 and foe.fighter.phase == Fighter.Phase.IDLE
							and foe.pos.distance_to(run.game.hero_pos) >= 3.0
							and not run.game.room.path(foe.pos, run.game.hero_pos).is_empty(),
							"Freier, erreichbarer Platz ohne Vorzeichen oder Soforttreffer für " + foe.kind)
				start = run.game.enemies.size()
			check.call(count == (15 if depth == 0 else 20), "Große gemischte Gruppe auf Ebene %d" % (depth + 1))
		check.call(seen.size() == 20, "Alle zwanzig Arten sind im normalen Abstieg erreichbar")
	var found := {}
	for wave in range(2, 31):
		var arena := Arena.new(32107, wave)
		for index in arena.total():
			var kind := arena.kind(index)
			if kind in KINDS:
				found[kind] = true
				check.call(index < Arena.FORMATION.size() and not arena.boss(), "Nur unangekündigte Arena-Plätze")
	check.call(found.size() == 20, "Alle Arten kämpfen auch in der Arena")
