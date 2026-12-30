extends RefCounted

const Figure = preload("res://art/figure.gd")
const Resident = preload("res://art/resident.gd")


func run(check: Callable) -> void:
	var hero := Figure.new(false)
	var face := hero._chest.get_node_or_null("Neck/PilgrimFace") as MeshInstance3D
	check.call(face != null, "Der Pilger trägt den modellierten Kopf am Halsgelenk")
	if face:
		_blink(hero, face, check)
		var rest := face.mesh.get_aabb()
		check.call(rest.size.y > 0.21 and rest.size.y < 0.32 and rest.position.z < -0.10,
			"Die Nase zeigt nach vorn, der Kopf behält seinen Maßstab")
		var neck := face.get_parent() as Node3D
		for i in 41:
			hero.pose(0.005, false, i / 40.0, -1.0, false)
			var gaze := hero._chest.basis * neck.basis * Vector3.FORWARD
			check.call(gaze.dot(Vector3.FORWARD) > 0.955, "Blick beim Angriff in Phase %d" % i)
		hero.equip("dirk", "helm")
		check.call(not face.visible and hero._worn.get_parent() == neck,
			"Der geschlossene Helm folgt dem Kopf und verdeckt den Bart")
		hero.equip("dirk", "plate")
		check.call(face.visible and not hero._chest.get_node("PilgrimBreast").visible,
			"Beim Rüstungswechsel kehrt das Gesicht zurück und die alte Brustplatte weicht")
		hero.equip("", "")
		check.call(hero._chest.get_node("PilgrimBreast").visible, "Der Grundpanzer kehrt zurück")
	hero.free()
	for kind: String in ["hero", "warden", "boss"]:
		_harness(kind, check)
	for kind in ["archer", "lancer", "stalker", "cantor"]:
		var foe := Figure.new(true, kind)
		check.call(foe._chest.has_node("Revenant"), "Schädelmaske für " + kind)
		foe.free()
	var portraits := []
	for role in Resident.Role.values():
		var person := Resident.new().model(role, Color.WHITE)
		var head := person.get_node_or_null("Neck") as Node3D
		check.call(head != null, "Eigener Kopf für Dorfrolle %d" % role)
		if head:
			var model := head.get_child(0) as MeshInstance3D
			check.call(model.mesh not in portraits and head.basis.z.z < -0.9
				and model.find_blend_shape_by_name("Blink") == 0,
				"Eigenes, dem Pilger zugewandtes Gesicht")
			portraits.append(model.mesh)
		person.free()


func _blink(hero: Figure, face: MeshInstance3D, check: Callable) -> void:
	var second := Figure.new(false)
	hero.pose(1.53, false, -1, -1, false)
	check.call(face.find_blend_shape_by_name("Blink") == 0 and face.get_blend_shape_value(0) > 0.98
		and is_zero_approx(second._wardrobe.face.get_blend_shape_value(0)),
		"Die Lider schließen sich unabhängig von anderen Instanzen")
	hero.equip("", "mask")
	var mask := hero._worn.mesh.get_aabb()
	check.call(not face.visible and mask.position.y < 0.02 and mask.end.z > 0.09,
		"Die Totenmaske schließt den Hinterkopf bis zum Kragen")
	hero.pose(0.2, false, -1, -1, false)
	hero.equip("", "cap")
	check.call(face.visible and hero._worn.get_parent() == face.get_parent(),
		"Die Eisenkappe sitzt über dem offenen Gesicht")
	check.call(is_zero_approx(face.get_blend_shape_value(0)), "Die Augen öffnen sich wieder")
	second.free()


func _mantle(actor: Figure, check: Callable) -> void:
	var cloak := actor._wardrobe.cloak
	var hem := PackedVector3Array()
	for point: Vector3 in cloak.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if point.y < -1:
			hem.append(point)
	var clearance := INF
	var billow := 0.0
	for tick in 120:
		var phase := (tick - 60) / 30.0
		actor.pose(1.0 / 60, tick < 60, phase if phase <= 1 else -1, phase - 1, false)
		billow = maxf(billow, cloak.get_blend_shape_value(0))
		# Die Ruheform ist der tiefste Saum. Der Fahrtwind hebt ihn an.
		var frame := actor._hips.transform * actor._chest.transform * cloak.transform
		for point in hem:
			clearance = minf(clearance, (frame * point).y)
	check.call(not hem.is_empty() and clearance > 0, "Freier Mantelsaum bei " + actor.kind)
	check.call(cloak.find_blend_shape_by_name("Billow") == 0 and billow > 0.53
		and cloak.get_blend_shape_value(0) < 0.12, "Mantel hebt und senkt sich bei " + actor.kind)


func _harness(kind: String, check: Callable) -> void:
	var actor := Figure.new(kind != "hero", kind)
	var role: String = {"hero": "Pilgrim", "warden": "Warden", "boss": "Sovereign"}[kind]
	var breast := actor._chest.get_node_or_null(role + "Breast") as MeshInstance3D
	check.call(breast != null, "Brustpanzer für " + kind)
	if breast:
		_mantle(actor, check)
		var surface := breast.mesh.surface_get_arrays(0)
		var finishes := {}
		for uv: Vector2 in surface[Mesh.ARRAY_TEX_UV]:
			finishes[Vector2i((uv * 100).round())] = true
		check.call(surface[Mesh.ARRAY_COLOR] != null and finishes.has(Vector2i(40, 56))
			and finishes.has(Vector2i(33, 65)), "Stahl und Messing überstehen den Import")
		for i in 31:
			actor.pose(0.01, false, i / 30.0, -1, false)
			for side: String in ["Right", "Left"]:
				var shell := actor._chest.get_node(role + side) as MeshInstance3D
				var arm := actor._weapon_arm if side == "Right" else actor._off_arm
				check.call(shell.position.is_equal_approx(arm.position)
					and shell.scale.is_equal_approx(Vector3.ONE),
					"Unverformte Schulterplatte %s %s in Pose %d" % [kind, side, i])
	actor.free()
