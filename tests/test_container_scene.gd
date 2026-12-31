extends RefCounted

const Duel = preload("res://game/duel.gd")
const Checkpoint = Duel.Checkpoint
const Dungeon = Duel.Dungeon
const DT := 1.0 / 60.0


func run(check: Callable) -> void:
	_timing(check)
	var tree: SceneTree = Engine.get_main_loop()
	var scene: Duel = preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-containers-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	scene.sound.muted = true
	_town(scene, check)
	_vault(scene, check)
	_interruption(scene, check)
	_plate(scene, check)
	_mine(scene, check)
	scene.sound.stop()
	scene.queue_free()
	await tree.process_frame


func _timing(check: Callable) -> void:
	var game := Duel.Encounter.new()
	game.warden.hp = 0
	game.combo = 4
	var delta := game.hero.windup
	var end := game.hero_pos + Vector2.RIGHT * 0.9 * game.HERO_SPEED * delta
	game.route.append(end)
	game.container = end + Vector2.RIGHT
	var hits := []
	game.container_hit.connect(func(at): hits.append(at))
	game.advance(delta)
	check.call(hits.is_empty() and is_equal_approx(game.hero.progress(), 0.1) and not game.combo,
		"Nur die Restzeit nach dem Anlaufen zählt zur neuen Schlagpose")
	game.advance(0.91 * delta)
	check.call(hits == [end + Vector2.RIGHT], "Genau ein Schlag beim Kontakt")


func _point(scene: Duel, slot: int) -> Vector2:
	for point in scene.props.intact:
		if scene.props.intact[point].get_meta("slot", -1) == slot:
			return point
	return Vector2.INF


func _click(scene: Duel, at: Vector2) -> void:
	# Ohne gerendertes Zwischenbild darf die Kamera keine ältere Position interpolieren.
	scene._position_camera(true)
	var model := scene.props.intact[at]
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = scene.camera.unproject_position(model.global_transform * model.get_aabb().get_center())
	scene._unhandled_input(event)


func _smash(scene: Duel, at: Vector2, check: Callable) -> void:
	_click(scene, at)
	check.call(scene.props.intact.has(at), "Erst bei Kontakt bricht der Behälter")
	var swung := false
	for i in 420:
		scene._physics_process(DT)
		swung = swung or scene.game.hero.phase == Duel.Fighter.Phase.WINDUP
		if not scene.props.intact.has(at):
			break
	check.call(swung and not scene.props.intact.has(at) and not scene.props.flying.is_empty(),
		"Der Klick führt zum Behälter und der Hieb löst die Bruchstücke")


func _town(scene: Duel, check: Callable) -> void:
	scene.journey = Duel.Journey.new(13)
	scene._begin()
	check.call(scene.props.intact.size() == 4, "Vier anklickbare Fässer im Dorf")
	if scene.props.intact.size() != 4:
		return
	var before := scene.journey.inventory.gold
	_smash(scene, _point(scene, 1), check)
	check.call(scene.journey.inventory.gold > before and scene.journey.inventory.tonics().size() == 1,
		"Im Dorf landen Gold und Trank direkt in der Tasche")
	scene.journey = Checkpoint.decode(scene._safe)
	scene._begin()
	check.call(not _point(scene, 1).is_finite() and scene.props.intact.size() == 3,
		"Nach dem Laden bleiben nur unberührte Fässer")
	for slot in [2, 0, 3]:
		_smash(scene, _point(scene, slot), check)
	check.call(scene.props.intact.is_empty(), "Auch das Fass an der Schmiede ist erreichbar")


