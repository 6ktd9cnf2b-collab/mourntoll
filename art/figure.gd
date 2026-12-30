extends Node3D

const IVORY := Color("f7e6bd")
const SCARF := Color("258390")
const RUST := Color("ae3924")
const DARK := Color("211e29")
const STEEL := Color("495568")
const GOLD := Color("e6ad58")
const BRONZE := Color("b4743c")

var _warden: bool
var _armor: Color
var _trim: Color
var _material := StandardMaterial3D.new()
var _surface := SurfaceTool.new()
var _hips := Node3D.new()
var _chest: Node3D
var _cloak: Node3D
var _weapon_arm: Node3D
var _off_arm: Node3D
var _legs: Array[Node3D] = []
var _time := 0.0
var _recoil := 0.0
var _fall := 0.0


func _init(is_warden: bool) -> void:
	_warden = is_warden
	_armor = STEEL if _warden else IVORY
	_trim = BRONZE if _warden else GOLD
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.emission_enabled = true
	_material.emission = Color("ffac73")
	_material.emission_energy_multiplier = 0.0
	if _warden:
		scale = Vector3(1.38, 1.18, 1.26)
	add_child(_hips)
	for side: int in [-1, 1]:
		_legs.append(_joint(_hips, Vector3(0.14 * side, 0, 0.06 * side), _leg))
	_chest = _joint(_hips, Vector3.ZERO, _torso)
	_cloak = _joint(_chest, Vector3(0, 0.65, 0.18), _mantle)
	if _warden:
		_visor()
	_weapon_arm = _joint(_chest, Vector3(-0.34, 0.55, 0), _arm.bind(true))
	_off_arm = _joint(_chest, Vector3(0.34, 0.55, 0), _arm.bind(false))
	pose(0.0, false, -1.0, -1.0, false)


func hit() -> void:
	_recoil = 1.0


func reset() -> void:
	_time = 0.0
	_recoil = 0.0
	_fall = 0.0


func pose(delta: float, walking: bool, windup: float, recovery: float, dead: bool) -> void:
	_time += delta
	_recoil = move_toward(_recoil, 0.0, delta * 5.0)
	_fall = minf(_fall + delta * 2.4, 1.0) if dead else 0.0
	_material.emission_energy_multiplier = _recoil * _recoil
	var stride := sin(_time * (9.0 if _warden else 14.0)) if walking and not dead else 0.0
	_hips.position.y = 0.678 - absf(stride) * 0.035 - _fall * 0.38
	_hips.rotation.x = _fall * PI / 2.0
	_legs[0].rotation.x = stride * 0.65
	_legs[1].rotation.x = -stride * 0.65
	var swing := -0.08 - absf(stride) * 0.25 + sin(_time * 3.0) * 0.05
	_cloak.rotation.x = lerpf(swing, 0.24, _fall)

	# Der Hammer bleibt hoch, bis kurz vor dem Treffer das Gewicht nach vorn kippt.
	var strike := smoothstep(0.84 if _warden else 0.55, 1.0, windup)
	var lift := smoothstep(0.0, 0.64, windup) * (1.0 - strike)
	var fatigue := (1.0 - smoothstep(0.45, 1.0, recovery)) if recovery >= 0.0 else strike
	var lean := -0.08 + sin(_time * 2.5) * 0.024 + 0.25 * _recoil
	_chest.rotation.x = lerpf(lean + 0.12 * lift - 0.22 * fatigue, 0.0, _fall)
	_chest.rotation.y = -0.18 * stride + 0.38 * lift - 0.3 * fatigue
	_weapon_arm.rotation.x = 0.32 - 0.19 * stride + 1.76 * lift - 0.38 * fatigue
	_weapon_arm.rotation.y = lerpf(0.29 - 0.22 * lift - 0.35 * fatigue, PI / 2.0, _fall)
	_off_arm.rotation.x = 0.1 + 0.55 * stride + 0.58 * lift - 0.4 * fatigue
	_off_arm.rotation.z = _fall * 0.85


func _leg() -> void:
	_span(Vector3.ZERO, Vector3(0, -0.49, 0), 0.13, 0.09, DARK)
	_span(Vector3(0, -0.33, 0), Vector3(0, -0.65, -0.07), 0.115, 0.105, STEEL)
	_span(Vector3(0, -0.61, 0), Vector3(0, -0.61, -0.22), 0.11, 0.095, DARK, 0.62)


