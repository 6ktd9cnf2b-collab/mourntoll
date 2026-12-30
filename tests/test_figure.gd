extends RefCounted

const Figure = preload("res://art/figure.gd")


func run(check: Callable) -> void:
	var silhouettes: Array[Vector3] = []
	for kind: String in ["hero", "warden", "archer", "lancer", "cantor", "stalker", "hound", "boss"]:
		var figure := Figure.new(kind != "hero") if kind in ["hero", "warden"] else Figure.new(true, kind)
		var tree: SceneTree = Engine.get_main_loop()
		tree.root.add_child(figure)
		var bounds := _bounds(figure)
		if kind == "boss":
			check.call(bounds.end.y > 2.8 and bounds.size.x > 2.2, "Die Krone überragt den Glockenhüter")
		check.call(figure.kind == kind and absf(bounds.end.y - figure.height) < 0.25,
			"%s hat eine zur Figur passende Zielhöhe" % kind)
		check.call(absf(bounds.position.y) < 0.15, "%s steht auf dem Boden" % kind)
		var size := bounds.size.snapped(Vector3.ONE * 0.1)
		check.call(size not in silhouettes, "%s hat eine eigene Silhouette" % kind)
		silhouettes.append(size)
		_animation(figure, check)
		figure.free()


func _animation(figure: Figure, check: Callable) -> void:
	var idle := _pose(figure)
	figure.pose(0.1, true, -1.0, -1.0, false)
	var walking := _pose(figure)
	figure.pose(0.0, false, -1.0, -1.0, false)
	var standing := _pose(figure)
	check.call(walking != standing, "%s bewegt sich beim Laufen" % figure.kind)
	figure.pose(0.0, false, 0.8, -1.0, false)
	var warning := _pose(figure)
	figure.pose(0.0, false, 1.0, -1.0, false)
	var strike := _pose(figure)
	figure.pose(0.0, false, -1.0, 0.0, false)
	check.call(warning != standing and warning != strike and strike == _pose(figure),
		"%s holt aus und trifft beim Wechsel zur Erholung" % figure.kind)
	figure.hit()
	figure.pose(0.0, false, -1.0, -1.0, false)
	check.call(_pose(figure) != standing, "%s zuckt bei Treffern zurück" % figure.kind)
	figure.pose(0.6, false, -1.0, -1.0, true)
	check.call(_bounds(figure).end.y < figure.height * 0.7, "%s fällt beim Tod" % figure.kind)
	figure.reset()
	figure.pose(0.0, false, -1.0, -1.0, false)
	check.call(_pose(figure) == idle, "%s kehrt in die Ausgangspose zurück" % figure.kind)


func _pose(figure: Figure) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for part in figure.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree():
			result.append(part.global_transform)
	return result


func _bounds(figure: Figure) -> AABB:
	var result := AABB()
	var empty := true
	for part in figure.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree():
			var transform: Transform3D = part.global_transform
			for vertex: Vector3 in part.mesh.get_faces():
				if empty:
					result.position = transform * vertex
					empty = false
				result = result.expand(transform * vertex)
	return result
