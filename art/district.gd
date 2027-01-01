extends "res://art/village_parts.gd"

const Figure = preload("res://art/figure.gd")
const CHAPEL = preload("res://art/chapel.glb")
const Blackthorn = preload("res://art/blackthorn.gd")
const Resident = preload("res://art/resident.gd")
const WOOD := Color("ab7448")
const ROOF := Color("3c4554")
const ROCK := Color("766f72")
const COPPER := Color("af7448")
const AMBER := Color("ffbf64")
const LEAF := Color("416451")

const WATERFRONT = preload("res://art/waterfront.glb")
const PIER := Vector2(12.28, 20.44)
const FERRY_X := 15.34
const BOAT_LAMP := 1.95
const WEST_LAMP := Vector3(-10.08, 1.18, 2.41)
const MECHANISM = preload("res://art/mill.glb")
const WHEEL := Vector3(-13.42, 1.55, -4.1)
const STREAM := Vector3(-13.42, 0.052, -4.25)

var _perch: Vector3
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
	var role := Resident.Role.MILLER if mill else Resident.Role.SEXTON
	var person := Resident.new().model(role)
	person.position = Vector3(17.4 * side, 0, -3.36)
	person.rotation.y = -0.51 * side
	_contact(person.position, 1.64, 1.22, person.basis)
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
		_guest.position = Vector3(-21.16, 0.08, 0.61) if mill else _perch + Vector3(0.045, -0.055, -0.1)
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
	var water := _water(river, Vector2(29, 22), -side * 0.9)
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
	var bridge := Models.place(self, WATERFRONT, "Bridge", Vector3(8.6 * side, 0, 1.06), Basis.IDENTITY, _joinery)
	bridge.set_instance_shader_parameter("bridge_side", float(side))
	for x in [7.29, 9.91]:
		if side > 0:
			_lamp(Vector3(x, 1.05, -0.29), AMBER)
		else:
			_post(Vector3(-x, 0.79, -0.29), 0.169, 0.044, 0.134, COPPER)
	if side < 0:
		_west_lamp()


func _west_lamp() -> void:
	var foot := Vector3(WEST_LAMP.x, 0, WEST_LAMP.z)
	Models.place(self, STORY_PROPS, "WestPost", foot)
	var ladder := Models.place(self, STORY_PROPS, "Ladder", foot + Vector3(-0.9, -0.2, 0.61))
	ladder.rotation.x = -0.38
	ladder.hide()
	var old := foot + Vector3(0.65, 0, 0.21)
	_lamp(WEST_LAMP, AMBER)
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.94, 2.84)
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/twin_lights.gdshader")
	material.set_shader_parameter("grain", Ashlar.grain())
	plane.material = material
	for light in [WEST_LAMP, old]:
		var beam := MeshInstance3D.new()
		beam.name = "LampReflection" if light == WEST_LAMP else "SecondReflection"
		beam.mesh = plane
		beam.position = Vector3(light.x, $River.position.y + 0.012, light.z + 1.56)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)


func _lamp(at: Vector3, tint: Color) -> void:
	_fixture(at, tint)
	_halo(at, 2.28, tint, 0.48)
	_light(at, tint, 2.7, 4.5)


func _shore(side: int) -> void:
	_box(Vector3(21.3 * side, -0.46, -5.3), Vector3(20.6, 0.76, 19.2), LEAF.darkened(0.69))
	_box(Vector3(16 * side, -0.15, 0.25), Vector3(10, 0.24, 7.6), ROCK.darkened(0.35))
	var stones := Architecture.Parts.new()
	for j in 17:
		var edge := 11.005
		for i in 15 + j % 2:
			# Halbe Steine schließen jede zweite Reihe an beiden Ufern ab.
			var width := 0.335 if j % 2 and i in [0, 15] else 0.67
			var at := Vector3((edge + 0.5 * width) * side, -0.064, 0.46 * j - 3.32)
			edge += width
			var color := ROCK if side < 0 else Color("666c75")
			if (i + j) % 7 == 0:
				color = color.lerp(LEAF, 0.44)
			var size := Basis.from_scale(Vector3(width - 0.015, 0.115, 0.45))
			stones.add(Transform3D(size, at), color.darkened(_rng.randf() * 0.28).linear_to_srgb())
	_pavement(stones)
	Models.place(self, WATERFRONT, "Quay", Vector3(16.36 * side, 0, 4.2))
	# Die Diagonale folgt dem Haussockel auf der anderen Seite der Brücke.
	for i in 9:
		var x := 8.52 + i * 0.302
		var at := Vector3(x * side, -0.44, 7.61 - x)
		var height := 0.328 + 0.097 * cos(i * 2.56)
		var frame := Basis(Vector3.UP, i).scaled(Vector3(0.39, height, 0.413))
		_scatter(COAST, "Bank", at, frame, ROCK.lerp(LEAF, 0.51))
		if i % 3 == 0:
			_thicket(at + Vector3.UP * height * 0.78, 0.63, i * side)
	for i in 36:
		var at := Vector3(_rng.randf_range(7.63, 8.87) * side, -0.39, _rng.randf_range(2.67, 8.44))
		if side < 0:
			# Vor den beiden Spiegelbildern eine Handbreit Wasser frei lassen.
			at.x += 0.38
		var depth := _rng.randf_range(0.13, 0.34)
		var size := Vector3(0.54, _rng.randf_range(0.26, 0.61), depth + 0.2)
		_scatter(COAST, "Bank", at, Basis(Vector3.UP, i) * Basis.from_scale(size),
			ROCK.lerp(LEAF, 0.21 + 0.14 * (i % 5)))
		if i % 3 == 0:
			_thicket(at + Vector3.UP * (size.y * 0.74), 0.67 + 0.066 * (i % 5), i, i % 2 == 0)
		for j in 4:
			var leaf := Vector3(_rng.randf_range(-0.2, 0.4), _rng.randf_range(0.47, 0.93), j * 0.087)
			_stem(at, at + leaf)
	for i in 53:
		var at := Vector3(_rng.randf_range(10.7, 27) * side, -0.35, _rng.randf_range(4.6, 8.6))
		if absf(at.x - FERRY_X * side) < 2.85 and at.z < 6.62:
			continue
		if i % 3 == 0:
			var surface := Vector3(at.x, -0.24, at.z)
			_scatter(FLORA, "Lily", surface, Basis(Vector3.UP, i).scaled(Vector3.ONE * 0.81))
		else:
			for j in 4:
				var tip := at + Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(0.5, 1.18), j * 0.074)
				_stem(at, tip, j == 0)


