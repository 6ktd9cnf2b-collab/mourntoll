extends MeshInstance3D

const FADE := 0.145
const SPARK_TIME := 0.28
const STEEL := Color(0.26, 1.24, 1.46)
const EMBER := Color(1.46, 0.43, 0.13)
const GOLD := Color(1.8, 1.28, 0.43)

class Sample:
	var tip: Vector3
	var heel: Vector3
	var age := 0.0

var _points: Array[Sample] = []
var _ribbon := ImmediateMesh.new()
var _spark := SPARK_TIME
var _contact: Vector3
var _target: Vector3
var _tint: Color


func _init() -> void:
	# Die letzten Spitzenpositionen bleiben beim Weiterdrehen im Raum stehen.
	top_level = true
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	mesh = _ribbon
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.vertex_color_use_as_albedo = true
	material_override = light
	hide()


func reset() -> void:
	_points.clear()
	_spark = SPARK_TIME
	_ribbon.clear_surfaces()
	hide()


func clash(origin: Vector3, rival: Vector3) -> void:
	reset()
	_contact = origin.move_toward(rival, 0.59) + Vector3.UP * 1.36
	_target = rival + Vector3.UP * 1.32
	_spark = 0.0


func sample(weapon: MeshInstance3D, friendly: bool, counter: bool) -> void:
	var point := Sample.new()
	var length := -weapon.mesh.get_aabb().position.z
	point.tip = weapon.to_global(Vector3.FORWARD * length)
	point.heel = weapon.to_global(Vector3.FORWARD * maxf(0.12, length * 0.44))
	_tint = GOLD if counter else STEEL if friendly else EMBER
	_points.append(point)


func advance(delta: float, reflection: float) -> void:
	if not visible and _points.is_empty() and _spark >= SPARK_TIME and reflection < 0:
		return
	for point in _points:
		point.age += delta
	while not _points.is_empty() and _points[0].age >= FADE:
		_points.pop_front()
	_spark += delta
	_ribbon.clear_surfaces()
	if _points.size() >= 2:
		_strip(0.0, 0.94, 0.0, 0.53)
		_strip(0.94, 1.0, 1.0, 0.85)
	if _spark < SPARK_TIME:
		_sparks(_spark / SPARK_TIME)
	if reflection >= 0.0:
		var tip := _contact.lerp(_target, reflection)
		_streak(tip.move_toward(_contact, 0.92), tip, 0.045, 1.0)
	visible = _ribbon.get_surface_count() > 0


func _strip(inner: float, outer: float, low: float, high: float) -> void:
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in _points:
		var energy := 1.0 - point.age / FADE
		_vertex(point.heel.lerp(point.tip, inner), _tint, energy * low)
		_vertex(point.heel.lerp(point.tip, outer), _tint, energy * high)
	_ribbon.surface_end()


func _sparks(t: float) -> void:
	for i in 12:
		var ray := Vector3.RIGHT.rotated(Vector3.BACK, i * TAU / 12.0)
		ray = ray.rotated(Vector3.UP, 0.78 + 0.65 * sin(7.0 * i))
		var tip := _contact + ray * (0.32 + t * (0.5 + 0.38 * sin(i * 5.0))) + Vector3.DOWN * t * t * 0.44
		_streak(tip - ray * 0.38 * (1.0 - t), tip, 0.031, 1.0 - t)


func _streak(start: Vector3, tip: Vector3, width: float, energy: float) -> void:
	var side := (tip - start).cross(Vector3(1, 0.82, 1)).normalized() * width
	var center := start.lerp(tip, 0.75)
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	_vertex(start, GOLD, 0.0)
	_vertex(center + side, GOLD, energy)
	_vertex(center - side, GOLD, energy)
	_vertex(tip, Color.WHITE, energy)
	_ribbon.surface_end()


func _vertex(point: Vector3, tint: Color, alpha: float) -> void:
	_ribbon.surface_set_color(Color(tint, alpha))
	_ribbon.surface_add_vertex(point)
