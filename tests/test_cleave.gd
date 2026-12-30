extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Loot = preload("res://game/loot.gd")


func run(check: Callable) -> void:
	for id in ["bronze", "greatsword", "hatchet", "maul", "dirk", "pike"]:
		var game := Encounter.new()
		game.hero_pos = Vector2(-4, 2)
		var points := [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2(1.9, 0), Vector2(4, 0)]
		var kinds := []
		for i in points.size():
			points[i] += game.hero_pos
			kinds.append("skeleton_sword")
		game.setup(kinds, Vector2.ZERO, points)
		game.hero.set_attack(20, Loot.STRIKES[id])
		game.hero.begin_attack()
		game._advance_strike(game.hero.windup)
		var dead := []
		for i in points.size():
			if game.enemies[i].fighter.hp == 0:
				dead.append(i)
		var expected := {"bronze": [0, 1], "greatsword": [0, 1, 2, 3], "hatchet": [0, 1],
			"maul": [0, 1, 2], "dirk": [0], "pike": [0, 3]}
		check.call(dead == expected[id], "%s trifft die passende Fläche, getroffen %s" % [id, dead])
		check.call(game.warden.hp > 0, "Das neue Ziel überlebt den Hieb")
	var blocked := Encounter.new()
	blocked.hero_pos = Vector2(2.7, -2)
	blocked.setup(["skeleton_sword", "skeleton_sword"], Vector2.ZERO,
		[Vector2(2.7, -3), Vector2(4.3, -2)])
	blocked.hero.set_attack(20, Loot.STRIKES.greatsword)
	blocked.hero.begin_attack()
	blocked._advance_strike(1.0)
	check.call(blocked.warden.hp > 0, "Der Rundumschlag endet an der Wand")
