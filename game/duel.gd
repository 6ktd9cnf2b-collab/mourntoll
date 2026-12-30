extends Node3D

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Figure = preload("res://art/figure.gd")
const InventoryPanel = preload("res://art/inventory_panel.gd")
const Loot = preload("res://game/loot.gd")
const Soundscape = preload("res://audio/soundscape.gd")
const CAMERA_OFFSET := Vector3(12, 14, 12)
const VIEW_SIZE := Vector2(18.56, 11.6)
const DEFAULT_SEED := 1873

var descent: Descent
var game: Encounter:
	get: return descent.game
var hero := Figure.new(false)
var warden := Figure.new(true)
var sound := Soundscape.new()
var panel := InventoryPanel.new()
var _step := 0.0
var _fall := 0.0
var _follow_weight := 0.55
@onready var camera: Camera3D = $Camera
@onready var halo := _mark(0.58, Color("7dfbead9"))
@onready var goal := _mark(0.32, Color("ffedac"))
@onready var threat := _mark(Fighter.WARDEN.reach, Color("ff5424"))


func _ready() -> void:
	get_window().min_size = Vector2i(720, 480)
	hero.name = "Hero"
	warden.name = "Warden"
	add_child(hero)
	add_child(warden)
	add_child(sound)
	$HUD.add_child(panel)
	$HUD.restart.connect(_restart)
	$HUD.bag_requested.connect(_toggle_bag)
	$HUD.sound_requested.connect(_toggle_sound)
	sound.bell.connect($HUD.ring)
	panel.visibility_changed.connect(func(): sound.set_process(not panel.visible))
	panel.changed.connect(func(): descent.apply_gear())
	panel.dropped.connect(func(item: Loot): descent.drop(item))
	get_viewport().size_changed.connect(_resize)
	var value := DEFAULT_SEED
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			value = Dungeon.parse_seed(arg.trim_prefix("--seed="))
	_start(Descent.new(DEFAULT_SEED if value < 0 else value))
	if value < 0:
		$HUD.notice("Ungültiger Seed. Verwende %d." % DEFAULT_SEED)


func _resize() -> void:
	var viewport := get_viewport().get_visible_rect().size
	camera.size = maxf(VIEW_SIZE.y, VIEW_SIZE.x / viewport.aspect())


func _restart() -> void:
	_start(descent.next_descent() if descent.returned else descent.retry())


func _start(run: Descent) -> void:
	descent = run
	descent.entered.connect(_enter_room)
	descent.ground_changed.connect(_refresh_loot)
	descent.picked_up.connect(_inspect)
	descent.bag_full.connect(func(): $HUD.notice("Tasche voll. Der Fund bleibt liegen."))
	descent.ended.connect(_end_run)
	_enter_room()
	if descent.plan.fallback:
		$HUD.notice("Ersatzplan für Seed %d" % descent.plan.seed_value)


func _enter_room() -> void:
	var index := descent.current
	var plan := descent.plan
	$Crypt.build(game.room, plan.seed_value + index, plan.stairs(index), index == Dungeon.EXIT)
	_step = 0
	_fall = 0
	_follow_weight = 0.55 if descent.guarded() else 0.28
	hero.reset()
	warden.reset()
	warden.visible = descent.guarded()
	hero.position = _world(game.hero_pos)
	warden.position = _world(game.warden_pos)
	if warden.visible:
		hero.look_at(warden.position)
		warden.look_at(hero.position)
	else:
		hero.look_at(Vector3.ZERO)
	_refresh_loot()
	$HUD.reset(descent, camera)
	sound.enter_room(descent.threshold(descent.forward()))
	sound.listen(game.hero_pos)
	_resize()
	_update_view(0.0)


func _end_run() -> void:
	if descent.returned:
		sound.stop()
	else:
		sound.defeat(game.hero_pos)


func _refresh_loot() -> void:
	$Crypt.set_loot(PackedVector2Array(descent.ground().values()))


func _inspect(item: Loot) -> void:
	sound.play(&"loot", game.hero_pos)
	panel.open(descent.inventory, item)


func _toggle_bag() -> void:
	if panel.visible:
		panel.close()
	elif not descent.finished():
		panel.open(descent.inventory)


func _toggle_sound() -> void:
	sound.muted = not sound.muted
	$HUD.set_muted(sound.muted)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_I or (panel.visible and event.keycode == KEY_ESCAPE):
		_toggle_bag()
	elif event.keycode == KEY_M:
		_toggle_sound()
	elif event.keycode == KEY_R and descent.finished():
		_restart()
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if descent.finished() or panel.visible:
		return
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var cursor: Vector2 = event.position
	var target: Variant = $HUD.target_at(cursor)
	if _targets_warden(cursor):
		descent.attack()
	elif target is Loot:
		descent.collect(target)
	elif target is int:
		if not descent.travel(target):
			$HUD.notice("Besiege zuerst den Glockenhüter.")
	else:
		var ray := camera.project_ray_origin(cursor)
		var point: Vector3 = Plane(Vector3.UP).intersects_ray(ray, camera.project_ray_normal(cursor))
		if not descent.move_to(Vector2(point.x, point.z)):
			$HUD.reject(cursor)


