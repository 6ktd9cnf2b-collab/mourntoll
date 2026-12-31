extends RefCounted

const Room = preload("res://game/room.gd")
const Crypt = preload("res://art/crypt.gd")
const Relics = preload("res://art/relics.gd")


func run(check: Callable) -> void:
	var crypt := Crypt.new()
	for depth in 3:
		crypt._depth = depth
		var room := Room.new(0, [Vector2i.UP, Vector2i.LEFT], depth)
		var state := crypt._rng.state
		var first := _arrangement(crypt, room, 13)
		check.call(not first.is_empty() and first == _arrangement(crypt, room, 13),
			"Die Wanddetails auf Ebene %d sind reproduzierbar" % depth)
		check.call(first != _arrangement(crypt, room, 42) and crypt._rng.state == state,
			"Die Requisiten variieren unabhängig vom Zufallsgenerator der Architektur")
		for variant in 4:
			room = Room.new(variant, [Vector2i.UP, Vector2i.LEFT], depth)
			var stones := _arrangement(crypt, room, variant)
			check.call(_paths_clear(stones, room), "Requisiten halten Türen und Wege auf Ebene %d frei" % depth)
		# Bei Abstiegen mit dem alten Grundriss gibt es auf jeder Ebene Trennwände.
		var legacy := Room.new(0)
		check.call(_paths_clear(_arrangement(crypt, legacy, 13), legacy),
			"Die Trennwand alter Abstiege bleibt frei")
	crypt._chamber = true
	var chamber := Room.new(1, [Vector2i.DOWN])
	check.call(_paths_clear(_arrangement(crypt, chamber, 42), chamber, true),
		"Die schwingende Glocke behält ihre Nische")
	crypt.free()


func _arrangement(crypt: Crypt, room: Room, room_seed: int) -> Array[Transform3D]:
	crypt._boxes.clear()
	crypt._colors.clear()
	crypt._models.clear()
	Relics.arrange(crypt, room, crypt._depth, room_seed)
	var shapes := crypt._boxes.duplicate()
	for model in crypt._models:
		var bounds: AABB = model.get_aabb()
		var shape := Transform3D(Basis.from_scale(bounds.size), bounds.get_center())
		for at in crypt._models[model].transforms:
			shapes.append(at * shape)
	for node in crypt.get_children():
		if node is MeshInstance3D:
			var bounds: AABB = node.get_aabb()
			shapes.append(node.transform * Transform3D(Basis.from_scale(bounds.size), bounds.get_center()))
		elif node is MultiMeshInstance3D:
			var mesh: MultiMesh = node.multimesh
			var bounds: AABB = mesh.mesh.get_aabb()
			var shape := Transform3D(Basis.from_scale(bounds.size), bounds.get_center())
			for i in mesh.instance_count:
				shapes.append(node.transform * mesh.get_instance_transform(i) * shape)
		node.free()
	return shapes


func _paths_clear(stones: Array[Transform3D], room: Room, chamber := false) -> bool:
	var walk_area := Room.BOUNDS.grow(-Room.RADIUS)
	var reserved: Array[Rect2] = [Rect2(-1.5, -7, 3, 2), Rect2(-8, -1.5, 2, 3)]
	reserved.append_array(room.walls)
	if chamber:
		reserved.append(Rect2(Crypt.YOKE.x, Crypt.YOKE.z - 2, 1.5, 4))
	for stone in stones:
		var box := stone * AABB(-Vector3.ONE * 0.5, Vector3.ONE)
		var footprint := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		for zone in reserved:
			if footprint.intersects(zone):
				return false
		if box.end.y > 0.025 and footprint.intersects(walk_area):
			return false
	return true
