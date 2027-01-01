extends RefCounted

const Figure = preload("res://art/figure.gd")
const Loot = preload("res://game/loot.gd")
const Fighter = preload("res://game/fighter.gd")
const Enemy = preload("res://game/enemy.gd")


func run(check: Callable) -> void:
	var silhouettes: Array[Vector3] = []
	for kind: String in ["hero"] + Enemy.STATS.keys():
		var figure := Figure.new(kind != "hero") if kind in ["hero", "warden"] else Figure.new(true, kind)
		var tree: SceneTree = Engine.get_main_loop()
		tree.root.add_child(figure)
		var bounds := _bounds(figure)
		if kind == "boss":
			check.call(bounds.end.y > 2.8 and bounds.size.x > 2.2, "Die Krone überragt den Glockenhüter")
		if kind == "gnome":
			check.call(bounds.end.y < 1.5, "Der Gnom bleibt auch mit Zipfelmütze klein")
		if kind == "troll":
			check.call(bounds.end.y > 2.5, "Der Troll überragt die Wachen")
		check.call(figure.kind == kind and absf(bounds.end.y - figure.height) < 0.25,
			"%s hat eine zur Figur passende Zielhöhe" % kind)
		check.call(absf(bounds.position.y) < 0.15, "%s steht auf dem Boden" % kind)
		var size := bounds.size.snapped(Vector3.ONE * 0.1)
		check.call(size not in silhouettes, "%s hat eine eigene Silhouette" % kind)
		silhouettes.append(size)
		_animation(figure, check)
		figure.free()
	_equipment(check)
	_sword_hands(check)
	_skeletons(check)
	_club(check)
	_footfalls(check)
	_flash(check)
	_hunt(check)


func _hunt(check: Callable) -> void:
	var dog := Figure.new(true, "hound")
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(dog)
	check.call(dog._feet.size() == 4, "Vier Pfoten mit getrennten Gelenken")
	if dog._feet.size() == 4:
		var airborne := false
		var contacts := 0
		var error := 0.0
		var floor := INF
		var previous: Array[Vector3] = []
		for tick in 160:
			var travel := 0.036 if tick < 120 else 0.0
			dog.pose(1.0 / 120.0, travel > 0.0, -1.0, -1.0, false, travel)
			var lifted := 0
			for i in 4:
				var foot := dog._feet[i] as MeshInstance3D
				var pad := foot.global_transform * (Vector3.UP * foot.mesh.get_aabb().position.y)
				floor = minf(floor, pad.y)
				if pad.y > 0.005:
					lifted += 1
				if tick == 0:
					previous.append(pad)
				if tick > 24 and tick < 120 and pad.y < 0.0001 and previous[i].y < 0.0001:
					contacts += 1
					error = maxf(error, absf(pad.z - previous[i].z - travel))
				previous[i] = pad
			airborne = airborne or lifted == 4
		check.call(contacts > 40 and error < 0.003, "Die belastete Pfote bleibt trotz Laufbewegung am Ort")
		check.call(airborne and floor >= -0.001, "Flugphase ohne Versinken der Pfoten beim Bremsen")
		for pad in previous:
			check.call(absf(pad.y) < 0.001, "Nach dem Anlauf stehen die Ballen auf dem Boden")
	dog.pose(0.0, false, 0.8, -1.0, false)
	var warning := dog._jaw.rotation.x
	dog.pose(0.0, false, 1.0, -1.0, false)
	check.call(warning < -0.7 and absf(dog._jaw.rotation.x) < 0.01,
		"Beim ersten Trefferbild sind die geöffneten Kiefer wieder geschlossen")
	var snout := dog._head.global_transform * Vector3(0, -0.009, -0.51)
	check.call(absf(-snout.z - Enemy.STATS.hound.reach) < 0.12, "Der Hetzer erreicht die Warnkante beim Biss")
	dog.free()


