extends "res://art/village_parts.gd"

const Figure = preload("res://art/figure.gd")
const StainedGlass = preload("res://art/stained_glass.gd")
const Blackthorn = preload("res://art/blackthorn.gd")
const Resident = preload("res://art/resident.gd")
const OAK := Color("75452a")
const WOOD := Color("ab7448")
const ROOF := Color("3c4554")
const ROCK := Color("766f72")
const COPPER := Color("af7448")
const AMBER := Color("ffbf64")
const LEAF := Color("416451")

const PIER := Vector2(12.28, 20.44)
const FERRY_X := 15.34
const BOAT_LAMP := 1.95
const WHEEL := Vector3(-13.42, 1.55, -4.1)
const STREAM := Vector3(-13.42, 0.052, -4.25)

var _guest: Figure
var _spray: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _wheel: Node3D
var _ferry := Node3D.new()
var _time := 0.0


func build(side: int) -> void:
	_rng.seed = 1817 + side
	var mill := side < 0
	name = "Mill" if mill else "Churchyard"
	_river(side)
	_walkway(side)
	_shore(side)
	if mill:
		_mill()
	else:
		_chapel()
		_graves()
	_border(side)
	_quay(side)
	var role := Resident.Role.MERCHANT if mill else Resident.Role.ELDER
	var person := Resident.new().model(role, Color("537c69") if mill else Color("705057"))
	person.position = Vector3(17.4 * side, 0, -3.36)
	person.rotation.y = -0.51 * side
	add_child(person)
	_boat(side)
	_finish(1.29)


func shelter(freed: bool) -> void:
	if freed and not _guest:
		var mill := _wheel != null
		_guest = Figure.new(true, "stag" if mill else "owl")
		_guest.name = "Stag" if mill else "Owl"
		_guest.reset(true)
		_guest.scale = Vector3.ONE * (0.78 if mill else 0.62)
		_guest.position = Vector3(-21.16, 0.08, 0.61) if mill else Vector3(21.2, 1.06, -1.69)
		_guest.rotation.y = -2.51 if mill else 2.72
		var light := OmniLight3D.new()
		light.position = Vector3(-0.74, 2.4, -1.21)
		light.light_color = Color("acffca" if mill else "9cdcff")
		light.light_energy = 2.4 if mill else 1.72
		light.omni_range = 3.42
		_guest.add_child(light)
		add_child(_guest)
	if _guest:
		_guest.visible = freed


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if _guest and _guest.visible:
		_guest.pose(delta, false, -1.0, -1.0, false)
	_ferry.position.y = -0.17 + sin(_time * 1.47) * 0.037
	_ferry.rotation.x = sin(_time * 1.13) * 0.044
	if _wheel:
		_wheel.rotate_z(-0.31 * delta)
		_spray.set_shader_parameter("elapsed", _time)


func _shore_light(mill: bool) -> Color:
	return AMBER if mill else Color("8bb4ff")


func _boat_light(mill: bool) -> Color:
	return Color("78f8b8") if mill else Color("96d4ff")


func _river(side: int) -> void:
	var river := Vector3(20 * side, -0.24, 4)
	var water := _water(river, Vector2(26, 22), -side * 0.9)
	var middle := FERRY_X * side - river.x
	var near := PIER.x * side - river.x
	var far := PIER.y * side - river.x
	water.set_shader_parameter("reflections", Vector4(minf(near, far), middle - BOAT_LAMP,
		middle + BOAT_LAMP, maxf(near, far)))
	water.set_shader_parameter("shore_light", _shore_light(side < 0))
	water.set_shader_parameter("boat_light", _boat_light(side < 0))


func _water(at: Vector3, size: Vector2, speed: float) -> ShaderMaterial:
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	var water := ShaderMaterial.new()
	water.shader = preload("res://art/current.gdshader")
	water.set_shader_parameter("grain", Ashlar.grain())
	water.set_shader_parameter("flow", speed)
	plane.material = water
	surface.mesh = plane
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.position = at
	surface.name = "Millrace" if at == STREAM else "River"
	add_child(surface)
	return water


