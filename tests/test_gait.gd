extends RefCounted

const Figure = preload("res://art/figure.gd")
const Encounter = preload("res://game/encounter.gd")
const Loot = preload("res://game/loot.gd")
const DT := 1.0 / 60.0


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	for kind: String in ["hero", "warden", "archer", "lancer", "stalker", "boss"]:
		var figure := Figure.new(kind != "hero", kind)
		tree.root.add_child(figure)
		var speed: float = Encounter.HERO_SPEED if kind == "hero" else Encounter.Enemy.SPEED[kind]
		_motion(figure, speed * DT, check)
		if kind == "hero":
			_distance(figure, check)
			_running_attack(figure, check)
			_restart(figure, check)
			for id: String in ["dirk", "maul"]:
				figure.reset()
				figure.equip(id, "")
				_motion(figure, speed * DT, check)
		figure.free()


func _motion(f: Figure, distance: float, check: Callable) -> void:
	var label := f.weapon_id if f.weapon_id else f.kind
	var vertices: PackedVector3Array = f._feet[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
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
			var bottom := INF
			for point in vertices:
				bottom = minf(bottom, (current * point).y)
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


func _attack(f: Figure, label: String, previous: Array, check: Callable) -> void:
	var planted_attack := true
	for tick in 61:
		f.pose(DT, false, tick / 60.0, -1.0, false, 0.0)
		for i in 2:
			planted_attack = planted_attack and f._feet[i].global_transform.is_equal_approx(previous[i])
		if tick == 36:
			check.call(f._hips.position.z > 0.05, label + " holt über dem hinteren Fuß aus")
	check.call(planted_attack and f._hips.position.z < -0.02, label + " verlagert Gewicht ohne Fußgleiten")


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
