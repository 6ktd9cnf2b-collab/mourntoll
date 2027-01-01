extends RefCounted

const Duel = preload("res://game/duel.gd")
const DT := 1.0 / 60.0


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-motion-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene._begin()
	await tree.physics_frame
	await tree.physics_frame
	check.call(tree.is_physics_interpolation_enabled() and Engine.physics_ticks_per_second == 60,
		"Zwischenbilder bei unverändertem 60-Hz-Kampftakt")
	check.call(scene.hero.is_physics_interpolated_and_enabled()
		and scene.camera.is_physics_interpolated_and_enabled(),
		"Figur und Kamera bewegen sich im selben Takt")
	check.call(not scene.village.is_physics_interpolated() and not scene.get_node("Crypt").is_physics_interpolated(),
		"Rad, Nebel und Glocke bleiben unabhängig animiert")
	# Der erste Positionsabruf richtet den Verlauf für Zwischenbilder ein.
	# Den Wechsel im Physiktakt auch bei mehr als 60 Bildern/s prüfen.
	await tree.process_frame
	scene.halo.get_global_transform_interpolated()
	await tree.physics_frame
	scene.set_physics_process(false)
	_corners(scene, check)
	_brake_in_turn(scene, check)
	_ruts(scene, check)
	scene.journey.explore("fen")
	scene._start()
	await tree.process_frame
	var ring := scene.halo.get_global_transform_interpolated().origin
	check.call(ring.distance_to(scene.halo.global_position) < 0.001,
		"Der Bodenring wechselt im ersten Bild mit zum neuen Eingang")
	scene.set_physics_process(true)
	for region in ["fen", "frost", ""]:
		scene.journey = scene.Journey.new(1873)
		if region.is_empty():
			scene.journey.depart()
		else:
			scene.journey.explore(region)
		scene._start()
		check.call(scene.camera.get_camera_transform().origin.is_equal_approx(scene.camera.global_position),
			"Beim Eintritt ist der neue Kameraausschnitt sofort aktiv")
		var scroll := InputEventMouseButton.new()
		scroll.pressed = true
		scroll.button_index = MOUSE_BUTTON_WHEEL_DOWN
		var before := scene.camera.get_camera_transform().origin
		scene._unhandled_input(scroll)
		check.call(not scene.camera.get_camera_transform().origin.is_equal_approx(before)
			and scene.camera.get_camera_transform().origin.is_equal_approx(scene.camera.global_position),
			"Das Mausrad stellt Position und Ausschnitt gemeinsam um")
		await tree.process_frame
		check.call(scene.warden.is_physics_interpolated_and_enabled(),
			"Neu eintreffende Wachen bewegen sich mit Zwischenbildern")
		for actor: Node3D in [scene.hero, scene.camera, scene.warden]:
			check.call(actor.get_global_transform_interpolated().origin.distance_to(actor.global_position) < 0.001,
				"Kein Bildsprung vom alten Standort bei der Ankunft in " + region)
	_change_target(scene, check)
	scene.free()


func _height_above_mud(foot: Vector3) -> float:
	return foot.y - Duel.Village.floor_height(Vector2(foot.x, foot.z))


func _ruts(scene: Duel, check: Callable) -> void:
	var hero := scene.hero
	hero.reset(true)
	var point := Duel.Village.START
	hero.position = scene._world(point)
	var contact := [false, false]
	var lowest := INF
	for tick in 72:
		point -= Duel.Village.Paths.FRONT * Duel.Encounter.HERO_SPEED * DT
		scene._pose(hero, scene.game.hero, point, Vector2.INF, DT)
		for i in 2:
			var foot := hero._feet[i].global_position
			var height := _height_above_mud(foot)
			lowest = minf(lowest, height)
			if absf(foot.y - hero.position.y - 0.07) > 0.012 and absf(height - 0.07) < 0.001:
				contact[i] = true
	check.call(contact[0] and contact[1] and lowest >= 0.069,
		"Beide Füße setzen auf unterschiedlicher Höhe am Rand der Fahrspuren auf")


func _corners(scene: Duel, check: Callable) -> void:
	scene.sound.muted = true
	var hero := scene.hero
	var step := Duel.Encounter.HERO_SPEED * DT
	for direction: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
		hero.reset(true)
		hero.transform = Transform3D.IDENTITY
		var point := Vector2.ZERO
		for i in 30:
			point += Vector2.UP * step
			scene._pose(hero, scene.game.hero, point, Vector2.INF, DT)
		var foot := hero._feet[0]
		var planted := foot.global_transform
		var turn := 0.0
		var contacts := 0
		var drift := 0.0
		var on_path := true
		for tick in 20:
			var before := hero.basis.z
			point += direction * step
			scene._pose(hero, scene.game.hero, point, Vector2.INF, DT)
			on_path = on_path and hero.position.is_equal_approx(scene._world(point))
			turn = maxf(turn, before.angle_to(hero.basis.z))
			if tick == 2 and direction == Vector2.RIGHT:
				var gaze := -hero._wardrobe.neck.global_basis.z
				check.call(gaze.x > -hero.basis.z.x + 0.08 and hero._cloak.rotation.y > 0.16,
					"Der Blick führt die Drehung an, der Mantel folgt dem Körper")
			if tick < 6 and _height_above_mud(foot.global_position) <= 0.071:
				contacts += 1
				for edge in [Vector3(0, -0.068, 0.06), Vector3(0, -0.068, -0.258)]:
					drift = maxf(drift, (planted * edge).distance_to(foot.to_global(edge)))
		var aim := Vector3(direction.x, 0, direction.y)
		check.call(on_path and turn < 0.32 and -hero.basis.z.dot(aim) > 0.999,
			"Der Pilger folgt sofort dem Weg und dreht über mehrere Bilder (%.1f°)" % rad_to_deg(turn))
		check.call(contacts > 0 and drift < 0.005,
			"Absatz und Spitze halten in der Kurve bis zum Abstoß (%.3f m)" % drift)

	# Ein kurzer Klick endet, bevor die Drehung abgeschlossen ist.
	var foe := scene.warden
	foe.reset()
	foe.rotation = Vector3.ZERO
	foe.position = Vector3.ZERO
	var actor := Duel.Fighter.new(Duel.Fighter.WARDEN)
	for tick in 24:
		scene._pose(foe, actor, Vector2.RIGHT * 0.04, Vector2.INF, DT)
		if tick == 0:
			check.call(foe.basis.z.angle_to(Vector3.BACK) < 0.32, "Auch die Wache dreht ohne Sprung")
	check.call(-foe.basis.z.normalized().dot(Vector3.RIGHT) > 0.999,
		"Nach einem kurzen Schritt richtet die Wache den Körper zu Ende aus")