func _flash(check: Callable) -> void:
	var foe := Figure.new(true, "skeleton_sword", true)
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(foe)
	# Der Kontrollwert bleibt nur stehen, wenn kein neuer Shaderwert geschrieben wird.
	foe._material.set_shader_parameter("flash", 0.125)
	foe.pose(0.01, true, -1.0, -1.0, false)
	check.call(foe._material.get_shader_parameter("flash") == 0.125,
		"Beim Gehen ohne Treffer bleibt das Material unangetastet")
	foe.hit()
	foe.pose(0.1, false, -1.0, -1.0, false)
	check.call(foe._material.get_shader_parameter("flash") == 0.25, "Der Trefferblitz klingt quadratisch ab")
	foe.bright = false
	foe.pose(0.0, false, -1.0, -1.0, false)
	check.call(foe._material.get_shader_parameter("flash") == 0.0, "Die Dämpfung beendet den Blitz sofort")
	var actor := Fighter.new(Fighter.WARDEN)
	foe.trace(0.0, actor, false)
	check.call(foe.trail.material_override.albedo_color.a < 1, "Die neue Hiebspur beginnt gedämpft")
	foe.bright = true
	foe.trace(0.0, actor, false)
	check.call(foe.trail.material_override.albedo_color == Color.WHITE, "Die Hiebspur bekommt ihre Helligkeit zurück")
	foe.hit()
	foe.pose(0.05, false, -1.0, -1.0, true)
	foe.reset()
	foe.pose(0.0, false, -1.0, -1.0, false)
	check.call(foe._material.get_shader_parameter("flash") == 0.0,
		"Ein wieder zusammengesetztes Skelett übernimmt keinen Trefferblitz des Zerfalls")
	foe.free()


