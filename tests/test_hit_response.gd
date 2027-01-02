extends RefCounted

const Duel = preload("res://game/duel.gd")
const Figure = preload("res://art/figure.gd")
const Effects = preload("res://art/battle_effects.gd")
const DT := 1.0 / 60.0


func run(check: Callable) -> void:
	for kind in ["hero"] + Figure.Enemy.STATS.keys():
		_sway(kind, check)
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
	f.reset()
	f.pose(0.3, false, -1, -1, false)
	check.call(rest.is_equal_approx(f._hips.transform * f._chest.transform),
		"%s übernimmt kein Wanken in den nächsten Raum" % kind)
	f.free()


func _storm(check: Callable) -> void:
	var fx := Effects.new()
	var spray := fx.get_node_or_null("Impacts") as MultiMeshInstance3D
	check.call(spray != null, "Gemeinsame Trefferpartikel im Spiel")
	if spray:
		var count := fx.get_child_count()
		fx.impact("hero", Vector3.ZERO, Vector3.RIGHT, false)
		for i in 200:
			fx.impact("skeleton_sword", Vector3.RIGHT * i, Vector3.BACK, false)
		fx.advance(DT)
		var batch := spray.multimesh
		check.call(batch.visible_instance_count == batch.instance_count and batch.instance_count <= 64
			and fx.get_child_count() == count and fx.active.is_empty(),
			"200 Einschläge teilen ein festes Kontingent ohne zusätzliche Knoten oder CPU-Funken")
		check.call(spray.get("_hero_slot") >= 0, "Die Horde verdrängt den Spielertreffer nicht")
		fx.advance(2.0)
		check.call(batch.visible_instance_count == 0, "Nach dem Ausklingen bleibt keine Zeichenarbeit")
		for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
			check.call(spray.call("medium", kind) == 1, "%s verliert nur Knochensplitter" % kind)
		for kind in ["hero", "hound", "troll", "vampire"]:
			check.call(spray.call("medium", kind) == 0, "%s blutet" % kind)
		fx.impact("hero", Vector3.ZERO, Vector3.LEFT, true)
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
	var spray := scene.bursts.get_node_or_null("Impacts") as MultiMeshInstance3D
	if spray:
		check.call(spray.multimesh.visible_instance_count == 2, "Ein Ausstoß je getroffener Figur und Takt")
	scene.queue_free()
	await tree.process_frame
