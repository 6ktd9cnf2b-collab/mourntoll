extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Architecture = preload("res://art/architecture.gd")
const Room = preload("res://game/room.gd")


func run(check: Callable) -> void:
	# Die Galerie endet am Portal. Lokales +Z zeigt zur begehbaren Fläche.
	for depth in 3:
		for length in [6, 7, 14, 16]:
			var wall := Crypt.new()
			wall._depth = depth
			wall._rng.seed = 13
			wall._weather.seed = length
			wall.lighting = Crypt.VaultLight.new(depth, 0, false)
			var front := Architecture.new(wall, Vector3.ZERO, Basis.IDENTITY)
			front.build(length)
			var bounds := AABB()
			for transform in wall._boxes + front._profiles.transforms + front._rocks.transforms:
				bounds = bounds.merge(transform * AABB(-Vector3.ONE * 0.5, Vector3.ONE))
			for mesh in wall._models:
				for transform in wall._models[mesh].transforms:
					bounds = bounds.merge(transform * mesh.get_aabb())
			check.call(bounds.end.z < Room.RADIUS and bounds.end.y > 2.4,
				"Die hohe Rückwand bleibt außerhalb der Laufwege auf Ebene %d" % depth)
			check.call(bounds.position.x >= -0.001 and bounds.end.x <= length + 0.001,
				"Die Wand endet am Portal, auch bei %d m Länge" % length)
			var profiles := 0
			for child in wall.get_children():
				if child is MultiMeshInstance3D and child.multimesh.mesh is CylinderMesh:
					profiles += child.multimesh.instance_count
			check.call((profiles > 0) == (depth == 1) and profiles == front._profiles.transforms.size(),
				"Die Seile im Stollen nutzen gebündelte Rundprofile")
			if depth == 2:
				var duct := Crypt.Models.mesh(Crypt.Foundry.CASTING, "Conduit")
				check.call(wall._models[duct].transforms.size() == length,
					"An jedem Wandsegment der Gießerei liegt ein Rohr mit Flansch")
			wall.free()
	_pendants(check)
	_deposits(check)


func _pendants(check: Callable) -> void:
	var wall := Crypt.new()
	wall._depth = Crypt.SALT
	wall.lighting = Crypt.VaultLight.new(Crypt.SALT, 0, false)
	wall._rng.seed = 13
	wall._weather.seed = 1873
	var left := Architecture.new(wall, Vector3.ZERO, Basis(Vector3.UP, PI / 2))
	left.build(28)
	var lamp := Crypt.Models.mesh(Crypt.FIXTURES, "Pendant")
	var glass := Crypt.Models.mesh(Crypt.FIXTURES, "Glass")
	var intact: Array[Transform3D] = wall._models[glass].transforms
	var broken := 0
	for at: Transform3D in wall._models[lamp].transforms:
		var hook := at * (Vector3.UP * lamp.get_aabb().end.y)
		check.call(left._profiles.transforms.any(func(rod: Transform3D):
			return hook.distance_to(rod * Vector3(0, 0.5, 0)) < 0.025),
			"Auch an der Seitenwand bleibt der Laternenhaken am Seil")
		if at.basis.y.angle_to(Vector3.UP) > 0.2:
			broken += 1
			check.call(at not in intact, "Schiefe Grubenlaternen haben kein leuchtendes Glas")
	check.call(broken > 0 and not intact.is_empty(), "Das Grubenholz trägt ganze und beschädigte Laternen")
	wall.free()


func _deposits(check: Callable) -> void:
	var wall := Crypt.new()
	wall.build(Room.new(0, [], 1), 13, Vector2.INF, false, 1)
	var group := wall._obstacles[1]
	var model := group.multimesh.mesh
	check.call(model != wall._obstacles[0].multimesh.mesh,
		"Die Felsblöcke sind eigene Netze mit Bruchflächen")
	var surface := model.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
	var closed := not points.is_empty()
	var unit := AABB(-Vector3.ONE * 0.501, Vector3.ONE * 1.002)
	var edges := {}
	var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
	closed = closed and not indices.is_empty()
	for i in indices.size():
		var origin := points[indices[i]]
		closed = closed and unit.has_point(origin) and normals[indices[i]].dot(origin) > 0
		var target := points[indices[i - 2 if i % 3 == 2 else i + 1]]
		if not edges.erase([target, origin]):
			edges[[origin, target]] = true
	check.call(closed and edges.is_empty(),
		"Die Bruchflächen schließen den Fels, zeigen nach außen und halten das Maß des Sockels ein")
	wall.free()
