extends MeshInstance3D

const FADE := 0.145
const SPARK_TIME := 0.28
const STEEL := Color(0.26, 1.24, 1.46)
const EMBER := Color(1.46, 0.43, 0.13)
const GOLD := Color(1.8, 1.28, 0.43)
const COLORS := {"fire": Color(2.15, 0.36, 0.055), "frost": Color(0.38, 1.46, 1.95),
	"storm": Color(0.92, 0.68, 2.25), "steel": STEEL}

var element := "steel"
var rare := false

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


func imbue(id: String, enhanced: bool) -> void:
	rare = enhanced
	match id:
		"hatchet", "greataxe", "cleaver", "bronze": element = "fire"
		"dirk", "fork", "pike", "halberd": element = "frost"
		"mallet", "maul", "mace", "greatsword": element = "storm"
		_: element = "steel"


func sample(weapon: MeshInstance3D, friendly: bool, counter: bool) -> void:
	var point := Sample.new()
	var length := -weapon.mesh.get_aabb().position.z
	point.tip = weapon.to_global(Vector3.FORWARD * length)
	point.heel = weapon.to_global(Vector3.FORWARD * maxf(0.12, length * 0.44))
	_tint = GOLD if counter else COLORS[element] if friendly else EMBER
	_points.append(point)


func advance(delta: float, reflection: float) -> void:
	if not visible and _points.is_empty() and _spark >= SPARK_TIME and reflection < 0:
		return
	for point in _points:
		point.age += delta
	while not _points.is_empty() and _points[0].age >= _lifetime():
		_points.pop_front()
	_spark += delta
	_ribbon.clear_surfaces()
	if _points.size() >= 2:
		_strip(0.0, 0.94, 0.0, 0.78 if rare else 0.53)
		_strip(0.94, 1.0, 1.0, 0.85)
	var motes := _points.size() >= 2 and element != "steel"
	if motes or _spark < SPARK_TIME or reflection >= 0.0:
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		if motes:
			_motes()
		if _spark < SPARK_TIME:
			_sparks(_spark / SPARK_TIME)
		if reflection >= 0.0:
			var tip := _contact.lerp(_target, reflection)
			_streak(tip.move_toward(_contact, 0.92), tip, 0.045, 1.0)
		_ribbon.surface_end()
	visible = _ribbon.get_surface_count() > 0


func _lifetime() -> float:
	return FADE * (1.55 if rare else 1.0)


func _motes() -> void:
	# Die Teilchen folgen der gespeicherten Klingenbahn im Raum.
	for i in range(0, _points.size(), 1 if rare else 2):
		var point := _points[i]
		var t := point.age / _lifetime()
		var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
		var start := point.tip.lerp(point.heel, 0.25 + 0.22 * sin(7.0 * i))
		match element:
			"fire":
				var tip := start + Vector3.UP * (0.31 + 0.52 * t) + ray * 0.16
				_streak(start, tip, 0.145 * (1.0 - t), 0.84, _tint)
				_streak(tip, tip + Vector3.UP * 0.09, 0.018, 1.0 - t, _tint)
			"frost":
				var tip := start + ray * t * 0.58 - Vector3.UP * t * t * 0.35
				_streak(tip, tip + Vector3.UP * 0.31, 0.055, 1.0 - t, _tint)
				_streak(start, tip, 0.19, 0.16 * (1.0 - t), _tint)
			"storm":
				var bend := start + ray * 0.14
				_streak(point.heel, bend, 0.021, 1.0 - t, _tint)
				_streak(bend, point.tip, 0.024, 1.0 - t, _tint)


func _strip(inner: float, outer: float, low: float, high: float) -> void:
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in _points:
		var energy := 1.0 - point.age / _lifetime()
		_vertex(point.heel.lerp(point.tip, inner), _tint, energy * low)
		_vertex(point.heel.lerp(point.tip, outer), _tint, energy * high)
	_ribbon.surface_end()


func _sparks(t: float) -> void:
	for i in 12:
		var ray := Vector3.RIGHT.rotated(Vector3.BACK, i * TAU / 12.0)
		ray = ray.rotated(Vector3.UP, 0.78 + 0.65 * sin(7.0 * i))
		var tip := _contact + ray * (0.32 + t * (0.5 + 0.38 * sin(i * 5.0))) + Vector3.DOWN * t * t * 0.44
		_streak(tip - ray * 0.38 * (1.0 - t), tip, 0.031, 1.0 - t)


func _streak(start: Vector3, tip: Vector3, width: float, energy: float, tint := GOLD) -> void:
	var side := (tip - start).cross(Vector3(1, 0.82, 1)).normalized() * width
	var center := start.lerp(tip, 0.75)
	# Zwei getrennte Dreiecke verhindern Verbindungen zum nächsten Funken.
	_vertex(start, tint, 0.0)
	_vertex(center + side, tint, energy)
	_vertex(center - side, tint, energy)
	_vertex(center - side, tint, energy)
	_vertex(center + side, tint, energy)
	_vertex(tip, Color.WHITE, energy)


func _vertex(point: Vector3, tint: Color, alpha: float) -> void:
	_ribbon.surface_set_color(Color(tint, alpha))
	_ribbon.surface_add_vertex(point)
