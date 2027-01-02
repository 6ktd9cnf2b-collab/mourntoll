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