func _walkway(side: int) -> void:
	# Sorgfältig versetzte Bohlen mit geschmiedeten Nägeln.
	for i in 26:
		var x := side * (4.72 + i * 0.3)
		_box(Vector3(x, -0.047, 1.06), Vector3(0.288, 0.12, 2.65),
			WOOD.darkened(_rng.randf_range(0.02, 0.29)))
		for z in [0.11, 2.02]:
			_post(Vector3(x, 0.015, z), 0.024, 0.021, 0.012, ROOF, 6)
	for z in [-0.29, 2.42]:
		_box(Vector3(8.65 * side, -0.13, z), Vector3(6.2, 0.34, 0.22), OAK)
		for i in 5:
			var base := Vector3((5.98 + i * 1.31) * side, -0.54, z)
			_post(base, 0.12, 0.11, 1.29, OAK)
			_post(base + Vector3.UP * 1.22, 0.135, 0.136, 0.07, COPPER)
			if i != 4:
				_box(base + Vector3(0.655 * side, 1.11, 0), Vector3(1.34, 0.14, 0.13), WOOD)
			if z < 0 and i in [1, 3]:
				_lamp(base + Vector3.UP * 1.59, AMBER)


func _lamp(at: Vector3, tint: Color) -> void:
	_post(at + Vector3.DOWN * 0.31, 0.19, 0.19, 0.09, ROOF, 6)
	_post(at + Vector3.DOWN * 0.22, 0.14, 0.18, 0.41, tint, 6, true)
	for side: int in [-1, 1]:
		var bar := at + Vector3(side * 0.077, 0, 0.149)
		_box(bar, Vector3(0.021, 0.45, 0.027), ROOF, Basis(Vector3.BACK, -side * 0.068))
	_post(at + Vector3.UP * 0.19, 0.25, 0.022, 0.24, ROOF, 6)
	_post(at + Vector3.UP * 0.41, 0.036, 0.043, 0.071, COPPER, 6)
	_light(at, tint, 2.7, 4.5)


func _shore(side: int) -> void:
	_box(Vector3(21.3 * side, -0.46, -5.3), Vector3(20.6, 0.76, 19.2), LEAF)
	_box(Vector3(16 * side, -0.15, 0.25), Vector3(10, 0.24, 7.6), ROCK.darkened(0.35))
	for i in 15:
		for j in 17:
			var at := Vector3((11.34 + 0.67 * i) * side, -0.064, 0.46 * j - 3.32)
			var color := ROCK if side < 0 else Color("666c75")
			if (i + j) % 7 == 0:
				color = color.lerp(LEAF, 0.44)
			_box(at, Vector3(0.655, 0.115, 0.45), color.darkened(_rng.randf() * 0.28))
	for i in 21:
		var x := (11.26 + 0.51 * i) * side
		_box(Vector3(x, -0.14, 4.2), Vector3(0.49, 0.73, 0.49), ROCK)
		if i % 4 == 2:
			_post(Vector3(x, -0.65, 4.53), 0.18, 0.17, 1.43, OAK)
			_post(Vector3(x, 0.61, 4.53), 0.19, 0.19, 0.09, COPPER)
		if i % 4 == 0:
			_box(Vector3(x, 0.008, 3.75), Vector3(0.18, 0.022, 0.18), COPPER, Basis(Vector3.UP, PI / 4))
	for i in 36:
		var at := Vector3(_rng.randf_range(7.84, 9.02) * side, -0.39, _rng.randf_range(2.67, 8.44))
		_post(at, 0.54, _rng.randf_range(0.13, 0.34), _rng.randf_range(0.26, 0.61), ROCK, 6)
		for j in 4:
			var leaf := Vector3(_rng.randf_range(-0.2, 0.4), _rng.randf_range(0.47, 0.93), j * 0.087)
			_beam(at, at + leaf, 0.062, LEAF)
	for i in 53:
		var at := Vector3(_rng.randf_range(10.7, 27) * side, -0.35, _rng.randf_range(4.6, 8.6))
		if absf(at.x - FERRY_X * side) < 2.85 and at.z < 6.62:
			continue
		if i % 3 == 0:
			_post(at, 0.31, 0.25, 0.17, LEAF, 9)
			_post(at + Vector3.UP * 0.17, 0.05, 0.095, 0.078, Color("db9f91"), 6)
		else:
			for j in 4:
				var tip := at + Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(0.5, 1.18), j * 0.074)
				_beam(at, tip, 0.035, LEAF)
				if j == 0:
					_post(tip, 0.053, 0.035, 0.23, OAK, 6)