func _skeletons(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var lengths := {"greatsword": 1.42, "pike": 2.30, "longbow": 1.72}
	var ids := {"skeleton_sword": "greatsword", "skeleton_pike": "pike", "skeleton_axe": "longbow"}
	for kind in ids:
		var foe := Figure.new(true, kind)
		tree.root.add_child(foe)
		var armed: bool = foe._weapon != null and foe.weapon_id == ids[kind]
		check.call(armed, "Passende Skelettwaffe für " + kind)
		if armed:
			var size := foe._weapon.mesh.get_aabb().size
			var length := size.y if foe.weapon_id == "longbow" else size.z
			check.call(absf(length - lengths[foe.weapon_id]) < 0.005, "Modelllänge in Metern für " + kind)
			_skeleton_grip(foe, check)
			if foe.weapon_id == "longbow":
				_longbow(foe, check)
			else:
				foe.pose(0.0, false, 1.0, -1.0, false)
				var tip := 0.0
				for point in foe._weapon.mesh.get_faces():
					tip = maxf(tip, -(foe._weapon.global_transform * point).z)
				check.call(absf(tip - Enemy.STATS[kind].reach) < 0.10,
					"Waffenspitze trifft die Warnkante für %s (%.3f m)" % [kind, tip])
		foe.free()


func _skeleton_grip(foe: Figure, check: Callable) -> void:
	var error := 0.0
	var rigid := true
	var clearance := INF
	for tick in 201:
		var phase := tick * 0.01
		foe.pose(0.016, false, phase if tick <= 100 else -1, phase - 1 if tick > 100 else -1, false)
		var frame := foe._weapon.global_transform
		rigid = rigid and frame.basis.get_scale().is_equal_approx(Vector3.ONE)
		if foe.weapon_id == "pike":
			# Der hintere Schaft muss neben dem Waffenarm vorbeilaufen.
			var elbow := foe._forearms[1].global_position
			for joint in [foe._off_arm, foe.anatomy.hands[1]]:
				var pair := Geometry3D.get_closest_points_between_segments(elbow, joint.global_position,
					frame.origin, frame * (Vector3.BACK * 0.63))
				clearance = minf(clearance, pair[0].distance_to(pair[1]))
		for side in ["_L", "_R"]:
			if side == "_R" and foe.weapon_id == "longbow":
				continue
			var hand: Node3D = foe.anatomy.bones["Capitate" + side].get_parent()
			var grip := hand.global_transform * Vector3(-0.008 if side == "_L" else 0.008, -0.064, -0.04)
			var spacing := 0.0
			if side == "_L":
				spacing = {"longbow": 0.0, "pike": 0.36, "greatsword": 0.145}[foe.weapon_id]
			error = maxf(error, grip.distance_to(frame * (Vector3.FORWARD * spacing)))
	check.call(rigid and error < 0.002, "Fester Griff ohne Größenwechsel für %s (%.4f m)" % [foe.kind, error])
	if foe.weapon_id == "pike":
		check.call(clearance > 0.04, "Speerschaft bleibt neben dem Arm (%.3f m)" % clearance)


func _longbow(foe: Figure, check: Callable) -> void:
	foe.pose(0, false, 0.78, -1, false)
	var hand: Node3D = foe.anatomy.bones.Capitate_R.get_parent()
	var draw := hand.global_transform * Vector3(0.008, -0.064, -0.04)
	check.call(foe._arrow.visible and draw.distance_to(foe._arrow.global_position) < 0.002
		and foe._weapon.get_blend_shape_value(0) > 0.99
		and foe._arrow.global_basis.z.dot(Vector3.BACK) > 0.999,
		"Die Zughand führt den Pfeil am voll gespannten Langbogen")
	foe.target_distance = 3.75
	foe.pose(0, false, 0.88, -1, false)
	var released := hand.global_transform * Vector3(0.008, -0.064, -0.04)
	check.call(foe._arrow.visible and released.distance_to(draw) < 0.08
		and released.distance_to(foe._arrow.global_position) > 0.45,
		"Beim Lösen bleibt die Zughand an der Wange")
	foe.pose(0, false, 0.999, -1, false)
	var tip := foe._arrow.global_transform * (Vector3.FORWARD * 0.822)
	check.call(foe._arrow.visible and absf(-tip.z - foe.target_distance) < 0.01,
		"Die Pfeilspitze erreicht das Ziel zum Trefferzeitpunkt")
	foe.pose(0, false, 1.0, -1, false)
	check.call(not foe._arrow.visible and foe._weapon.get_blend_shape_value(0) < 0.01,
		"Beim Einschlag ist der Pfeil fort und die Sehne entspannt")
	foe.pose(0, false, 0.78, -1, false)
	foe.interrupt()
	foe.pose(0.1, false, -1, 0.1, false)
	check.call(not foe._arrow.visible, "Kein Schuss nach einem Bannschlag")


func _club(check: Callable) -> void:
	var troll := Figure.new(true, "troll")
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(troll)
	var clear := true
	var grip := true
	for tick in 121:
		var phase := tick / 60.0
		troll.pose(1.0 / 60, false, phase if tick <= 60 else -1, phase - 1 if tick > 60 else -1, false)
		var face := troll._head.global_transform * Vector3(0, 0.15, -0.062)
		var club := troll._weapon.global_transform
		var nearest := Geometry3D.get_closest_point_to_segment(face,
			club * (Vector3.BACK * 0.22), club * (Vector3.FORWARD * 1.28))
		clear = clear and nearest.distance_to(face) > 0.4
		grip = grip and _grips(troll, true)
	check.call(clear and grip, "Beide Hände führen die Keule am Kopf des Trolls vorbei")
	troll.free()


func _equipment(check: Callable) -> void:
	var hero := Figure.new(false)
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(hero)
	var original := _pose(hero)
	var parts := original.size()
	var weapons := [hero._weapon.mesh.get_faces()]
	var armors := []
	for id: String in Loot.TEMPLATES:
		match Loot.TEMPLATES[id].slot:
			Loot.WEAPON:
				hero.equip(id, "")
				var shape := hero._weapon.mesh.get_faces()
				check.call(not shape.is_empty() and shape not in weapons, "Eigene Waffe für " + id)
				weapons.append(shape)
				_contact(hero, id, check)
			Loot.ARMOR:
				hero.equip("", id)
				if id in Figure.Armor.SHIELDS or id in Figure.Armor.CLOAKS:
					check.call(hero._worn.name == id.capitalize() and hero._worn.layers == Figure.SHADOW_LAYER,
						"Blender-Teil samt Schattenschicht für " + id)
				var shape := hero._worn.mesh.get_faces()
				check.call(not shape.is_empty() and shape not in armors, "Eigenes Rüstungsteil für " + id)
				armors.append(shape)
				check.call(hero._hood.visible == (id not in ["cap", "helm", "mask"])
					and hero._cloak.visible == (id not in ["shawl", "cape", "shroud"]),
					"Kapuze und Mantel weichen dem Ersatz " + id)
	for id: String in Loot.STRIKES:
		var two := id in ["maul", "greataxe", "greatsword", "pike", "fork", "halberd",
			"diamondaxe", "greenaxe", "ruyi", "balmung", "gaebolg", "parashu", "trident",
			"gram", "pelias", "trishula", "heracles", "gungnir", "excalibur"]
		hero.equip(id, "")
		hero.pose(0.0, false, 0.6, -1.0, false)
		var raised := hero._weapon.global_transform
		for armor: String in Loot.TEMPLATES:
			if Loot.TEMPLATES[armor].slot == Loot.ARMOR:
				hero.equip(id, armor)
				check.call(hero._worn.is_visible_in_tree() and hero._weapon.global_transform == raised,
					"Anlegen von %s erhält das Ausholen mit %s" % [armor, id])
		hero.equip(id, "tower")
		var shield := hero._worn
		hero.equip(id, "tower")
		check.call(hero._worn == shield and (shield.position.z > 0) == two,
			"Turmschild bleibt für %s am richtigen Platz" % id)
		for stage: float in [0.0, 0.25, 0.55, 0.8, 1.0]:
			hero.pose(0.0, false, stage, -1.0, false)
			check.call(_grips(hero, two), "Hände beim Ausholen mit %s bei %.2f" % [id, stage])
			hero.pose(0.0, false, -1.0, stage, false)
			check.call(_grips(hero, two), "Hände beim Ausschwingen mit %s bei %.2f" % [id, stage])
		hero.pose(0.6, false, -1.0, -1.0, true)
		check.call(_bounds(hero).end.y < hero.height * 0.7, "Auch mit %s fällt der Pilger" % id)
		hero.reset()
	hero.equip("", "")
	hero.pose(0, false, -1, -1, false)
	check.call(hero._weapon.mesh.get_faces() == weapons[0] and hero._worn == null
		and _pose(hero) == original and hero.find_children("*", "MeshInstance3D", true, false).size() == parts,
		"Nach allen Wechseln bleibt allein die Grundausstattung")
	hero.free()


func _sword_hands(check: Callable) -> void:
	var hero := Figure.new(false)
	var rear := hero._chest.get_node_or_null("RightFist") as MeshInstance3D
	var front := hero._chest.get_node_or_null("LeftFist") as MeshInstance3D
	check.call(rear != null and front != null, "Die Panzerhandschuhe haben eigene Handgelenke")
	if rear and front:
		var relaxed := front.mesh
		for id in ["", "bronze", "greatsword"]:
			hero.equip(id, "")
			check.call((front.mesh != relaxed) == hero._stance.two_handed,
				"Die freie Hand greift nur beim Zweihänder um den Schaft")
			var held := true
			var clearance := INF
			for village in [true, false]:
				hero.reset(village)
				for tick in 210:
					var phase := (tick - 150) / 30.0
					if village:
						phase = -1.0
					hero.pose(1.0 / 60.0, tick >= 60 and tick < 132,
						phase if phase <= 1 else -1.0, phase - 1.0, false)
					var sword := hero._weapon.transform
					held = held and _holds(rear, sword, -1.0)
					if hero._stance.two_handed:
						held = held and _holds(front, sword.translated_local(
							Vector3.FORWARD * hero._stance.forward_grip), 1.0)
					elif village:
						var pommel := sword * (Vector3.BACK * 0.135)
						var wrist := hero._forearms[0].transform * (Vector3.FORWARD * 0.8)
						var near := Geometry3D.get_closest_point_to_segment(pommel, wrist, hero._forearms[0].position)
						clearance = minf(clearance, near.distance_to(pommel))
			var label: String = id if id else "Startklinge"
			check.call(held, "Finger und Daumen umschließen den Griff von " + label + " bis zum Treffer")
			if not hero._stance.two_handed:
				check.call(clearance > 0.11, label + " hält den Knauf beim Tragen vom Unterarm frei")
			_guard_grip(hero, rear, label, check)
		_carry(hero, front, check)
		check.call(front.mesh == relaxed, "Nach dem Zweihänder lockert sich die freie Hand wieder")
	hero.free()


func _carry(hero: Figure, free_hand: Node3D, check: Callable) -> void:
	hero.equip("bronze", "", "long")
	hero.reset(true)
	var tip := Vector3.BACK * hero._weapon.mesh.get_aabb().position.z
	var clearance := INF
	for tick in 240:
		hero.pose(1.0 / 60.0, tick < 180, -1.0, -1.0, false)
		var sword := hero._hips.transform * hero._chest.transform * hero._weapon.transform
		clearance = minf(clearance, (sword * tip).y)
	check.call(clearance > 0.02, "Auch mit langem Griff bleibt die Spitze über dem Dorfplatz (%.3f m)" % clearance)
	check.call(free_hand.position.y < 0.0, "Im Dorf ruht die freie Hand unterhalb des Gürtels")


func _guard_grip(hero: Figure, rear: Node3D, label: String, check: Callable) -> void:
	hero.reset()
	hero.pose(0.0, false, -1.0, -1.0, false)
	var last := rear.quaternion
	var turn := 0.0
	var clearance := INF
	for tick in 12:
		hero.guard = move_toward(hero.guard, 1.0 if tick < 6 else 0.0, 14.0 / 60.0)
		hero.pose(1.0 / 60.0, false, -1.0, -1.0, false)
		var pommel := hero._weapon.transform * (Vector3.BACK * 0.135)
		var arm := hero._forearms[0].transform
		var near := Geometry3D.get_closest_point_to_segment(pommel, arm * (Vector3.FORWARD * 0.8), arm.origin)
		clearance = minf(clearance, near.distance_to(pommel))
		turn = maxf(turn, last.angle_to(rear.quaternion))
		last = rear.quaternion
	check.call(clearance > 0.095 and turn < 0.8,
		"%s führt den Knauf am Ärmel vorbei in die Deckung (%.3f m, %.1f°)" % [label, clearance, rad_to_deg(turn)])


func _holds(fist: Node3D, grip: Transform3D, side: float) -> bool:
	# Die vier Finger liegen entlang der lokalen X-Achse, der Daumen zur Parierstange.
	return fist.position.distance_to(grip.origin) < 0.001 and fist.basis.x.dot(grip.basis.z) * side > 0.999 \
		and fist.basis.get_scale().is_equal_approx(Vector3.ONE)


func _footfalls(check: Callable) -> void:
	var hero := Figure.new(false)
	var steps := []
	hero.footfall.connect(func():
		steps.append(minf(absf(hero._legs[0].rotation.x), absf(hero._legs[1].rotation.x))))
	for id: String in ["dirk", "maul"]:
		hero.reset()
		hero.equip(id, "")
		steps.clear()
		for tick in 120:
			hero.pose(1.0 / 60, true, -1, -1, false)
		hero.pose(0.5, false, -1, -1, false)
		var expected := 9 if id == "dirk" else 7
		check.call(steps.size() == expected and steps.all(func(angle): return absf(angle) < 0.21),
			"Schrittgeräusche mit %s folgen dem auftretenden Bein und enden beim Anhalten" % id)
	hero.free()


func _grips(hero: Figure, two: bool) -> bool:
	var hand := hero._forearms[0].transform * Vector3.FORWARD
	var other := hero._forearms[1].transform * Vector3.FORWARD
	if not hand.is_equal_approx(hero._weapon.position):
		return false
	if not two:
		return other.is_equal_approx(hero._worn.position)
	var local := hero._weapon.transform.affine_inverse() * other
	return absf(local.x) < 0.001 and absf(local.y) < 0.001 and local.z < -0.25 and local.z > -0.5


func _contact(hero: Figure, id: String, check: Callable) -> void:
	var fighter := Fighter.new(Fighter.HERO)
	var target := Fighter.new(Fighter.WARDEN)
	fighter.set_attack(20, Loot.STRIKES[id])
	fighter.begin_attack()
	fighter.advance(fighter.windup * 0.9, target, fighter.reach, true)
	hero.pose(0, false, fighter.progress(), -1, false)
	var approach := hero._weapon.global_transform
	hero.pose(0, false, 1, -1, false)
	var impact := hero._weapon.global_transform
	fighter.advance(fighter.windup * 0.1, target, fighter.reach, true)
	hero.pose(0, false, -1, fighter.progress(), false)
	check.call(target.hp == target.max_hp - 20 and approach != impact
		and impact.is_equal_approx(hero._weapon.global_transform),
		"Kontaktpose und Schaden fallen bei %s zusammen" % id)
	var tip := 0.0
	for vertex: Vector3 in hero._weapon.mesh.get_faces():
		tip = maxf(tip, -(impact * vertex).z)
	check.call(absf(tip - fighter.reach) < 0.22, "Sichtbare Reichweite für %s bei %.2f m" % [id, tip])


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