func _boat(side: int) -> void:
	var tint := _boat_light(side < 0)
	_ferry.name = "Ferry"
	_ferry.position = Vector3(FERRY_X * side, -0.17, 5.37)
	add_child(_ferry)
	var timber := Models.Sculpture.raiment()
	timber.set_shader_parameter("fill", 0.47)
	timber.set_shader_parameter("livery", Color("24695c" if side < 0 else "375793"))
	Models.place(_ferry, WATERFRONT, "Hull", Vector3.ZERO, Basis.IDENTITY, timber)
	Models.place(_ferry, WATERFRONT, "StagProw" if side < 0 else "OwlProw",
		Vector3.ZERO, Basis.IDENTITY, timber)
	var lamps := _luminous(1.24)
	lamps.albedo_color *= tint
	Models.place(_ferry, WATERFRONT, "CabinLights", Vector3.ZERO, Basis.IDENTITY, lamps)
	var gleams := Architecture.Parts.new()
	for end in [-1, 1]:
		var light := OmniLight3D.new()
		light.position = Vector3(end * BOAT_LAMP, 1.21, 0)
		light.light_color = tint
		light.light_energy = 1.25
		light.omni_range = 3.7
		_ferry.add_child(light)
		gleams.add(Transform3D(Basis.from_scale(Vector3.ONE * 1.74), light.position), Color(tint, 0.48))
	_soft_light(_ferry, gleams, "Halos", QuadMesh.new(), HALO)
	Models.place(self, WATERFRONT, "Gangway", Vector3(FERRY_X * side, 0, 3.95))


func _quay(side: int) -> void:
	var mill := side < 0
	var tint := _shore_light(mill)
	# Die Lücke zwischen dem zweiten und dritten Poller ist der Einstieg.
	for x: float in [PIER.x, 16.36, 18.4]:
		var start := x if side > 0 else -x - 2.04
		Models.place(self, WATERFRONT, "Hawser", Vector3(start, 0.47, 4.53))
	for x in [PIER.x, PIER.y]:
		_lamp(Vector3(x * side, 0.99, 4.53), tint)
	var scraps := Architecture.Parts.new()
	for i in (38 if mill else 68):
		var theta := _rng.randf_range(0, TAU)
		var dist := _rng.randf_range(2.2, 4.4)
		var point := Vector3((16.21 + cos(theta) * dist) * side, 0.003, sin(theta) * dist * 0.84 + 0.2)
		var dye := WOOD if mill else (Color("b76b3d") if i % 3 else Color("e9b752"))
		var turn := Basis(Vector3.UP, theta if mill else 5 * theta)
		scraps.add(Transform3D(turn, point), dye.linear_to_srgb())
	scraps.build(self, Models.mesh(WATERFRONT, "Shaving" if mill else "Leaf"), Models.Sculpture.raiment())
	_mosaic(WATERFRONT, "Paddles" if mill else "Rosette", Vector3(16.21 * side, 0, 0.21))
	if mill:
		Models.place(self, MECHANISM, "MillraceFrame", Vector3(WHEEL.x, 0, WHEEL.z))
		var race := _water(STREAM, Vector2(2.07, 2.92), 2.0)
		race.set_shader_parameter("millrace", true)
		_light(Vector3(-13.51, 0.63, -3.01), Color("8acbd3"), 1.49, 2.12)
	else:
		for i in 9:
			var at := Vector3(20.86, 0.05, 3.4 - 0.74 * i)
			for j in 6:
				var pos := at + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.24, 0.64), 0.07 * j)
				_stem(at, pos)
				var petal := Color("d9819a") if i % 2 else Color("f6dc9a")
				_scatter(FLORA, "Bloom", pos, Basis(Vector3.UP, j), petal)