func _boat(side: int) -> void:
	var tint := _boat_light(side < 0)
	_ferry.name = "Ferry"
	_ferry.position = Vector3(FERRY_X * side, -0.17, 5.37)
	add_child(_ferry)
	var hull := preload("res://art/village_parts.gd").new()
	_ferry.add_child(hull)
	# Die Spanten werden am Bug enger und die Bordwand steigt an.
	for i in range(-10, 11):
		var raised := (i * 0.1) ** 2
		var half := 0.71 - 0.58 * raised
		var base := Vector3(i * 0.201, raised * 0.29, 0)
		hull._box(base, Vector3(0.2, 0.14, 2 * half), OAK)
		for edge in [-1, 1]:
			var rail := base + Vector3(0, 0.15, edge * half)
			hull._box(rail, Vector3(0.21, 0.39, 0.14), WOOD, Basis(Vector3.UP, edge * i * 0.05))
			hull._box(rail + Vector3.UP * 0.21, Vector3(0.22, 0.052, 0.17), COPPER)
		if i in [-5, 0, 5]:
			hull._box(base + Vector3.UP * 0.27, Vector3(0.27, 0.098, half * 2), WOOD)
	for i in 7:
		var step := Vector3(FERRY_X * side, 0.094 + i * 0.014, 4.12 + i * 0.139)
		_box(step, Vector3(1.09, 0.094, 0.13), WOOD)
	for end in [-1, 1]:
		var root := Vector3(end * BOAT_LAMP, 0.35, 0)
		hull._post(root, 0.095, 0.067, 0.68, OAK)
		hull._post(root + Vector3.UP * 0.68, 0.126, 0.154, 0.33, tint, 6, true)
		hull._post(root + Vector3.UP * 1.01, 0.18, 0.011, 0.23, ROOF)
	hull._light(Vector3(0, 1.33, 0), tint, 2.5, 4.0)
	hull._finish(1.24)


func _quay(side: int) -> void:
	var mill := side < 0
	var tint := _shore_light(mill)
	# Seile zwischen den Pollern hängen zur Mitte hin durch.
	for x in [PIER.x, 16.36, 18.4]:
		var root := Vector3(x * side, 0.47, 4.55)
		for j in 8:
			var a := j * PI / 8.0
			var b := (j + 1) * PI / 8.0
			var start := root + Vector3(j * 0.255 * side, -sin(a) * 0.31, 0)
			var end := root + Vector3((j + 1) * 0.255 * side, -sin(b) * 0.31, 0)
			_beam(start, end, 0.042, WOOD)
	for x in [PIER.x, PIER.y]:
		_lamp(Vector3(x * side, 0.99, 4.53), tint)
	for i in (38 if mill else 68):
		var theta := _rng.randf_range(0, TAU)
		var dist := _rng.randf_range(2.2, 4.4)
		var point := Vector3((16.21 + cos(theta) * dist) * side, 0.003, sin(theta) * dist * 0.84 + 0.2)
		if mill:
			_box(point, Vector3(0.26, 0.011, 0.016), WOOD, Basis(Vector3.UP, theta))
		else:
			var leaf := Color("b76b3d") if i % 3 else Color("e9b752")
			_box(point, Vector3(0.124, 0.015, 0.064), leaf, Basis(Vector3.UP, 5 * theta))
	var center := Vector3(16.21 * side, -0.003, 0.21)
	# Die Pflasterintarsie zeigt Schaufeln oder eine Fensterrose.
	for i in 24:
		var turn := Basis(Vector3.UP, i * TAU / 24)
		_box(center + turn.x * 2.34, Vector3(0.148, 0.012, 0.59), COPPER, turn)
		if i % 2:
			var radius := 1.75 if mill else 1.63 + 0.42 * cos(i * PI / 3)
			_box(center + turn.x * radius, Vector3(0.35, 0.015, 0.35), ROCK.lightened(0.21),
				turn.rotated(Vector3.UP, 0.24 if mill else PI / 4))
	if mill:
		# Offene Schütze leitet den Mühlbach bis unter das Rad.
		for x in [-14.45, -12.38]:
			_box(Vector3(x, 0.076, -4.25), Vector3(0.17, 0.26, 2.92), OAK)
		_box(Vector3(-13.42, 0.065, -2.79), Vector3(2.15, 0.15, 0.12), OAK)
		var race := _water(STREAM, Vector2(2.07, 2.92), 2.0)
		race.set_shader_parameter("millrace", true)
		_light(Vector3(-13.51, 0.63, -3.01), Color("8acbd3"), 1.49, 2.12)
	else:
		for i in 9:
			var at := Vector3(20.86, 0.05, 3.4 - 0.74 * i)
			for j in 6:
				var pos := at + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.24, 0.64), 0.07 * j)
				_beam(at, pos, 0.027, LEAF)
				_post(pos, 0.081, 0.055, 0.091, Color("c87190") if i % 2 else Color("e3cb99"), 6)


