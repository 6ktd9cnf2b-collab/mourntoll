extends RefCounted

const Village = preload("res://art/village.gd")


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	var meshes := []
	for role: Vector2 in [Village.SMITH, Village.MERCHANT, Village.RESIDENT]:
		var place := Village.landmark(role)
		var person: MeshInstance3D
		for node in village.get_children():
			if node is MeshInstance3D and node.position.is_equal_approx(Vector3(place.x, 0, place.y)):
				person = node
		check.call(person != null, "Die Person steht am Gesprächsort %s" % place)
		if not person:
			continue
		var facing := Vector2(person.basis.z.x, person.basis.z.z).normalized()
		check.call(facing.dot(place.direction_to(role)) > 0.95, "Blick zum Gesprächspartner")
		var shape := person.transform * person.mesh.get_aabb()
		var neck := person.get_node("Neck") as Node3D
		for model: MeshInstance3D in neck.get_children():
			shape = shape.merge(person.transform * neck.transform * model.transform * model.get_aabb())
		check.call(absf(shape.position.y) < 0.015 and shape.end.y > 1.65 and shape.end.y < 2,
			"Die Person steht auf dem Pflaster und passt unter die Markise")
		check.call(person.mesh not in meshes, "Jede Rolle trägt eine eigene Silhouette")
		meshes.append(person.mesh)
	village.free()
