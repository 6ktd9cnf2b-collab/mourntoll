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
	_skeletons(check)
	_club(check)
	_footfalls(check)


func _skeletons(check: Callable) -> void:
	var weapons := []
	var tree: SceneTree = Engine.get_main_loop()
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		var foe := Figure.new(true, kind)
		tree.root.add_child(foe)
		var shape := foe._weapon.mesh.get_faces()
		check.call(not shape.is_empty() and shape not in weapons, "Eigene Skelettwaffe für " + kind)
		weapons.append(shape)
		for phase in [0.0, 0.6, 1.0]:
			foe.pose(0.0, false, phase, -1.0, false)
			check.call(_grips(foe, kind != "skeleton_sword"), "Griff am Schaft oder Schild für " + kind)
		var tip := 0.0
		for vertex in shape:
			tip = maxf(tip, -(foe._weapon.global_transform * vertex).z)
		check.call(absf(tip - Enemy.STATS[kind].reach) < 0.22, "Sichtbare Waffenreichweite für " + kind)
		foe.free()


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
				var shape := hero._worn.mesh.get_faces()
				check.call(not shape.is_empty() and shape not in armors, "Eigenes Rüstungsteil für " + id)
				armors.append(shape)
				check.call(hero._hood.visible == (id not in ["cap", "helm", "mask"])
					and hero._cloak.visible == (id not in ["shawl", "cape", "shroud"]),
					"Kapuze und Mantel weichen dem Ersatz " + id)
	for id: String in Loot.STRIKES:
		var two := id in ["maul", "greataxe", "greatsword", "pike", "fork", "halberd"]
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