func _mill() -> void:
	# Mühlhaus und offener Holzschuppen flankieren die Radkammer.
	_box(Vector3(-18.05, 1.87, -6.1), Vector3(6.4, 3.94, 3.45), Color("b39276"))
	for x in [-21.2, -19.2, -17.5, -14.9]:
		_box(Vector3(x, 1.95, -4.32), Vector3(0.19, 4, 0.28), OAK)
	for y in [0.44, 2.1, 3.8]:
		_box(Vector3(-18.05, y, -4.32), Vector3(6.5, 0.22, 0.28), WOOD)
	for i in 4:
		var x := -20.52 + i * 1.65
		_beam(Vector3(x - 0.71, 2.1, -4.22), Vector3(x + 0.71, 3.81, -4.22), 0.17, OAK)
		var window := Vector3(x, 1.22, -4.28)
		_box(window, Vector3(0.99, 1.12, 0.16), ROOF.darkened(0.34))
		_leaded_panes(window, AMBER)
		_box(window + Vector3.DOWN * 0.57, Vector3(1.19, 0.11, 0.37), WOOD)
	for i in 9:
		_box(Vector3(-18.1, 3.58 + 0.25 * i, -3.75 - i * 0.38), Vector3(6.94, 0.24, 0.57),
			ROOF.lightened(0.01 * i), Basis(Vector3.RIGHT, 0.58))
	for i in 8:
		_post(Vector3(-19.9 + (i % 3) * 0.47, 0, -3.27 - floorf(i / 3.0) * 0.32),
			0.27, 0.21, 0.67 + 0.1 * (i % 2), Color("b09062"))
	_lamp(Vector3(-18.18, 2.29, -3.83), AMBER)
	_light(Vector3(-13.21, 2.65, -2.37), Color("ffac60"), 3.6, 5.3)
	_wheel = _waterwheel()
	_wheel.name = "Waterwheel"
	_wheel.position = WHEEL
	add_child(_wheel)
	_splashes()
	_beam(Vector3(-15, 0, -4.9), Vector3(-13.42, 1.55, -4.8), 0.35, OAK)
	_beam(Vector3(-11.8, 0, -4.9), Vector3(-13.42, 1.55, -4.8), 0.35, OAK)


func _splashes() -> void:
	var spray := MultiMeshInstance3D.new()
	spray.name = "Spray"
	spray.position = Vector3(WHEEL.x, STREAM.y, WHEEL.z)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.custom_aabb = AABB(Vector3(-1.16, -0.04, -0.52), Vector3(2.32, 0.48, 1.54))
	var drops := MultiMesh.new()
	drops.mesh = QuadMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	drops.instance_count = 96
	var rng := RandomNumberGenerator.new()
	rng.seed = 1817
	for i in drops.instance_count:
		var side := 1 if i % 3 == 0 else -1
		var point := Vector3(side * rng.randf_range(0.39, 0.81), 0, rng.randf_range(-0.4, 0.51))
		drops.set_instance_transform(i, Transform3D(Basis.IDENTITY, point))
		drops.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), float(side < 0), rng.randf()))
	_spray = ShaderMaterial.new()
	_spray.shader = preload("res://art/mill_spray.gdshader")
	_spray.set_shader_parameter("elapsed", 0.0)
	spray.multimesh = drops
	spray.material_override = _spray
	add_child(spray)


func _waterwheel() -> Node3D:
	var wood := preload("res://art/village_parts.gd").new()
	for i in 24:
		var turn := Basis(Vector3.BACK, TAU * i / 24)
		for z: float in [-0.35, 0.35]:
			var hub := Vector3.BACK * z
			wood._box(hub + turn.y * 1.54, Vector3(0.42, 0.17, 0.136), WOOD, turn)
			if i % 3 == 0:
				wood._box(hub + turn.y * 0.77, Vector3(0.13, 1.54, 0.13), OAK, turn)
				wood._box(hub * 1.24 + turn.y * 1.54, Vector3(0.085, 0.085, 0.06), COPPER, turn)
		wood._box(turn.y * 1.68, Vector3(0.088, 0.37, 0.94), WOOD.darkened(0.17), turn)
	wood._beam(Vector3.FORWARD, Vector3.BACK * 0.52, 0.41, COPPER)
	wood._finish()
	return wood


