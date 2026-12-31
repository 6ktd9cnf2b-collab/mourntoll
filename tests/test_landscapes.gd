extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Room = preload("res://game/room.gd")
const Duel = preload("res://game/duel.gd")
const Village = preload("res://art/village.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")
const Descent = preload("res://game/descent.gd")


func run(check: Callable) -> void:
	for district in [Village.MILLER, Village.SEXTON]:
		await _crossing(district, check)


func _first_view(scene: Duel, check: Callable) -> void:
	var tree := scene.get_tree()
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	var crypt: Crypt = scene.get_node("Crypt")
	var shaders := crypt._shaders
	check.call(not shaders.is_empty(), "Raumshader bereits im Titelbild vorbereiten")
	for file in DirAccess.get_files_at("res://art"):
		if file.ends_with(".gdshader"):
			var shader: Shader = load("res://art/" + file)
			check.call(shaders.has(shader) and shaders[shader].is_valid() and shaders[shader] == shader.get_rid(),
				"Vor dem Aufbruch beim Renderer angemeldet " + file)
	check.call(scene.menu.visible and not crypt.visible and not scene.descent,
		"Vorbereitung öffnet keine Räume und startet keine Reise")


func _crossing(district: Vector2, check: Callable) -> void:
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	var tree: SceneTree = Engine.get_main_loop()
	scene.store.path = "user://test-ferry-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	if district == Village.MILLER:
		await _first_view(scene, check)
	scene._begin()
	scene.game.hero_pos = district
	scene._update_view(0.0)
	var mill := district == Village.MILLER
	var place := "Erlenbruch" if mill else "Frostchor"
	var hud := scene.get_node("HUD")
	await tree.process_frame
	await tree.process_frame
	var targets: Dictionary = hud.get("_targets")
	check.call(targets.size() == 3, "Dorfplatz, Gespräch und Fähre nach " + place)
	for point in targets:
		if point in [district, Vector2.ZERO]:
			continue
		var rect: Rect2 = targets[point]
		check.call(hud.target_at(rect.get_center()) == point, "Fähre separat anklickbar")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = rect.get_center()
		click.pressed = true
		scene._unhandled_input(click)
		break
	for i in 180:
		if not scene.in_village():
			break
		scene._physics_process(Pilgrim.STEP)
	if scene.in_village():
		check.call(false, "Fährfahrt nach " + place)
	else:
		var run: Descent = scene.descent
		check.call(hud.place(run) == place and not scene.village.visible, "Gebietsname und Szenenwechsel")
		var original := scene.store.read()
		check.call(original and original.run.plan.expedition == run.plan.expedition, "Ankunft gespeichert")
		run.game.alert = true
		run.hazard.advance(1.3, run.game, false)
		scene._update_view(0)
		var area := scene.get_node_or_null("Eruption") as Node3D
		check.call(area and area.visible, "Falle hat eine sichtbare Vorwarnung")
		var ink: ShaderMaterial = area.get_child(0).mesh.material
		var blocks: Variant = ink.get_shader_parameter("blocks")
		var gap := run.game.room.hall.gaps[0]
		check.call(blocks is PackedVector4Array and Vector4(gap.position.x, gap.position.y,
			gap.end.x, gap.end.y) in blocks and ink.get_shader_parameter("trap") == true,
			"Die Falle spart Lücken aus, ohne eine Sichtlinie zum Angreifer zu verlangen")
		scene._open_pause()
		var progress := run.hazard.progress
		scene._physics_process(2.0)
		check.call(run.hazard.progress == progress, "Pause hält die Warnung an")
		scene.pause_menu.close()
		scene._restart()
		run = scene.descent
		for index in [0, 1, 3, 1, 2]:
			if index != 0 and not Pilgrim.visit(run, index):
				check.call(false, "Raumwechsel " + place)
				break
			var crypt := scene.get_node("Crypt")
			var ground := crypt.get_node_or_null("Fen" if mill else "Frost")
			check.call(ground and ground.get_child_count() >= 4, "Eigene Landschaft in " + place)
			check.call(crypt.has_node("Gate") == (index in [0, 2]), "Treppe mit Tor nur an Start und Ziel")
			check.call(ground and ground.has_node("Fireflies" if mill else "Snow"),
				"Irrlichter oder Schnee in " + place)
			if ground:
				_water(ground, run.game.room, run.plan.seed_value + index, mill, check)
			if not mill and index == 2:
				var warning: ShaderMaterial = scene.threat.get_child(0).mesh.material
				var cuts: Variant = warning.get_shader_parameter("blocks")
				check.call(cuts is PackedVector4Array and Vector4(-6, -8, -4, 5) in cuts
					and warning.get_shader_parameter("block_count") == run.game.room.hall.blocks().size(),
					"Der Ring des Eisuhus kennt die Spalten und Deckungen des Blauen Doms")
			if run.guarded() and not Pilgrim.fight(run):
				check.call(false, "Kampf " + place)
				break
			scene._update_view(0.1)
			await tree.process_frame
			await tree.process_frame
			check.call(not area or not area.visible, "Nach dem Kampf keine Gefahrenmarkierung")
		check.call(Pilgrim.visit(run, Descent.HOME) and scene.in_village() and scene.village.visible,
			"Rückkehr mit funktionierender Dorfansicht")
		var path := "Mill/Stag" if mill else "Churchyard/Owl"
		var visitor := scene.village.get_node_or_null(path) as Node3D
		check.call(visitor and visitor.is_visible_in_tree(), "Befreiter Hüter am Ufer nach " + place)
		if visitor:
			var before: float = visitor.get("_time")
			await tree.process_frame
			await tree.process_frame
			check.call(visitor.get("_time") > before, "Der Hüter bewegt sich friedlich")
			scene.journey = scene.store.read()
			scene._begin()
			check.call(scene.village.get_node(path) == visitor and visitor.is_visible_in_tree(),
				"Beim Laden keine doppelten Tiere")
			scene.game.hero_pos = district
			scene._target = district
			scene._town_step(Pilgrim.STEP)
			var story := scene.menu.accessibility_description
			check.call(scene.menu.visible and story.contains("Moorhirsch" if mill else "Eisuhu"),
				"Das Viertel erinnert sich an die Rettung")
			scene.menu.close()
			scene.journey = Duel.Journey.new(42)
			scene._begin()
			check.call(not visitor.is_visible_in_tree(), "Eine neue Reise beginnt unbeeinflusst")
	scene.free()
	await tree.process_frame


