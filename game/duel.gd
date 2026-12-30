extends Node3D

const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Figure = preload("res://art/figure.gd")
const CAMERA_OFFSET := Vector3(12, 14, 12)
const VIEW_SIZE := Vector2(18.56, 11.6)

var game := Encounter.new()
var hero := Figure.new(false)
var warden := Figure.new(true)
@onready var camera: Camera3D = $Camera
@onready var halo := _mark(0.58, Color("7dfbead9"))
@onready var goal := _mark(0.32, Color("ffedac"))
@onready var threat := _mark(game.warden.reach, Color("ff5424"))


func _ready() -> void:
	get_window().min_size = Vector2i(720, 480)
	hero.name = "Hero"
	warden.name = "Warden"
	add_child(hero)
	add_child(warden)
	$HUD.restart.connect(_restart)
	get_viewport().size_changed.connect(_resize)
	_resize()
	_restart()


func _resize() -> void:
	var viewport := get_viewport().get_visible_rect().size
	camera.size = maxf(VIEW_SIZE.y, VIEW_SIZE.x / viewport.aspect())


func _restart() -> void:
	game = Encounter.new()
	hero.reset()
	warden.reset()
	hero.position = _world(game.hero_pos)
	warden.position = _world(game.warden_pos)
	hero.look_at(warden.position)
	warden.look_at(hero.position)
	$HUD.reset(game, camera)
	_update_view(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if game.finished():
		if event is InputEventKey and event.pressed and event.keycode == KEY_R:
			_restart()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _targets_warden(event.position):
			game.attack()
		else:
			var ray := camera.project_ray_origin(event.position)
			var point: Vector3 = Plane(Vector3.UP).intersects_ray(ray,
				camera.project_ray_normal(event.position))
			if not game.move_to(Vector2(point.x, point.z)):
				$HUD.reject(event.position)


func _targets_warden(cursor: Vector2) -> bool:
	var feet := camera.unproject_position(warden.position)
	var head := camera.unproject_position(warden.position + Vector3.UP * 2.25)
	var nearest := Geometry2D.get_closest_point_to_segment(cursor, head, feet)
	return cursor.distance_to(nearest) < feet.distance_to(head) * 0.35


func _physics_process(delta: float) -> void:
	var hp := game.hero.hp
	var enemy_hp := game.warden.hp
	game.advance(delta)
	if hp != game.hero.hp:
		hero.hit()
	if enemy_hp != game.warden.hp:
		warden.hit()
	_update_view(delta)


func _update_view(delta: float) -> void:
	_pose(hero, game.hero, game.hero_pos, game.warden_pos, delta)
	_pose(warden, game.warden, game.warden_pos, game.hero_pos, delta)
	var focus := hero.position * 0.55 + Vector3.UP * 0.5
	camera.position = focus + CAMERA_OFFSET
	camera.look_at(focus)
	_update_marks()
	var points: Array[Vector3] = [hero.position, warden.position]
	if goal.visible:
		points.append(goal.position)
	$Crypt.reveal(points, CAMERA_OFFSET)
	$HUD.queue_redraw()
	var hover := not game.finished() and _targets_warden(get_viewport().get_mouse_position())
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover else Input.CURSOR_ARROW)


func _pose(figure: Figure, actor: Fighter, point: Vector2, rival: Vector2, delta: float) -> void:
	var previous := figure.position
	figure.position = _world(point)
	var direction := figure.position - previous
	var walking := not direction.is_zero_approx()
	var preparing := actor.phase == Fighter.Phase.WINDUP
	if preparing:
		direction = _world(rival - point)
	if not direction.is_zero_approx():
		figure.look_at(figure.position + direction)
	figure.pose(delta, walking, actor.progress() if preparing else -1.0,
		actor.progress() if actor.phase == Fighter.Phase.RECOVERY else -1.0, actor.hp == 0)


func _world(point: Vector2) -> Vector3:
	return Vector3(point.x, 0, point.y)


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
	var lift := Vector3.UP * 0.02
	halo.position = hero.position + lift
	halo.visible = not game.finished()
	goal.visible = not game.finished() and not game.route.is_empty()
	if goal.visible:
		goal.position = _world(game.route[-1]) + lift
	threat.visible = not game.finished() and game.warden.phase == Fighter.Phase.WINDUP
	if threat.visible:
		threat.position = warden.position + lift
		threat.mesh.material.set_shader_parameter("charge", game.warden.progress())
