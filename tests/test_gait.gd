extends RefCounted

const Figure = preload("res://art/figure.gd")
const Encounter = preload("res://game/encounter.gd")
const Loot = preload("res://game/loot.gd")
const DT := 1.0 / 60.0


class Probe extends "res://art/gait.gd":
	var bends := 0

	func _bend(f, i: int, ankle: Vector3, hips: Vector3) -> void:
		bends += 1
		super._bend(f, i, ankle, hips)


func run(check: Callable) -> void:
	_rest(check)
	_idle(check)
	var tree: SceneTree = Engine.get_main_loop()
	for kind: String in ["hero", "warden", "archer", "lancer", "stalker", "boss",
			"skeleton_sword", "skeleton_axe", "skeleton_pike", "gnome", "troll", "vampire"]:
		var figure := Figure.new(kind != "hero", kind)
		tree.root.add_child(figure)
		var speed: float = Encounter.HERO_SPEED if kind == "hero" else Encounter.Enemy.SPEED[kind]
		_motion(figure, speed * DT, check)
		if kind == "hero":
			_weapon_styles(figure, check)
			_distance(figure, check)
			_running_attack(figure, check)
			_restart(figure, check)
			for id: String in ["dirk", "maul"]:
				figure.reset()
				figure.equip(id, "")
				_motion(figure, speed * DT, check)
			figure.equip("", "")
		else:
			_transfer(figure, kind, check)
		if kind in ["hero", "warden", "troll"]:
			_balance(figure, speed * DT, check)
			_turn(figure, speed * DT, check)
		figure.free()


func _rest(check: Callable) -> void:
	var hero := Figure.new(false)
	var gait := Probe.new()
	hero._gait = gait
	hero.pose(DT, false, -1.0, -1.0, false)
	var chest := hero._chest.transform
	hero.pose(DT, false, -1.0, -1.0, false)
	check.call(gait.bends == 2 and chest != hero._chest.transform,
		"Die Atmung läuft weiter, ohne die ruhenden Knie erneut zu berechnen")
	hero.equip("maul", "")
	hero.pose(DT, false, -1.0, -1.0, false)
	check.call(gait.bends == 4, "Ein Wechsel zum Zweihänder verbreitert sofort den Stand")
	gait.reset()
	hero.pose(DT, false, -1.0, -1.0, false)
	hero.pose(DT, true, -1.0, -1.0, false)
	check.call(gait.bends == 8, "Neustart und erster Schritt berechnen die Beine wieder")
	hero.free()


func _idle(check: Callable) -> void:
	var hero := Figure.new(false)
	var troll := Figure.new(true, "troll")
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(hero)
	var feet := [hero._feet[0].global_transform, hero._feet[1].global_transform]
	var glance := 0.0
	var difference := 0.0
	var still := true
	var previous := hero._wardrobe.neck.rotation.y
	var jump := 0.0
	for tick in 360:
		hero.pose(DT, false, -1.0, -1.0, false)
		troll.pose(DT, false, -1.0, -1.0, false)
		difference = maxf(difference, absf(hero._chest.rotation.x - troll._chest.rotation.x))
		var yaw := hero._wardrobe.neck.rotation.y
		glance = maxf(glance, absf(yaw))
		jump = maxf(jump, absf(yaw - previous))
		previous = yaw
		for i in 2:
			still = still and hero._feet[i].global_transform == feet[i]
	check.call(still and glance > 0.12 and jump < 0.04, "Der Pilger schaut sich ohne Ruck und mit festem Stand um")
	check.call(difference > 0.04, "Der Steintroll atmet in einem eigenen Rhythmus")
	var rest := hero._wardrobe.neck.transform
	hero.reset()
	hero.pose(6.0, false, -1.0, -1.0, false)
	check.call(rest.is_equal_approx(hero._wardrobe.neck.transform),
		"Die Ruhebewegung ist nach einem Neustart auch bei anderer Bildrate reproduzierbar")
	hero.free()
	troll.free()


func _balance(f: Figure, distance: float, check: Callable) -> void:
	f.reset()
	f.position = Vector3.ZERO
	var loaded := [0, 0]
	var compensates := true
	for tick in 120:
		f.position.z -= distance
		f.pose(DT, true, -1.0, -1.0, false, distance)
		for i in 2:
			var side := signf(f._legs[i].position.x)
			if f._feet[i].global_position.y > 0.071 * f.scale.y or f._hips.position.x * side < 0.035:
				continue
			loaded[i] += 1
			var roll := f._hips.rotation.z
			var shoulders := (f._hips.basis * f._chest.basis).get_euler().z
			compensates = compensates and roll * side > 0.025 and absf(shoulders) < absf(roll)
	check.call(loaded.min() >= 10 and compensates,
		f.kind + " belastet abwechselnd beide Standbeine und gleicht mit den Schultern aus")
	f.pose(0.2, false, -1.0, -1.0, false)
	check.call(f._hips.basis.is_equal_approx(Basis.IDENTITY), f.kind + " richtet das Becken beim Bremsen auf")