func _vault(scene: Duel, check: Callable) -> void:
	scene.journey = Duel.Journey.new(1873)
	scene.journey.depart()
	scene.descent.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
	scene._begin()
	var before := scene.journey.inventory.gold
	var at := _point(scene, 0)
	_click(scene, at)
	scene._physics_process(DT)
	scene.descent.move_to(scene.game.hero_pos)
	for i in 55:
		scene._physics_process(DT)
	check.call(scene.props.intact.has(at), "Ein neues Laufziel bricht den Hieb ab")
	_smash(scene, at, check)
	check.call(scene.journey.inventory.gold > before, "Gold aus dem Fass wird gutgeschrieben")
	var gold := scene.journey.inventory.gold
	_smash(scene, _point(scene, 1), check)
	_smash(scene, _point(scene, 4), check)
	var ground := scene.descent.ground()
	check.call(not ground.is_empty() and ground.keys().all(func(item): return item.id == "tonic"),
		"Ein Heiltrank liegt als anklickbarer Fund in der Gruft")
	var saved := Checkpoint.decode(scene._safe)
	check.call(saved and saved.run and saved.run.ground().size() == ground.size() and saved.inventory.gold >= gold,
		"Speichern erhält Tränke und Gold")
	if not saved or not saved.run:
		return
	scene.journey = saved
	scene._begin()
	check.call(not _point(scene, 0).is_finite() and not _point(scene, 1).is_finite()
		and not _point(scene, 4).is_finite(), "Fass und Kiste kehren beim Laden nicht zurück")


func _interruption(scene: Duel, check: Callable) -> void:
	scene.journey = Duel.Journey.new(1873)
	scene.journey.depart()
	scene.descent.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
	scene._begin()
	var at := _point(scene, 0)
	_click(scene, at)
	scene.props.strike(at, 0.1)
	check.call(scene.game.route.is_empty() and not scene.game.container.is_finite(),
		"Ein anderer Treffer zerstört das Ziel und beendet den Anlauf")
	var next := _point(scene, 1)
	scene._approach_container(next)
	for frame in 240:
		scene._physics_process(DT)
		if scene.game.hero.phase == Duel.Fighter.Phase.WINDUP:
			break
	check.call(scene.game.hero.phase == Duel.Fighter.Phase.WINDUP, "Der Schlag hat begonnen")
	scene.descent.prepare_portal()
	check.call(not scene.game.container.is_finite() and scene.game.hero.phase == Duel.Fighter.Phase.IDLE,
		"Beim Torbesuch bleibt kein halber Schlag vorgemerkt")
	var near := _point(scene, 4)
	var item := Duel.Loot.make("mana")
	scene.descent._place(item, near)
	check.call(scene.props.intact.has(near) and scene.descent.ground()[item].distance_to(near) >= 1.0,
		"Auch gewöhnliche Funde lassen das Fass intakt und anklickbar")


func _plate(scene: Duel, check: Callable) -> void:
	scene.journey = Duel.Journey.new(102)
	scene.journey.depart()
	scene._begin()
	var plate := scene.descent.inscription_point()
	check.call(scene.descent.guarded() and scene.descent.inscription().is_empty()
		and scene.props.intact.keys().all(func(at: Vector2): return at.distance_to(plate) >= 1.0),
		"Kein Fass verschwindet beim Erscheinen der Inschrift")
	check.call(scene.descent._drop_point(plate).distance_to(plate) >= Duel.Descent.DROP_SPACING,
		"Ein Heiltrank aus dem Kampf lässt den späteren Leseplatz frei")


func _mine(scene: Duel, check: Callable) -> void:
	scene.journey = Duel.Journey.new(1873)
	scene.journey.depart()
	scene.descent.depth = 1
	scene.descent.restore(Dungeon.ENTRY, [Dungeon.ENTRY], false, 100)
	scene._begin()
	var edge := _point(scene, 16)
	check.call(edge.is_finite(), "Salzstollen hat Randfässer")
	if edge.is_finite():
		_smash(scene, edge, check)
		check.call(scene.game.room.walkable(scene.game.hero_pos)
			and scene.descent.ground().values().all(scene.game.room.walkable),
			"Pilger und Beute bleiben auf der begehbaren Seite der Stollenwand")
