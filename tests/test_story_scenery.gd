extends RefCounted

const Village = preload("res://art/village.gd")
const Crypt = preload("res://art/crypt.gd")
const Pumpworks = preload("res://art/pumpworks.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Mill = Dungeon.Mill


func run(check: Callable) -> void:
	var village := Village.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(village)
	_west_bridge(village, check)
	_well(village, check)
	_tales(village, check)
	village.free()
	_furrow(check)
	for version in [Dungeon.LARGE_ROOMS - 1, Dungeon.VERSION]:
		for bank: String in Mill.BANKS:
			_banks(bank, version, check)


func _west_bridge(village: Village, check: Callable) -> void:
	var mill: Node3D = village.get_node("Mill")
	var first := mill.get_node_or_null("LampReflection") as MeshInstance3D
	var second := mill.get_node_or_null("SecondReflection") as MeshInstance3D
	check.call(first != null and second != null, "Zwei Lichter am Mühlweg")
	if not first or not second:
		return
	var glass := Village.Models.mesh(preload("res://art/fixtures.glb"), "Glass")
	var lamps := 0
	for light in mill.get_children():
		if light is MeshInstance3D and light.mesh == glass and light.position.is_equal_approx(Village.District.WEST_LAMP):
			lamps += 1
			var point: Vector3 = light.global_position
			check.call(Vector2(point.x, point.z).is_equal_approx(Village.landmark(Village.WEST_LAMP))
				and Village.walkable(Village.WEST_LAMP), "Der erreichbare Hinweis zeigt auf die Laterne")
	check.call(lamps == 1 and mill.has_node("WestPost"), "Am versetzten Pfosten hängt die einzige Laterne des Mühlwegs")
	var ground: Node3D = village.get_node("November")
	for reflection in [first, second]:
		check.call(reflection.position.y > ground.position.y
			and reflection.position.y - ground.position.y < 0.03 and reflection.position.z > Village.District.WEST_LAMP.z
			and reflection.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"Das Licht liegt direkt auf dem Wasser")
	check.call(second.position.x - first.position.x > 0.6
		and not village.has_node("Churchyard/SecondReflection"), "Nur im Westen leuchtet es doppelt")


func _well(village: Village, check: Callable) -> void:
	var water := village.get_node_or_null("Memorial/HighWater") as MeshInstance3D
	var buckets := village.get_node_or_null("Memorial/Buckets") as MeshInstance3D
	check.call(water != null and buckets != null, "Eimer und Hochwasser am Brunnen")
	if not water or not buckets:
		return
	for completed in [false, true, false]:
		village.commemorate(completed)
		check.call(water.is_visible_in_tree() == completed and buckets.is_visible_in_tree() == completed
			and village.get_node("Mill/Ladder").is_visible_in_tree() == completed
			and village.get_node("BronzeDust").is_visible_in_tree() != completed,
			"Erst mit der Namenstafel kehrt das Wasser zurück, auch beim Profilwechsel")
	check.call(buckets.get_aabb().size.x > 2.0 and not buckets.is_processing()
		and water.get_aabb().size.x > 2.0, "Die Eimer stehen still, Wasser läuft über den Rand")
	var names: Array[Node] = village.get_node("Memorial").find_children("*", "Label3D", false, false)
	check.call(names.size() == 1 and names[0].text == "MARA  ·  VEIT\nILSE  ·  JON",
		"Die vier Namen stehen in der Reihenfolge der Werkzeuge auf der Tafel")
	for mark in ["Candle", "Ladle", "Tongs", "Chain"]:
		check.call(village.has_node("Memorial/Plaque/" + mark),
			"Auch ohne gelesene Platten trägt die Tafel das Zeichen " + mark)


func _tales(village: Village, check: Callable) -> void:
	for key in ["BirdScale", "TornCoat", "Mill/CarvedBench", "Churchyard/Shell"]:
		var part := village.get_node_or_null(key) as MeshInstance3D
		check.call(part and part.mesh and part.mesh.get_surface_count() == 1, "Dorfgeschichte am Ort " + key)
		if not part:
			continue
		var clear := true
		for p: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var point := part.global_transform * p
			if Village.walkable(Vector2(point.x, point.z)):
				clear = false
				break
		check.call(clear, "Der Weg bleibt frei bei " + key)


func _furrow(check: Callable) -> void:
	var crypt := Crypt.new()
	var plan := Dungeon.new(141, 2)
	var room := plan.room(Dungeon.CHAMBER)
	crypt.build(room, 141, Vector2.INF, false, 2, true)
	var track := crypt.get_node_or_null("BootTrack") as MeshInstance3D
	check.call(track != null, "Ketils Spur am Fuß der Glocke")
	if track:
		var bounds := track.transform * track.get_aabb()
		var patch := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)
		check.call(bounds.end.y < 0.01 and patch.size.x > 1.5
			and not room.hall.belfry.intersects(patch)
			and room.pillars.all(func(form): return not form.intersects(patch)),
			"Die Rille bleibt bodennah und hält beide Gussformen frei")
	crypt.build(plan.room(Dungeon.ENTRY), 141, Vector2.INF, false, 2)
	check.call(not crypt.has_node("BootTrack"), "Die Spur bleibt in der Kammer")
	crypt.free()


func _banks(bank: String, version: int, check: Callable) -> void:
	var plan := Dungeon.new(81, 0, version, Mill.ID)
	var weir := Pumpworks.new()
	weir.build(null, plan.room(Dungeon.HUB), 81)
	var straw := weir.get_node_or_null("Straw") as Node3D
	var iron := weir.get_node_or_null("DoorIron") as Node3D
	check.call(straw and iron and straw.position.x < 0 and iron.position.x > 0,
		"Vor der Wahl liegen Halme westlich und ein Beschlag östlich")
	plan.set_bank(bank)
	weir.sync(plan.mill)
	weir.free()
	var machine := Pumpworks.new()
	machine.build(null, plan.room(Dungeon.EXIT), 81)
	check.call(machine.has_node("Straw") == (bank == Mill.WEST)
		and machine.has_node("DoorIron") == (bank == Mill.EAST),
		"Nur auf der trockenen Seite bleibt die Spur im Schlamm sichtbar")
	machine.free()