func _sole(foot: Node3D) -> PackedVector3Array:
	if foot is MeshInstance3D:
		return foot.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var vertices := PackedVector3Array()
	for bone: MeshInstance3D in foot.get_children():
		var points: PackedVector3Array = bone.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		vertices.append_array(bone.transform * points)
	return vertices


func _clearance(foot: Transform3D, sole: PackedVector3Array) -> float:
	var bottom := INF
	for point in sole:
		bottom = minf(bottom, (foot * point).y)
	return bottom


func _motion(f: Figure, distance: float, check: Callable) -> void:
	var label := f.weapon_id if f.weapon_id else f.kind
	var soles := [_sole(f._feet[0]), _sole(f._feet[1])]
	var previous := [Transform3D.IDENTITY, Transform3D.IDENTITY]
	var planted := [false, false]
	var contacts := [0, 0]
	var lowest := INF
	var drift := 0.0
	var knees_forward := true
	var flex := 0.0
	# Vier Sekunden Geradeauslauf wie im Duell, danach auslaufen und ausholen.
	for tick in 252:
		var moving := tick < 240
		var travel := distance if moving else 0.0
		f.position.z -= travel
		f.pose(DT, moving, -1.0, -1.0, false, travel)
		for i in 2:
			var current := f._feet[i].global_transform
			var high := f._boots[i].global_position - f._legs[i].global_position
			var low := current.origin - f._boots[i].global_position
			knees_forward = knees_forward and high.cross(low).x < 0
			flex = maxf(flex, high.angle_to(low))
			var bottom := _clearance(current, soles[i])
			lowest = minf(lowest, bottom)
			if moving and bottom <= 0.003 and planted[i]:
				contacts[i] += 1
				# Absatz und Spitze müssen während derselben Stützphase am Ort bleiben.
				for edge in [Vector3(0, -0.068, 0.06), Vector3(0, -0.068, -0.258)]:
					drift = maxf(drift, (current * edge).distance_to(previous[i] * edge))
			planted[i] = bottom <= 0.003
			previous[i] = current
	check.call(knees_forward and flex > 0.9, label + " beugt die Knie immer nach vorn")
	check.call(lowest >= -0.001 and planted[0] and planted[1], label + " hält mit beiden Sohlen am Boden")
	check.call(contacts.min() >= 30 and drift < 0.005, "%s hält den Standfuß fest (%.4f m)" % [label, drift])
	_attack(f, label, previous, check)


func _turn(f: Figure, distance: float, check: Callable) -> void:
	var soles := [_sole(f._feet[0]), _sole(f._feet[1])]
	for short_step in [false, true]:
		f.reset()
		f.position = Vector3.ZERO
		f.rotation = Vector3.ZERO
		var planted := [false, false]
		var drift := 0.0
		var contacts := 0
		for tick in 60:
			var moving: bool = not short_step or tick <= 33
			var direction := Vector3.FORWARD if tick < 33 else Vector3.BACK
			var before := [f._feet[0].global_transform, f._feet[1].global_transform]
			f.position += direction * distance if moving else Vector3.ZERO
			f.face(direction if moving else Vector3.ZERO, DT)
			f.pose(DT, moving, -1.0, -1.0, false, distance if moving else 0.0)
			for i in 2:
				var foot := f._feet[i].global_transform
				var bottom := _clearance(foot, soles[i])
				if tick >= 33 and planted[i] and bottom <= 0.003:
					contacts += 1
					var toe := Vector3(0, -0.068, -0.258)
					drift = maxf(drift, (before[i] * toe).distance_to(foot * toe))
				planted[i] = bottom <= 0.003
		check.call(contacts > 0 and drift < 0.005 and f.basis.z.normalized().dot(Vector3.FORWARD) > 0.999,
			"%s setzt nach der Wende%s sicher auf (%.3f m)" % [
				f.kind, " mit nur einem Schritt" if short_step else "", drift])


func _attack(f: Figure, label: String, previous: Array, check: Callable) -> void:
	var planted_attack := true
	for tick in 61:
		f.pose(DT, false, tick / 60.0, -1.0, false, 0.0)
		for i in 2:
			planted_attack = planted_attack and f._feet[i].global_transform.is_equal_approx(previous[i])
		if tick == 36:
			check.call(f._hips.position.z > 0.05, label + " holt über dem hinteren Fuß aus")
	check.call(planted_attack and f._hips.position.z < -0.02, label + " verlagert Gewicht ohne Fußgleiten")


func _weapon_styles(f: Figure, check: Callable) -> void:
	var contact := {}
	for id: String in Loot.STRIKES:
		f.equip(id, "")
		contact[id] = _transfer(f, id, check)
	check.call(contact.pike.y < contact.maul.y and contact.pike.z < contact.maul.z,
		"Der Stoß mit der Pike führt tiefer und weiter nach vorn als der Hammerschlag")
	check.call(contact.dirk.y > contact.bronze.y and contact.dirk.z > contact.bronze.z,
		"Der kurze Dolchhieb braucht weniger Körpereinsatz als der Schwertschlag")
	check.call(contact.maul.y < contact.mallet.y,
		"Der beidhändige Hammerschlag belastet das Standbein stärker als der Schlägel")
	f.equip("", "")


