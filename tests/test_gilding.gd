extends RefCounted

const Village = preload("res://art/village.gd")
const Crypt = preload("res://art/crypt.gd")
const Descent = preload("res://game/descent.gd")
const Wardrobe = preload("res://art/wardrobe.gd")


func run(check: Callable) -> void:
	var mantle := Wardrobe.part_mesh("PilgrimMantle")
	check.call(mantle.get_blend_shape_count() == 1
		and _gold(mantle, Vector3(0, -0.62, 0.26), Vector3(0.15, 0.19, 0.22)),
		"Die Glockenstickerei gehört zum beweglichen Pilgermantel")
	var roof := Village.Models.mesh(Village.SQUARE, "WellRoof")
	var plaque := Crypt.Models.mesh(Crypt.Gallery.Wellhead.WELLS, "Memorial")
	for side: int in [-1, 1]:
		check.call(_gold(roof, Vector3(0.71 * side, 2.8, 0.68), Vector3(0.22, 0.14, 0.1)),
			"Goldranken im Giebel neben dem Glasauge")
		check.call(_gold(plaque, Vector3(0.69 * side, 1.84, -0.57), Vector3(0.19, 0.19, 0.07)),
			"Goldene Einlagen in beiden Tafeln am Gedenkbrunnen")
	_floor(check)


# Die Modelle kodieren Rauheit und Metallanteil in den beiden UV-Komponenten.
func _gold(mesh: Mesh, center: Vector3, radius: Vector3) -> bool:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var finish: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var region := AABB(center - radius, radius * 2)
	for i in points.size():
		if region.has_point(points[i]) and finish[i].y > 0.6:
			return true
	return false


func _floor(check: Callable) -> void:
	var vault := Crypt.new()
	var plan := Descent.new(1873).floors[0].plan
	var room := plan.room(Descent.Dungeon.ENTRY)
	vault.build(room, plan.seed_value, plan.stairs(Descent.Dungeon.ENTRY), false)
	var floor_group := vault.get_node_or_null("Flagstones") as Node3D
	check.call(floor_group and floor_group.get_child_count() > 1, "Lokale Lichtbereiche auf dem Hallenboden")
	if floor_group:
		var first: MultiMeshInstance3D = floor_group.get_child(0)
		var count := 0
		var shared := true
		for part: MultiMeshInstance3D in floor_group.get_children():
			count += part.multimesh.instance_count
			shared = shared and part.material_override == first.material_override \
				and part.multimesh.mesh == first.multimesh.mesh \
				and part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		check.call(shared and count > 1000 and first.multimesh.mesh.get_faces().size() == 6,
			"Zwei Dreiecke pro Bodenplatte ohne verdeckte Seiten und Schattendurchlauf")
		vault.reveal([Vector3.ZERO, Vector3.RIGHT], Vector3(12, 9.8, 12), 2)
		for key in ["feet", "actor_count", "blocks", "grain"]:
			check.call(first.material_override.get_shader_parameter(key) == vault._masonry.get_shader_parameter(key),
				"Kontakt und Fugen bleiben am Boden erhalten für " + key)
	vault.build(Crypt.Room.new(1), 1874, Vector2.INF, false, 1)
	check.call(not vault.has_node("Flagstones"), "Der Salzstollen behält seinen eigenen Boden")
	vault.free()