func _targets_warden(cursor: Vector2) -> bool:
	if not descent.guarded():
		return false
	var feet := camera.unproject_position(warden.position)
	var head := camera.unproject_position(warden.position + Vector3.UP * 2.25)
	var nearest := Geometry2D.get_closest_point_to_segment(cursor, head, feet)
	return cursor.distance_to(nearest) < feet.distance_to(head) * 0.35


func _physics_process(delta: float) -> void:
	if panel.visible:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	var room := game.room
	var hp := game.hero.hp
	var enemy_hp := game.warden.hp
	var preparing := game.warden.phase == Fighter.Phase.WINDUP
	var swinging := game.hero.phase == Fighter.Phase.WINDUP
	var previous := game.hero_pos
	descent.advance(delta)
	if room != game.room:
		return
	sound.listen(game.hero_pos)
	_step += previous.distance_to(game.hero_pos)
	if _step > 1.15:
		sound.play(&"step", game.hero_pos)
		_step = 0.0
	if not preparing and game.warden.phase == Fighter.Phase.WINDUP:
		sound.play(&"warn", game.warden_pos)
	if not swinging and game.hero.phase == Fighter.Phase.WINDUP:
		sound.play(&"attack", game.hero_pos)
	if hp != game.hero.hp:
		hero.hit()
		if game.hero.hp > 0:
			sound.play(&"hit", game.hero_pos)
	if enemy_hp != game.warden.hp:
		warden.hit()
		sound.play(&"hit", game.warden_pos)
	if not descent.guarded() and warden.visible:
		_fall += delta
		warden.visible = _fall < 0.65
	_update_view(delta)


func _update_view(delta: float) -> void:
	_pose(hero, game.hero, game.hero_pos, game.warden_pos, delta)
	if warden.visible:
		_pose(warden, game.warden, game.warden_pos, game.hero_pos, delta)
	if not descent.guarded():
		_follow_weight = move_toward(_follow_weight, 0.28, delta * 0.6)
	var focus := hero.position * _follow_weight + Vector3.UP * 0.5
	camera.position = focus + CAMERA_OFFSET
	camera.look_at(focus)
	_update_marks()
	var points: Array[Vector3] = [hero.position]
	if warden.visible:
		points.append(warden.position)
	for point in descent.ground().values():
		points.append(_world(point))
	if goal.visible:
		points.append(goal.position)
	$Crypt.reveal(points, CAMERA_OFFSET)
	$HUD.queue_redraw()
	var mouse := get_viewport().get_mouse_position()
	var hover := _targets_warden(mouse) or $HUD.target_at(mouse) != null
	var hand := not descent.finished() and hover
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)


func _pose(figure: Figure, actor: Fighter, point: Vector2, rival: Vector2, delta: float) -> void:
	var previous := figure.position
	figure.position = _world(point)
	var direction := figure.position - previous
	direction.y = 0.0
	var walking := not direction.is_zero_approx()
	var preparing := actor.phase == Fighter.Phase.WINDUP
	if preparing:
		direction = Vector3(rival.x - point.x, 0, rival.y - point.y)
	if not direction.is_zero_approx():
		figure.look_at(figure.position + direction)
	figure.pose(delta, walking, actor.progress() if preparing else -1.0,
		actor.progress() if actor.phase == Fighter.Phase.RECOVERY else -1.0, actor.hp == 0)


func _world(point: Vector2) -> Vector3:
	return Vector3(point.x, $Crypt.floor_height(point), point.y)


func _mark(radius: float, color: Color) -> MeshInstance3D:
	var circle := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0 / 0.94
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/mark.gdshader")
	material.set_shader_parameter("ink", color)
	material.set_shader_parameter("width", 0.018 / radius)
	plane.material = material
	circle.mesh = plane
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(circle)
	return circle


func _update_marks() -> void:
	var lift := Vector3.UP * (0.12 if hero.position.y > 0 else 0.02)
	halo.position = hero.position + lift
	halo.visible = not descent.finished()
	goal.visible = not descent.finished() and not game.route.is_empty()
	if goal.visible:
		goal.position = _world(game.route[-1]) + Vector3.UP * 0.035
		if goal.position.y > 0.04:
			goal.position.y += 0.1
	threat.visible = not descent.finished() and game.warden.phase == Fighter.Phase.WINDUP
	if threat.visible:
		threat.position = warden.position + lift
		threat.mesh.material.set_shader_parameter("charge", game.warden.progress())