func _transfer(f: Figure, label: String, check: Callable) -> Vector3:
	f.reset()
	f.position = Vector3.ZERO
	f.pose(0.0, false, -1.0, -1.0, false)
	var guard := f._hips.position
	var feet := [f._feet[0].global_transform, f._feet[1].global_transform]
	var planted := true
	var bend := [0.0, 0.0]
	var sudden := 0.0
	var contact := Vector3.ZERO
	var compression := 0.0
	for tick in 201:
		var phase := tick * 0.01
		f.pose(0.0, false, phase if tick <= 100 else -1.0, phase - 1.0 if tick > 100 else -1.0, false)
		for i in 2:
			var ankle := f._feet[i].global_transform
			planted = planted and ankle.is_equal_approx(feet[i])
			var knee := f._boots[i].global_position
			var angle := (knee - f._legs[i].global_position).angle_to(ankle.origin - knee)
			if tick > 0:
				sudden = maxf(sudden, absf(angle - bend[i]))
			bend[i] = angle
		if tick == 100:
			contact = f._hips.position
		elif tick > 100:
			compression = maxf(compression, contact.y - f._hips.position.y)
	check.call(-contact.z >= 0.05 and -contact.z <= 0.1 and compression > 0.008,
		label + " fängt die Vorwärtsbewegung nach dem Treffer im Knie ab")
	check.call(planted and sudden < 0.06 and f._hips.position.is_equal_approx(guard),
		label + " kehrt ohne Kniesprung und ohne verrutschte Sohlen zurück")
	return contact


func _running_attack(f: Figure, check: Callable) -> void:
	# Nach acht Lauftakten ist das vordere Bein noch weit vom Standpunkt entfernt.
	f.reset()
	f.equip("dirk", "")
	for tick in 8:
		f.pose(DT, true, -1.0, -1.0, false, Encounter.HERO_SPEED * DT)
	var hero := Encounter.Fighter.new(Encounter.Fighter.HERO)
	var target := Encounter.Fighter.new(Encounter.Fighter.WARDEN)
	hero.set_attack(10, Loot.STRIKES["dirk"])
	hero.begin_attack()
	var before := Vector3.ZERO
	while hero.phase == Encounter.Fighter.Phase.WINDUP:
		before = f._feet[0].global_position
		hero.advance_attack(DT, target, true)
		var preparing := hero.phase == Encounter.Fighter.Phase.WINDUP
		f.pose(DT, false, hero.progress() if preparing else -1.0,
			-1.0 if preparing else hero.progress(), false, 0.0)
	var jump := before.distance_to(f._feet[0].global_position)
	check.call(jump < 0.04, "Beim Dolchtreffer aus dem Lauf setzt der Fuß weich auf (%.3f m)" % jump)


func _distance(f: Figure, check: Callable) -> void:
	f.reset()
	f.position = Vector3.ZERO
	f.pose(0.13, true, -1.0, -1.0, false, 0.61)
	var ankle := f._feet[0].global_transform
	f.reset()
	for tick in 12:
		f.pose(0.022, true, -1.0, -1.0, false, 0.61 / 12)
	check.call(f._feet[0].global_transform.is_equal_approx(ankle),
		"Die zurückgelegte Strecke bestimmt den Schritt unabhängig von Tempo und Bildrate")
	var length := Encounter.HERO_SPEED * PI / f._stance.cadence
	f.reset()
	f.pose(0.18, true, -1.0, -1.0, false, 0.75 * length)
	var opposite := f._feet[1].global_position.z < f._feet[0].global_position.z
	var grip := f._weapon.global_position.z
	f.pose(0.24, true, -1.0, -1.0, false, length)
	check.call(opposite and f._feet[1].global_position.z > f._feet[0].global_position.z
		and f._weapon.global_position.z > grip + 0.15,
		"Waffenhand und gegenüberliegendes Bein schwingen gemeinsam vor")


func _restart(f: Figure, check: Callable) -> void:
	f.reset()
	f.equip("dirk", "")
	var distance := Encounter.HERO_SPEED * DT
	for tick in 8:
		f.pose(DT, true, -1.0, -1.0, false, distance)
	for tick in 9:
		f.pose(DT, false, -1.0, -1.0, false, 0.0)
	var foot := f._feet[0].global_position
	var braking := f._gait.drive
	f.pose(DT, true, -1.0, -1.0, false, distance)
	var jump := foot.distance_to(f._feet[0].global_position)
	check.call(jump < 0.12 and absf(f._gait.drive - braking) < 0.25,
		"Neuer Laufbefehl beim Bremsen übernimmt Fußstellung und Vorlage (%.3f m)" % jump)
	for tick in 6:
		f.pose(DT, true, -1.0, -1.0, false, distance)
	check.call(f._gait.drive == 1.0, "Nach dem Antritt läuft der Pilger wieder im vollen Schritt")
	f.reset()
	check.call(f._gait.drive == 0.0, "Raumwechsel beendet die Laufbewegung")