func _chapel() -> void:
	_box(Vector3(17.3, 1.83, -6.64), Vector3(5.4, 4.04, 4.32), ROOF)
	for i in 11:
		_box(Vector3(17.3, 3.78 + 0.28 * i, -6.63), Vector3(5.48 - 0.45 * i, 0.27, 4.47), ROOF)
	for side: int in [-1, 1]:
		_beam(Vector3(17.3 + side * 2.96, 3.47, -4.09), Vector3(17.3, 7.08, -4.09), 0.28, COPPER)
		for i in 11:
			_box(Vector3(17.3 + side * 2.64, i * 0.4, -4.34),
				Vector3(0.66 - 0.027 * i, 0.38, 0.63), ROCK)
		var jamb := Vector3(17.3 + StainedGlass.OFFSET * side, 1.05, -4.13)
		_box(jamb, Vector3(0.93, 0.14, 0.58), ROCK)
		for edge: int in [-1, 1]:
			var corner := jamb + Vector3(edge * 0.38, 1.34, 0)
			_beam(jamb + Vector3.RIGHT * edge * 0.38, corner, 0.08, ROCK)
			_beam(corner, jamb + Vector3.UP * 1.82, 0.094, ROCK)
		_lamp(Vector3(17.3 + 2.41 * side, 1.52, -3.78), Color("92bbff"))
	for i in range(-4, 5):
		var h := 2.83 - absf(i) * 0.14
		_box(Vector3(17.3 + 0.185 * i, h * 0.5, -4.28), Vector3(0.173, h, 0.21), OAK)
	for h in [0.6, 1.84]:
		_box(Vector3(17.3, h, -4.12), Vector3(1.73, 0.124, 0.087), COPPER)
	var glass := StainedGlass.new()
	glass.position = Vector3(17.3, 0, -4.12)
	add_child(glass)
	_light(Vector3(17.3, 2.06, -2.47), Color("9cafff"), 3.6, 5.0)


func _graves() -> void:
	for i in 15:
		var at := Vector3(11.45 + 0.75 * i, 0, -3.7)
		if i in range(4, 12):
			at = Vector3(21.2 + i % 2, 0, -3.85 + (i - 4) * 1.08)
		var turn := Basis(Vector3.BACK, _rng.randf_range(-0.12, 0.12))
		_box(at, Vector3(0.76, 0.33, 0.56), ROCK)
		_box(at + Vector3.UP * 0.53, Vector3(0.48, 1.07, 0.23), ROCK, turn)
		_box(at + Vector3.UP * 0.81, Vector3(0.72, 0.26, 0.28), ROCK, turn)
		_box(at + Vector3(0, 0.8, 0.154), Vector3(0.17, 0.16, 0.021), COPPER, Basis(Vector3.BACK, PI / 4))
		_post(at + Vector3(0.19, 0.17, 0.22), 0.056, 0.052, 0.19, AMBER, 6, true)
	Blackthorn.plant(self, Vector3(13.13, 0, -4.82), 5.6, 0.3)
	Blackthorn.plant(self, Vector3(23.53, 0, 2.42), 5.1, 2.4)
	_light(Vector3(13.3, 2.13, -2.68), Color("8cdebd"), 3.3, 5.7)


func _border(side: int) -> void:
	for i in 16:
		var at := Vector3(_rng.randf_range(10, 29) * side, -0.34, _rng.randf_range(-10, -7))
		if i > 8:
			at = Vector3(_rng.randf_range(22.6, 26.3) * side, -0.28, _rng.randf_range(-6, 4))
			if at.z > -0.6:
				at.x += 2.4 * side
		var height := _rng.randf_range(3.1, 6.7)
		_post(at, 0.28, 0.17, height, OAK)
		for j in 5:
			_post(at + Vector3.UP * height * (0.18 + j * 0.13),
				height * (0.29 - j * 0.04), 0.02, height * 0.4, LEAF.darkened(0.44 - j * 0.09), 8)
	for i in 46:
		var at := Vector3(_rng.randf_range(20.94, 25.8) * side, -0.12, _rng.randf_range(-3.2, 4.03))
		_box(at, Vector3(0.61, 0.37, 0.61), ROCK, Basis(Vector3.UP, i))
		for j in 7:
			var tip := Vector3(_rng.randf_range(-0.17, 0.17), _rng.randf_range(0.25, 0.68), _rng.randf_range(-0.19, 0.19))
			_beam(at, at + tip, 0.055, LEAF.lightened(0.07 * (j % 4)))