func _water(ground: Node3D, room: Room, value: int, mill: bool, check: Callable) -> void:
	var rocks := ground.get_node_or_null("Reef") as MultiMeshInstance3D
	var water := ground.get_node("Water") as MeshInstance3D
	check.call(rocks and rocks.multimesh.mesh == preload("res://art/outcrop.gd").mesh()
		and is_equal_approx(rocks.material_override.get_shader_parameter("tide"), water.position.y),
		"Die Felskante hat dieselbe Wasserhöhe wie der Raum")
	var batch := ground.get_node_or_null("Water/Lilies" if mill else "Water/Floes") as MultiMeshInstance3D
	check.call(batch and batch.multimesh.instance_count >= 24,
		"Seerosen und Eisschollen als Instanzen auf dem Wasser")
	if not batch:
		return
	var afloat := true
	var inside := false
	var outside := false
	# Der Headless-Renderer gibt für jede Instanz die Identität zurück.
	var parts := preload("res://art/waterline.gd").layout(room, value)
	check.call(parts.transforms.size() == batch.multimesh.instance_count, "Vollständiger Instanzsatz")
	for placement in parts.transforms:
		var point := Vector2(placement.origin.x, placement.origin.z)
		afloat = afloat and not room.walkable(point)
		if room.bounds.has_point(point):
			inside = true
			afloat = afloat and room.hall.gaps.any(func(gap: Rect2): return gap.has_point(point))
		else:
			outside = true
	check.call(afloat and inside and outside, "Nur in den Wasserlöchern und vor dem Ufer")
	check.call(batch.multimesh.mesh.get_surface_count() == 1, "Ein gemeinsames Netz für alle Gruppen")
