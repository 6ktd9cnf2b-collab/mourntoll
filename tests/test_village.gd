extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var targets := [Village.SMITH, Village.MERCHANT, Village.RESIDENT, Village.STAIRS]
	var stops := targets + [Village.START, Village.RETURN]
	for target: Vector2 in targets:
		check.call(not Village.walkable(Village.landmark(target)),
			"Brunnen und Personen stehen außerhalb der Laufwege")
	check.call(_paths_clear(stops), "Alle Laufziele im Dorf sind direkt voneinander erreichbar")
	check.call(not Village.walkable(Vector2(4, 4)) and not Village.walkable(Vector2(-4, -4)),
		"Zaun und Brunnen begrenzen den Platz")
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	var lights := village.find_children("*", "Light3D", true, false)
	check.call(not lights.is_empty(), "Das Dorf hat eigene Lichtquellen")
	village.hide()
	check.call(not village.is_processing(), "Der Bronzestaub pausiert im Gewölbe")
	check.call(lights.all(func(light): return not light.is_visible_in_tree()),
		"Die Lichter des Dorfs leuchten nicht ins Gewölbe")
	village.show()
	check.call(village.is_processing(), "Nach der Rückkehr steigt wieder Bronzestaub auf")
	check.call(lights.any(func(light): return light.is_visible_in_tree()),
		"Bei der Rückkehr ist das Dorf beleuchtet")
	village.commemorate(true)
	check.call(village.get_node("Memorial").is_visible_in_tree() and not village.is_processing(),
		"Die Namenstafel hängt am Brunnen und der Bronzestaub ruht")
	village.commemorate(false)
	check.call(not village.get_node("Memorial").visible and village.is_processing(),
		"Eine neue Reise beginnt wieder vor dem Fund")
	village.free()


func _paths_clear(stops: Array) -> bool:
	for start: Vector2 in stops:
		for finish: Vector2 in stops:
			for i in 21:
				if not Village.walkable(start.lerp(finish, i / 20.0)):
					return false
	return true
