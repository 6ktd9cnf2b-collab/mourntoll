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
	_square(check)
	_floor(check)
	var hatch := preload("res://art/hatches.gd").new()
	for child: MultiMeshInstance3D in hatch.get_children():
		check.call(child.material_override.get_shader_parameter("fill") != null
			and child.material_override.get_shader_parameter("fill") > 0.0,
			"Klappen und Scharniere erhalten auch außerhalb der beleuchteten Mitte Streulicht")
	hatch.free()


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


func _square(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var village := Village.new()
	tree.root.add_child(village)
	var lantern := village.get_node_or_null("Mill/LampReflection") as MeshInstance3D
	var echo := village.get_node_or_null("Mill/SecondReflection") as MeshInstance3D
	check.call(lantern and echo and lantern.mesh == echo.mesh
		and lantern.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"Die beiden Lichtspuren teilen sich das Material am Mühlweg")
	village.free()


func _floor(check: Callable) -> void:
	var vault := Crypt.new()
	var plan := Descent.new(1873).floors[0].plan
	var room := plan.room(Descent.Dungeon.ENTRY)
	vault.build(room, plan.seed_value, plan.stairs(Descent.Dungeon.ENTRY), false)
	_profile(check, vault, true)
	var gate := vault.get_node("Gate") as MultiMeshInstance3D
	var reflections := gate.get_node_or_null("Lamplight") as MultiMeshInstance3D
	vault._fade(gate, 0.6)
	check.call(reflections and is_equal_approx(reflections.get_instance_shader_parameter("fade_out"), 0.6)
		and reflections.multimesh.instance_count == gate.get_node("Candlelight").multimesh.instance_count,
		"Die Reflexe am Tor verschwinden zusammen mit den Kerzen")
	var top: AABB = room.hall.treads[-1]
	check.call(reflections and reflections.position.y > top.end.y
		and reflections.position.y < top.end.y + 0.02,
		"Die Kerzen spiegeln sich direkt über dem Torpodest")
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
	_profile(check, vault, false)
	vault.build(room, plan.seed_value, Vector2.INF, false, 0, false, 0, true)
	_profile(check, vault, false)
	vault.build(room, plan.seed_value, Vector2.INF, false, 0, false, 1)
	_profile(check, vault, false)
	vault.free()


func _profile(check: Callable, vault: Crypt, enabled: bool) -> void:
	check.call(vault.has_node("Flagstones") == enabled
		and vault._masonry.get_shader_parameter("wet_vault") == enabled
		and vault._cover.get_shader_parameter("wet_vault") == enabled,
		"Nur die Vorkrypta hat das feuchte Schieferprofil auf Boden, Mauern und Sichtblockern")