func _torso() -> void:
	_band(-0.21, 0.15, 0.34, 0.23, _armor)
	_band(0.12, 0.58, 0.21, 0.35, STEEL if _warden else SCARF)
	_band(0.04, 0.15, 0.26, 0.25, DARK)
	_band(0.12, 0.15, 0.27, 0.26, _trim)
	_band(0.49, 0.72, 0.39, 0.19, _armor)
	_band(0.6, 0.76, 0.31, 0.28, RUST if _warden else SCARF)
	if _warden:
		_band(0.71, 0.97, 0.28, 0.25, DARK)
		_band(0.73, 0.81, 0.34, 0.27, BRONZE)
		_band(0.88, 1.12, 0.33, 0.19, STEEL)
		_band(0.88, 0.92, 0.34, 0.31, BRONZE)
		_band(1.1, 1.22, 0.2, 0.075, BRONZE)
		_band(1.2, 1.28, 0.055, 0.065, STEEL)
	else:
		_band(0.73, 1.04, 0.25, 0.23, IVORY)
		_span(Vector3(0, 0.95, 0), Vector3(0, 1.2, 0.08), 0.24, 0.025, IVORY)
		_span(Vector3(0, 0.75, -0.15), Vector3(0, 0.99, -0.18), 0.14, 0.13, DARK)
		_span(Vector3(0, 0.81, -0.21), Vector3(0, 1.04, -0.19), 0.14, 0.03, SCARF)


func _visor() -> void:
	var slit := BoxMesh.new()
	slit.size = Vector3(0.27, 0.048, 0.07)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ff8c35")
	slit.material = glow
	var eyes := MeshInstance3D.new()
	eyes.mesh = slit
	eyes.position = Vector3(0, 0.846, -0.246)
	_chest.add_child(eyes)


func _arm(armed: bool) -> void:
	_span(Vector3.ZERO, Vector3(0, -0.36, -0.21), 0.11, 0.1, DARK)
	var width := 0.26 if _warden else 0.19
	_band(-0.14, 0.1, width, 0.125, _armor)
	_band(-0.14, -0.1, width + 0.005, width, _trim)
	if _warden:
		_band(0.07, 0.14, 0.16, 0.08, BRONZE)
	_span(Vector3(0, -0.24, -0.1), Vector3(0, -0.4, -0.27), 0.13, 0.095, STEEL)
	if not armed:
		return
	_span(Vector3(0, -0.39, 0), Vector3(0, -0.39, -1.19 if _warden else -0.4),
		0.045, 0.045, _trim)
	if _warden:
		var head := Vector3(0, -0.39, -1.24)
		for side: int in [-1, 1]:
			var edge := head + Vector3.UP * 0.24 * side
			_span(head, edge, 0.21, 0.25, STEEL)
			_span(edge, edge + Vector3.UP * 0.07 * side, 0.25, 0.21, BRONZE)
		_span(head - Vector3.UP * 0.05, head + Vector3.UP * 0.05, 0.23, 0.23, BRONZE)
	else:
		var guard := Vector3(0, -0.39, -0.39)
		var tip := guard + Vector3.FORWARD * 0.8
		_span(guard + Vector3.LEFT * 0.21, guard + Vector3.RIGHT * 0.21, 0.04, 0.04, GOLD)
		_span(guard, tip, 0.083, 0.058, Color("dceffd"), 0.4, 4)
		_span(tip, tip + Vector3.FORWARD * 0.19, 0.058, 0.001, IVORY, 0.4, 4)


func _mantle() -> void:
	for i in range(-2, 3):
		var hem := Vector3(i * 0.18, -0.93 + absf(i) * 0.05, 0.28 - absf(i) * 0.08)
		var cloth := RUST if _warden else IVORY
		if i == 0:
			cloth = BRONZE if _warden else SCARF
		_span(Vector3(i * 0.11, 0, 0), hem, 0.085, 0.13, cloth, 0.46)
		var length := 0.19 if i % 2 == 0 else 0.07
		_span(hem, hem + Vector3(0, -length, 0.07), 0.13, 0.005, cloth, 0.46)


# Ein Netz pro beweglichem Teil, mit flachen Facetten und gemeinsamen Materialwerten.
func _joint(parent: Node3D, pivot: Vector3, build: Callable) -> MeshInstance3D:
	var joint := MeshInstance3D.new()
	parent.add_child(joint)
	joint.position = pivot
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_smooth_group(-1)
	build.call()
	_surface.generate_normals()
	joint.mesh = _surface.commit()
	joint.material_override = _material
	return joint


func _band(bottom: float, top: float, base: float, rim: float, color: Color) -> void:
	_span(Vector3.UP * bottom, Vector3.UP * top, base, rim, color, 0.82)


func _span(a: Vector3, b: Vector3, base: float, rim: float, color: Color,
		depth: float = 1.0, sides: int = 8) -> void:
	var axis := (b - a).normalized()
	var cross := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.99 else Vector3.UP).normalized()
	var tangent := cross.cross(axis)
	_surface.set_color(color)
	var previous := tangent
	for i in range(1, sides + 1):
		var angle := TAU * i / sides
		var radial := tangent * cos(angle) + cross * depth * sin(angle)
		var p := a + previous * base
		var q := a + radial * base
		var r := b + previous * rim
		var s := b + radial * rim
		for vertex in [a, p, q, b, s, r, p, r, q, q, r, s]:
			_surface.add_vertex(vertex)
		previous = radial
