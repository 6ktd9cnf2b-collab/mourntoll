extends RefCounted

const Figure = preload("res://art/figure.gd")
const Parts = preload("res://art/village_parts.gd")


func run(check: Callable) -> void:
	_skeleton(check)
	_timber(check)


func _skeleton(check: Callable) -> void:
	var model := preload("res://art/skeleton.glb").instantiate()
	var source: PackedScene = model.get_meta("horde") if model.has_meta("horde") else null
	model.free()
	check.call(source != null, "Die Horde hat bereits vor dem ersten Kampf fertige Gelenknetze")
	if not source:
		return
	var reference := Figure.new(true, "skeleton_sword")
	var grouped := source.instantiate()
	check.call(grouped.get_child_count() == 15, "Die Horde behält alle 15 beweglichen Gelenke")
	for joint in grouped.get_children():
		var count := 0
		var bounds := AABB()
		for bone in reference.anatomy.bones.values():
			if bone.get_parent().name != joint.name:
				continue
			var points: PackedVector3Array = bone.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for vertex in points:
				var p: Vector3 = bone.transform * vertex
				bounds = AABB(p, Vector3.ZERO) if count == 0 else bounds.expand(p)
				count += 1
		var part := joint.get_child(0) as MeshInstance3D
		var exact := part.mesh.get_aabb()
		check.call(joint.get_child_count() == 1 and count == part.mesh.surface_get_array_len(0)
			and exact.position.distance_to(bounds.position) < 0.0001
			and exact.end.distance_to(bounds.end) < 0.0001,
			"Volle Geometrie in Griffhaltung für " + str(joint.name))
	grouped.free()
	reference.free()


func _timber(check: Callable) -> void:
	var section := Parts.new()
	section._place(Vector2(2, 5), PI / 2)
	section._box(Vector3(0, 0, 1), Vector3(1, 2, 3), Color("a47246"))
	section._beam(Vector3.ZERO, Vector3.UP, 0.13, Color("587641"))
	section._post(Vector3.ZERO, 0.5, 0.3, 0.8, Color.WHITE)
	section._post(Vector3.UP, 0.03, 0.01, 0.12, Color.RED, 6, true)
	# Der Headless-Renderer verwirft die Transformationen nach dem Upload.
	var frame := section._boxes.transforms[0]
	check.call(frame.origin.is_equal_approx(Vector3(3, 0, 5))
		and frame.basis.z.is_equal_approx(Vector3(3, 0, 0)), "Drehung und Länge der Einzelteile")
	section._finish()
	var batch: MultiMesh
	for child in section.get_children():
		if child is MultiMeshInstance3D:
			batch = child.multimesh
	check.call(batch and batch.mesh is BoxMesh and batch.instance_count == 2 and batch.use_colors,
		"Balken und Gräser teilen sich das Grundnetz und behalten ihre Farben")
	section.free()
