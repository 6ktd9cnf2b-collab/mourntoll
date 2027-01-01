extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	check.call(not village.has_node("Mill/Bridge") and not village.has_node("Churchyard/Bridge"),
		"Keine Stege zwischen Dorfzielen")
	check.call(village.has_node("Mist"), "Nebelschwaden vor den Ruinen")
	var points := [Village.MILLER, Village.SEXTON, Village.WEST_LAMP, Village.FEN,
		Village.FROST, Village.SMITH, Village.MERCHANT, Village.RESIDENT, Village.STAIRS]
	for target: Vector2 in points:
		check.call(Village.Paths.zone(target) == 0, "Ein gemeinsamer Dorfgrund für " + str(target))
		check.call(not Village.walkable(Village.landmark(target)), "Ziel abseits der Spur " + str(target))
	points.append_array([Village.START, Village.RETURN, Vector2.ZERO])
	for start: Vector2 in points:
		for finish: Vector2 in points:
			var route := Village.path(start, finish)
			var safe := not route.is_empty() and route[-1] == finish
			var previous := start
			for turn in route:
				for i in 81:
					safe = safe and Village.walkable(previous.lerp(turn, i / 80.0))
				previous = turn
			check.call(safe, "Durchgehend begehbarer Weg von %s nach %s" % [start, finish])
	check.call(Village.path(Village.START, Vector2(30, 30)).is_empty(), "Kein Weg ins Abseits")
	village.free()
