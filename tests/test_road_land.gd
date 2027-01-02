extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")


func run(check: Callable) -> void:
	for value in [1873, 1874, 2828]:
		var shapes := {}
		for n in range(1, 41):
			var plan := Dungeon.new(value, (n - 1) % 4, Dungeon.VERSION, "", n, value == 2828)
			var hall := plan.room(plan.reach_index())
			var district = hall.reach.get("land")
			if not district:
				check.call(false, "Grundriss und Wahrzeichen fehlen")
				return
			var key = district.pattern
			check.call(not shapes.has(key), "Eigene Wegform in jeder Schicht %d" % n)
			shapes[key] = true
			if n % 4 == 0:
				shapes.clear()
			_land(hall, check)
		for region in ["fen", "frost", "grove", "mill"]:
			var plan := Dungeon.new(value, 0, Dungeon.VERSION, region)
			_land(plan.room(plan.reach_index()), check)
		for d in 3:
			_land(Dungeon.new(value, d).room(Dungeon.HUB), check)


func _land(hall: Dungeon.Room, check: Callable) -> void:
	var land = hall.reach.get("land")
	var solid: bool = land.blocks.size() >= 10 and not land.title.is_empty()
	for block in land.blocks:
		solid = solid and not hall.walkable(block.get_center())
	check.call(solid, "Alle sichtbaren Hindernisse gehören zur Kollision")
	for p in hall.reach.centers:
		check.call(hall.walkable(p), "Freier Kampfplatz %s" % p)
