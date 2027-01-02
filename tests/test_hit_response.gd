extends RefCounted

const Duel = preload("res://game/duel.gd")
const Figure = preload("res://art/figure.gd")
const Effects = preload("res://art/battle_effects.gd")
const Spray = preload("res://art/hit_particles.gd")
const DT := 1.0 / 60.0


func run(check: Callable) -> void:
	for kind in ["hero"] + Figure.Enemy.STATS.keys():
		_sway(kind, check)
	_footwork(check)
	_storm(check)
	await _duel(check)


func _sway(kind: String, check: Callable) -> void:
	var f := Figure.new(kind != "hero", kind)
	f.bright = false
	f.pose(0.3, false, -1, -1, false)
	var rest := f._hips.transform * f._chest.transform
	f.reset()
	f.hit(Vector3.BACK, &"heavy")
	f.pose(0.3, false, -1, -1, false)
	var bent := f._hips.transform * f._chest.transform
	check.call(bent.origin.distance_to(rest.origin) > 0.035 or bent.basis.y.distance_to(rest.basis.y) > 0.06,
		"%s fängt das Gewicht noch nach dem kurzen Rückstoß ab" % kind)
	f.pose(1.0, false, -1, -1, false)
	check.call(not f._response.active and f._response.shift == Vector3.ZERO
		and f._response.turn == Vector3.ZERO, "%s findet ins Gleichgewicht zurück" % kind)
	f.hit(Vector3.LEFT)
	f.pose(DT, true, 0.4, -1, false)
	f.reset()
	f.pose(0.3, false, -1, -1, false)
	check.call(rest.is_equal_approx(f._hips.transform * f._chest.transform),
		"%s übernimmt kein Wanken in den nächsten Raum" % kind)
	f.free()


func _footwork(check: Callable) -> void:
	var f := Figure.new(true, "skeleton_sword", true)
	f.hit(Vector3.BACK)
	f.pose(0.1, false, -1, -1, false)
	check.call(f._gait._resting and f._response.turn.x > 0.12,
		"Die Truppwache reagiert beim leichten Treffer mit ruhenden Beinen")
	f.hit(Vector3.BACK, &"heavy")
	f.pose(0.16, false, -1, -1, false)
	check.call(not f._gait._resting and f._response.step.y > 0.08,
		"Beim schweren Treffer macht auch die Truppwache einen Schritt")
	f.free()


func _storm(check: Callable) -> void:
	var fx := Effects.new()
	var spray := fx._impacts
	var count := fx.get_child_count()
	fx.impact("hero", Vector3.ZERO, Vector3.RIGHT, false)
	for i in 200:
		fx.impact("skeleton_sword", Vector3.RIGHT * i, Vector3.BACK, false)
	fx.advance(DT)
	var batch := spray.multimesh
	check.call(batch.visible_instance_count == batch.instance_count and batch.instance_count <= 64
		and fx.get_child_count() == count and fx.active.is_empty() and batch.mesh.get_surface_count() == 1,
		"200 Einschläge teilen ein festes Kontingent ohne zusätzliche Knoten oder CPU-Funken")
	fx.advance(1.2)
	check.call(spray._hero_slot == 0 and batch.visible_instance_count == 1,
		"Nach dem Zerfall der Splitter bleibt der frühere Spielertreffer sichtbar")
	fx.advance(0.6)
	check.call(batch.visible_instance_count == 0 and not spray.visible,
		"Nach dem Ausklingen bleibt keine Zeichenarbeit")
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		fx.impact(kind, Vector3.ZERO, Vector3.LEFT, true)
		check.call(Spray.medium(kind) == Spray.Medium.BONE and fx.marks.is_empty(),
			"%s verliert auch beim Tod nur Knochensplitter" % kind)
	for kind in ["hero", "hound", "troll", "vampire"]:
		check.call(Spray.medium(kind) == Spray.Medium.BLOOD, "%s blutet" % kind)
	check.call(Spray.medium("bell_golem") == Spray.Medium.METAL
		and Spray.medium("root_elder") == Spray.Medium.WOOD, "Metall und Holz splittern ohne Blut")
	fx.reset()
	check.call(batch.visible_instance_count == 0, "Raumwechsel entfernt auch laufende Flugbahnen")
	fx.free()


func _duel(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-hits-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	scene.journey.depart()
	scene._begin()
	var game := scene.game
	game.hero_pos = Vector2(-4, 2)
	game.setup(["hound", "skeleton_sword"], Vector2.ZERO, [Vector2(-5, 2), Vector2(-3, 2)])
	scene._spawn()
	var foe := game.enemies[1]
	foe.begin_attack(game.hero_pos, game.hero_pos, game.room)
	foe.fighter.advance_attack(foe.fighter.windup - DT * 0.5, null, false)
	scene._physics_process(DT)
	check.call(game.hero.hp < game.hero.max_hp and scene.hero._impulse.x < -0.25,
		"Der tatsächliche Angreifer bestimmt Richtung und Stärke, auch neben dem gewählten Ziel")
	# Direkter Schaden wie in der Schachtprüfung, ohne Eintrag in der Waffenliste.
	foe.fighter.take_damage(1)
	foe.fighter.take_damage(1)
	scene._physics_process(DT)
	check.call(scene._figures[1]._recoil > 0.8, "Auch direkter Schaden erreicht die Figur")
	var spray := scene.bursts._impacts
	check.call(spray.multimesh.visible_instance_count == 2, "Ein Ausstoß je getroffener Figur und Takt")
	var age := spray._clock
	scene._open_pause()
	scene._physics_process(2.0)
	check.call(spray._clock == age, "Die Pause hält auch die Flugbahnen an")
	scene.pause_menu.close()
	foe.fighter.health_floor = foe.fighter.hp
	foe.fighter.take_damage(5)
	scene._hit(1, &"hit", false)
	check.call(spray.multimesh.visible_instance_count == 2, "Kein Bluten oder Splittern ohne Schaden")
	scene.queue_free()
	await tree.process_frame
