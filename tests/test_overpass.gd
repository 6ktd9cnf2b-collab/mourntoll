extends RefCounted

const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const D = Journey.Descent
const UNDER := Vector2(0, -44)
const TOP := Vector2(0, -84)


func run(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	run.restore(1, [0], false, 100)
	var room := run.game.room
	check.call(room.walkable(TOP) and room.walkable(UNDER), "Zwei Böden an derselben Stelle")
	if not room.walkable(TOP):
		return
	for n in [0, 1, 6, 40]:
		var plan := D.Dungeon.new(1873, 1 if n == 1 else 0, D.Dungeon.VERSION, "", n if n > 1 else 0)
		var hall := plan.room(plan.reach_index())
		for pair in [[TOP, UNDER], [UNDER, TOP]]:
			var route := hall.path(pair[0], pair[1])
			check.call(route.size() >= 3 and route[-1] == pair[1], "Wechsel nur am Aufgang")
		check.call(not hall.clear(UNDER, TOP) and not hall.can_step(TOP, TOP + Vector2.UP * 3), "Decke und Kante")
		check.call(hall.clear(TOP, UNDER + Vector2.DOWN * 5), "Offener Schuss")
		check.call(not hall.clear(TOP + Vector2.RIGHT * 5, UNDER + Vector2(5, 5)), "Brüstung")
	_arches(check, room)
	var game := run.game
	game.hero_pos = UNDER
	check.call(game.move_to(TOP), "Ziel auf der Brücke")
	for i in 550:
		game.advance(0.02)
		if game.route.is_empty():
			break
	check.call(game.hero_pos == TOP and room.hall.floor_height(TOP) >= 3, "Aufstieg und Höhe")
	var blade := D.Loot.make("tonic_large")
	run.ground()[blade] = TOP
	check.call(trip.portal().is_empty(), "Tor auf der Brücke")
	var loaded := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(loaded and loaded.portal().is_empty() and loaded.run.game.hero_pos == TOP
		and TOP in loaded.run.ground().values(), "Fund und Ankunft auf derselben Fläche")
	game.setup(["archer"], UNDER, [UNDER])
	game.wrath.charge = 8
	game.ring()
	game.advance(1.2)
	check.call(game.warden.hp == game.warden.max_hp, "Keine Welle durch den Boden")
	game.attack()
	for i in 1200:
		game.advance(0.02)
		if game.warden.hp == 0:
			break
	check.call(not game.warden.hp, "Angriff führt über den Aufgang zum Schützen")

func _arches(check: Callable, room: D.Dungeon.Room) -> void:
	var bridge = D.Dungeon.Room.Bridge
	room.reach.walls.append(Rect2(-16, -45, 2, 2))
	room.rebuild()
	check.call(bridge.EAST in room.path(UNDER, TOP) and bridge.WEST not in room.path(UNDER, TOP),
		"Bei gesperrter Treppe bleibt der zweite Weg")
	check.call(room.can_step(bridge.EAST + bridge.SHIFT, TOP), "Östlicher Aufgang gehört zur Laufbahn")
	room.reach.walls.pop_back()
	room.rebuild()
	var game := D.Encounter.new(room)
	game.hero_pos = UNDER + Vector2.DOWN * 5
	game.setup(["archer", "archer"], UNDER, [UNDER, TOP])
	game.attack(1)
	var spells := D.Magic.new(1873)
	var skills := D.Skills.new()
	skills.spells.append("fireball")
	check.call(spells.cast("fireball", game, skills).is_empty(), "Freies Schussfeld zur Empore")
	spells.advance(1.0, game)
	check.call(game.enemies[1].fighter.hp < game.enemies[1].fighter.max_hp and game.enemies[0].fighter.hp == game.enemies[0].fighter.max_hp,
		"Explosion nur oben")
	var wall := D.Magic.Effect.new()
	wall.center = TOP
	wall.axis = Vector2.UP
	check.call(D.Magic.wall_contains(wall, TOP, room) and not D.Magic.wall_contains(wall, UNDER, room),
		"Kein Bodenfeuer durch die Decke")
	var preview = preload("res://art/warning.gd").new()
	preview.fit_floor(room)
	preview.preview_wall(TOP, Vector2.UP)
	check.call(preview.position.z == -44 and preview._material.get_shader_parameter("balcony"),
		"Vorschau auf dem Steg")
	preview.free()
	game.hero_pos = UNDER
	game.setup(["archer"], TOP, [TOP])
	game.attack(0)
	game.hold(Vector2.UP)
	game.advance(0.1)
	check.call(game.warden.hp == game.warden.max_hp and game.hero_pos != UNDER, "Dauerangriff nutzt einen Laufweg")