func _brake_in_turn(scene: Duel, check: Callable) -> void:
	var hero := scene.hero
	var step := Duel.Encounter.HERO_SPEED * DT
	for strike in [false, true]:
		var drift := 0.0
		var jump := 0.0
		# Beide Standbeine und den Übergang in die Flugphase erfassen.
		for approach in [44, 56, 59]:
			var actor := Duel.Fighter.new(Duel.Fighter.HERO)
			hero.reset()
			hero.transform = Transform3D.IDENTITY
			var point := Vector2.ZERO
			for tick in approach + 4:
				point += (Vector2.UP if tick < approach else Vector2.DOWN) * step
				scene._pose(hero, actor, point, Vector2.INF, DT)
			if strike:
				actor.begin_attack()
				scene.game.attacking = true
			for tick in 18:
				var before := [hero._feet[0].global_position, hero._feet[1].global_position]
				actor.advance_attack(DT, scene.game.warden, false)
				scene._pose(hero, actor, point, point + Vector2.DOWN, DT)
				for i in 2:
					var foot := hero._feet[i].global_position
					var travel := foot.distance_to(before[i])
					jump = maxf(jump, travel)
					if _height_above_mud(foot) <= 0.071 and _height_above_mud(before[i]) <= 0.071:
						drift = maxf(drift, travel)
			scene.game.attacking = false
		var action := "Ausholen" if strike else "Anhalten"
		check.call(drift < 0.005 and jump < 0.26,
			"%s in der Kehre ohne Gleiten (%.3f m) und Fußsprung (%.3f m)" % [action, drift, jump])


func _change_target(scene: Duel, check: Callable) -> void:
	scene.set_physics_process(false)
	scene.sound.muted = true
	var game := scene.game
	game.hero_pos = Vector2(-4, 2)
	game.setup(["skeleton_sword", "skeleton_sword"], Vector2.ZERO,
		[game.hero_pos + Vector2.RIGHT, game.hero_pos + Vector2.LEFT])
	game.warden.hp = 1
	game.enemies[1].fighter.damage = 0
	var hero := scene.hero
	hero.position = scene._world(game.hero_pos)
	scene._spawn()
	scene._update_view(0.0)
	_waiting_guards(scene, check)
	var ready := hero._chest.transform * hero._weapon.transform
	game.attack()
	game.hold(Vector2.RIGHT)
	var turn := 0.0
	var connected := false
	var second := game.enemies[1]
	var hp := second.fighter.hp
	for tick in 90:
		var before := hero.basis.z
		var previous := hero._chest.transform * hero._weapon.transform
		var first := game.combo == 1
		scene._physics_process(1.0 / 60.0)
		turn = maxf(turn, before.angle_to(hero.basis.z))
		if first and game.combo == 2:
			var grip := hero._chest.transform * hero._weapon.transform
			connected = grip.origin.distance_to(ready.origin) > 0.12 and grip.origin.distance_to(previous.origin) < 0.1
		if second.fighter.hp < hp:
			break
	var aim := game.hero_pos.direction_to(second.pos)
	check.call(connected, "Nach dem ersten Treffer führt der Griff direkt zur Rückhand am nächsten Ziel")
	check.call(second.fighter.hp < hp and turn < 0.5 and -hero.basis.z.dot(Vector3(aim.x, 0, aim.y)) > 0.99,
		"Beim Zielwechsel dreht der Pilger stetig und trifft die Wache hinter sich")


func _waiting_guards(scene: Duel, check: Callable) -> void:
	var first := scene._figures[0]
	var other := scene._figures[1]
	var difference := 0.0
	for tick in 180:
		for figure in [first, other]:
			figure.pose(DT, false, -1.0, -1.0, false)
		difference = maxf(difference, absf(first._head.rotation.y - other._head.rotation.y))
	check.call(difference > 0.12, "Zwei Knochenwachen schauen sich zu unterschiedlichen Zeiten um")
	for figure in [first, other]:
		figure.pose(DT, false, 1.0, -1.0, false)
	check.call(first._head.transform.is_equal_approx(other._head.transform)
		and first._weapon.transform.is_equal_approx(other._weapon.transform),
		"Beim Treffer gilt für beide Wachen wieder dieselbe Kampfpose")
	for figure in [first, other]:
		figure.reset()
		figure.pose(0.0, false, -1.0, -1.0, false)