func _mill() -> void:
	var leaves := Models.Sculpture.raiment()
	leaves.set_shader_parameter("fill", 0.38)
	Models.place(self, FLORA, "Rowan", Vector3(-23.54, -0.08, -1.26), Basis.IDENTITY, leaves)
	var facade := Vector3(-18.05, 0, -4.32)
	Models.place(self, MECHANISM, "MillHouse", facade, Basis.IDENTITY, _joinery)
	Models.place(self, STORY_PROPS, "CarvedBench", Vector3(-15.76, 0, -3.09))
	Models.place(self, MECHANISM, "MillGlass", facade, Basis.IDENTITY, StainedGlass.panes())
	var cart := Models.place(self, MECHANISM, "GrainCart", Vector3(-20.69, 0, -3.448))
	_contact(cart.position, 3.68, 2.64)
	_contact(facade + Vector3(1.84, 0, 0.71), 2.06, 1.61)
	Models.place(self, MECHANISM, "Shed", Vector3(-22.8, 0, -5.6))
	_lamp(Vector3(-18.18, 2.29, -3.83), AMBER)
	_light(Vector3(-13.21, 2.65, -2.37), Color("ffac60"), 3.6, 5.3)
	_wheel = waterwheel()
	_wheel.name = "Waterwheel"
	_wheel.position = WHEEL
	add_child(_wheel)
	_splashes()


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


static func waterwheel() -> Node3D:
	var pivot := Node3D.new()
	Models.place(pivot, MECHANISM, "Rotor", Vector3.ZERO)
	return pivot


func _chapel() -> void:
	var front := Vector3(17.3, 0, -4.12)
	Models.place(self, CHAPEL, "Chapel", front, Basis.IDENTITY, _joinery)
	Models.place(self, STORY_PROPS, "Shell", Vector3(16.33, 0, -3.17))
	var candles := Models.place(self, CHAPEL, "VotiveLights", front, Basis.IDENTITY, _luminous(3.2))
	candles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: int in [-1, 1]:
		_lamp(Vector3(17.3 + 2.41 * side, 1.52, -3.78), Color("92bbff"))
		_light(front + Vector3(side * 1.66, 0.842, 0.71), Color("ff9c4d"), 1.56, 1.64)
		_halo(front + Vector3(side * 1.66, 0.782, 0.37), 2.12, Color("ff9c4d"), 0.65)
	var glass := StainedGlass.new()
	glass.position = front
	add_child(glass)
	_light(Vector3(17.3, 2.06, -2.47), Color("9cafff"), 3.6, 5.0)


func _graves() -> void:
	var bases := Architecture.Parts.new()
	var crosses := Architecture.Parts.new()
	for i in 15:
		var at := Vector3(11.45 + 0.75 * i, 0, -3.7)
		if i in range(4, 12):
			at = Vector3(21.2 + i % 2, 0, -3.85 + (i - 4) * 1.08)
		_contact(at, 1.47, 1.06)
		var turn := Basis(Vector3.BACK, _rng.randf_range(-0.12, 0.12))
		# Auf dem geraden Stein ruht der Eisuhu mit beiden Krallen.
		bases.add(Transform3D(Basis.IDENTITY, at), Color.WHITE)
		crosses.add(Transform3D(Basis.IDENTITY if i == 6 else turn, at), Color.WHITE)
	var cross := Models.mesh(CHAPEL, "Cross")
	_perch = crosses.transforms[6] * (Vector3.UP * cross.get_aabb().end.y)
	var stone := Models.Sculpture.raiment()
	bases.build(self, Models.mesh(CHAPEL, "Gravestone"), stone)
	bases.build(self, Models.mesh(CHAPEL, "GraveLight"), _luminous())
	crosses.build(self, cross, stone).name = "Crosses"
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
		_scatter(FLORA, "Pine", at, Basis(Vector3.UP, i).scaled(Vector3.ONE * height))
	for i in 46:
		var at := Vector3(_rng.randf_range(20.94, 25.8) * side, -0.12, _rng.randf_range(-3.2, 4.03))
		var size := Vector3(0.83, 0.52, 0.69) * _rng.randf_range(0.67, 1.36)
		_scatter(COAST, "Rock", at, Basis(Vector3.UP, i).scaled(size), ROCK.lerp(LEAF, 0.17 * (i % 5)))
		if i % 2 == 0:
			_thicket(at + Vector3(0.21 * side, 0.055, 0), 0.72 + 0.12 * (i % 5), i, i % 3 == 0)
