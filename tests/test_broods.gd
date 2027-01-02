extends RefCounted

const D = preload("res://game/descent.gd")


func run(check: Callable) -> void:
	for site in [["", 0, "Skelettgrab"], ["grove", 0, "Spinnenkokon"], ["", 6, "Rattennest"],
			["", 2, "Dämonenportal"], ["", 40, "Vampirgruft"]]:
		var plan := D.Dungeon.new(1873, mini(2, site[1]), D.Dungeon.VERSION, site[0], site[1] if site[1] > 2 else 0)
		var room := plan.room(plan.reach_index())
		var nest = room.reach.get("nest")
		check.call(nest and nest.title == site[2], "Brutstätte am richtigen Ort")
		if not nest:
			return
		check.call(room.walkable(nest.at) and room.path(room.reach.centers[0], nest.at).size() > 0, "Zugang")
		var game := D.Encounter.new(room)
		game.setup(["gnome"], nest.at + Vector2.UP)
		game.hero_pos = nest.at
		var spells := D.Skills.new()
		spells.spells.append("ring")
		var magic := D.Magic.new(42)
		check.call(magic.cast("ring", game, spells).is_empty(), "Ring wirkt")
		magic.advance(3.0, game)
		check.call(nest.hp == 0, "Flächentreffer zerstören " + site[2])
	_test_clock(check)


func _test_clock(check: Callable) -> void:
	var run := D.new(1873)
	run.restore(D.Dungeon.HUB, [0], false, 100)
	var road := run.game.room.reach
	road.cleared = 16383
	var nest = road.get("nest")
	var game := run.game
	game.hero_pos = nest.at
	game.hero.health_floor = 1
	run.advance(4.91)
	var warnings: Array = nest.points.duplicate()
	check.call(warnings.size() >= 3 and game.living() == 0, "Warnung vor der ersten Ankunft")
	run.advance(0)
	check.call(warnings == nest.points, "Pause")
	game.active_limit = 0
	run.advance(1.11)
	check.call(game.living() == 0, "Volles Feld")
	game.active_limit = 18
	run.advance(0.1)
	var alive := game.living()
	check.call(alive >= 3 and alive <= 6, "Nur eine Gruppe")
	for foe in game.enemies:
		check.call(foe.pos.distance_to(game.hero_pos) >= 3, "Freier Eintritt")
	game.hero_pos = road.centers[3]
	run.advance(6.1)
	check.call(game.living() == alive, "Entfernung stoppt Nachschub")
	game.hero_pos = nest.at
	run.advance(4.91)
	var before := run.ground().size()
	game.container_hit.emit(nest.at)
	game.container_hit.emit(nest.at)
	run.advance(1.2)
	game.container_hit.emit(nest.at)
	run.advance(1.2)
	check.call(nest.hp == 0 and game.living() == alive, "Zerstörung geht vor Nachschub")
	check.call(run.ground().size() == before + 1 and nest.paid, "Genau ein Fund")
	var copy := D.Dungeon.new(1873, 0).room(1).reach
	check.call(copy.restore(road.save()) and copy.get("nest").hp == 0 and copy.get("nest").paid,
		"Ruine und Ausgabe bleiben erhalten")
