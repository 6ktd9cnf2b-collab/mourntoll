extends "res://art/village_parts.gd"

const Paths = preload("res://game/village_paths.gd")
const Expedition = preload("res://game/expedition.gd")
const District = preload("res://art/district.gd")
const TombRelic = preload("res://art/tomb_relic.gd")
const MILLER := Paths.MILLER
const SEXTON := Paths.SEXTON
const FEN := -District.FERRY_X * Paths.EAST + 3.43 * Paths.FRONT
const FROST := District.FERRY_X * Paths.EAST + 3.43 * Paths.FRONT
const START := Vector2(2.4, 2.4)
const RETURN := Vector2(-0.35, -0.35)
const SMITH := Vector2(-4.3, 2.4)
const MERCHANT := Vector2(2.4, -4.3)
const RESIDENT := Vector2(4.3, 0.45)
const STAIRS := Vector2(-1.9, -1.9)
const OAK := Color("663f33")
const WOOD := Color("a66b42")
const SHADE := Color("2c2530")
const IRON := Color("404455")
const STONE := Color("766f72")
const PLASTER := Color("b89572")
const BRONZE := Color("d38c48")
const FIRE := Color("ff9e47")
const LIGHT := Color("ffd889")
const MOSS := Color("3c5143")

var _rng := RandomNumberGenerator.new()
var _motes := MultiMeshInstance3D.new()
var _rise := 0.0
var _memorial := Node3D.new()
var _moth: District.Figure
var _lamp_spot: Vector3
var _flight := 0.0


static func walkable(point: Vector2) -> bool:
	return Paths.zone(point) != Paths.OUTSIDE


static func path(start: Vector2, finish: Vector2) -> PackedVector2Array:
	return Paths.route(start, finish)


static func landmark(target: Vector2) -> Vector2:
	match target:
		FEN, FROST: return target + Paths.FRONT * 1.94
		MILLER, SEXTON: return target - Paths.FRONT * 1.16
		SMITH: return target + Vector2.LEFT
		MERCHANT: return target + Vector2.UP
		RESIDENT: return target + Vector2(1.0, -0.62)
		STAIRS: return target - Vector2.ONE * 1.07
	return target


func _ready() -> void:
	_rng.seed = 1817
	_square()
	_forest()
	_house(Vector2(-6.9, 2.4), PI / 2, Color("65353b"))
	_forge()
	_house(Vector2(2.4, -6.9), 0.0, Color("395366"))
	_market()
	_house(Vector2(-6.9, -3.2), PI / 2, IRON)
	_house(Vector2(-3.2, -6.9), 0.0, IRON)
	_well()
	_person(SMITH, PI / 2)
	_person(MERCHANT, 0)
	_person(RESIDENT, -0.8)
	_finish(1.29)
	for side in [-1, 1]:
		var district := District.new()
		district.rotation.y = PI / 4
		district.build(side)
		add_child(district)
	visibility_changed.connect(_sync_visibility)
	_sync_visibility()


func _sync_visibility() -> void:
	set_process(is_visible_in_tree() and (_motes.visible or (_moth and _moth.visible)))


func commemorate(completed: bool, freed: Array[String] = [], keepsakes: Array[String] = []) -> void:
	$Mill.shelter(Expedition.FEN in freed)
	$Churchyard.shelter(Expedition.FROST in freed)
	_display($Mill, TombRelic.Story.RILL, keepsakes)
	_display($Churchyard, TombRelic.Story.NICHE, keepsakes)
	var visiting := Expedition.GROVE in freed
	if visiting and not _moth:
		_moth = District.Figure.new(true, "moth")
		_moth.name = "Moth"
		_moth.reset(true)
		_moth.scale = Vector3.ONE * 0.19
		add_child(_moth)
	if _moth:
		_moth.visible = visiting
		if visiting:
			_flutter(0.0)
	_memorial.visible = completed
	_motes.visible = not completed
	_sync_visibility()


func _display(district: District, id: String, keepsakes: Array[String]) -> void:
	var relic := district.get_node_or_null(TombRelic.NAMES[id]) as TombRelic
	if not relic and id in keepsakes:
		relic = TombRelic.new()
		relic.keepsake(id)
		relic.position = Vector3(-19 if id == TombRelic.Story.RILL else 19, 0, -3.39)
		relic.scale = Vector3.ONE * 0.78
		district.add_child(relic)
	if relic:
		relic.visible = id in keepsakes


func _process(delta: float) -> void:
	if _moth and _moth.visible:
		_flutter(delta)
	if not _motes.visible:
		return
	_rise = fmod(_rise + 0.23 * delta, 1.5)
	_motes.material_override.set_shader_parameter("rise", _rise)


func _flutter(delta: float) -> void:
	_flight += delta * 1.48
	var arm := Vector3.RIGHT.rotated(Vector3.UP, _flight)
	_moth.position = _lamp_spot + arm * (0.87 + 0.19 * sin(1.7 * _flight))
	_moth.position.y += 0.21 + 0.27 * sin(2.4 * _flight)
	_moth.rotation.y = _flight
	_moth.pose(delta, true, -1.0, -1.0, false)


func _square() -> void:
	_box(Vector3(0, -0.77, 0), Vector3(30, 0.6, 30), SHADE)
	for z in range(-12, 12):
		for x in range(-12, 12):
			var p := Vector2(x, z) + Vector2.ONE * 0.5
			# Unter den Brücken bleibt das Bachbett frei.
			if absf(p.dot(Paths.EAST)) > 8.5 or p.distance_to(landmark(STAIRS)) < 1.2:
				continue
			var grass := absf(p.x) > 6 or absf(p.y) > 6 or p.x + p.y > 7.5
			var color := STONE if walkable(p) else STONE.darkened(0.27)
			if grass:
				color = MOSS
			_box(Vector3(p.x, -0.28, p.y), Vector3(1, 0.53, 1), color.darkened(0.35))
			if grass:
				continue
			for j in 2:
				var seam := _rng.randf_range(0.32, 0.68)
				for k in 2:
					var width := seam if k == 0 else 1.0 - seam
					var offset := width * 0.5 if k == 0 else 1.0 - width * 0.5
					var pos := Vector3(x + offset, -0.055, z + 0.25 + 0.5 * j)
					_box(pos, Vector3(width - 0.018, 0.1, 0.48), color * _rng.randf_range(0.73, 1.05))
	_inlay()


func _inlay() -> void:
	for i in 48:
		var angle := TAU * i / 48
		var direction := Vector3(sin(angle), 0, cos(angle))
		var tone := _rng.randf_range(0.82, 1.14)
		_box(direction * 2.19, Vector3(0.265, 0.01, 0.39), IRON * tone, Basis(Vector3.UP, angle))
		if i % 3 == 0:
			_box(direction * 2.19 + Vector3.UP * 0.007, Vector3(0.11, 0.01, 0.11),
				BRONZE, Basis(Vector3.UP, angle + PI / 4))
	# Der Bronzestaub verdichtet sich zum aufgebrochenen Brunnenrand hin.
	_place(Vector2.ZERO, PI / 4)
	for i in 76:
		var t := _rng.randf()
		var spread := 0.08 + 0.45 * (1.0 - t)
		var x := sin(t * TAU) * 0.62 + _rng.randf_range(-spread, spread)
		var fleck := Vector3(x, 0.003, 2.8 - t * 5.5)
		_box(fleck, Vector3(0.045, 0.008, 0.075), BRONZE, Basis(Vector3.UP, i), i % 4 == 0)


func _forest() -> void:
	_place(Vector2.ZERO)
	_pine(Vector3(-5.4, 0, -2.72), 3.2)
	_pine(Vector3(-3.2, 0, -5.7), 2.95)
	_pine(Vector3(-5, 0, -5), 4.5)
	for i in 100:
		var side := 1 if i % 2 else -1
		var p := Vector3(_rng.randf_range(-10, 10), 0, side * _rng.randf_range(6.7, 11))
		if i % 4 < 2:
			p = Vector3(p.z, 0, p.x)
		var h := _rng.randf_range(2.2, 5.4)
		if minf(p.x, p.z) < -5.6 or absf(p.x - p.z) < 11 or p.x + p.z < 10:
			continue
		_pine(p, h)
	for i in 6:
		var point := Vector3(10.1 + i * 0.61, 0, 3.8 - i * 0.5)
		_pine(point, _rng.randf_range(2.6, 4.7))
		_pine(Vector3(point.z, 0, point.x), _rng.randf_range(2.5, 4.8))
	_verge()


func _verge() -> void:
	for i in 180:
		var p := Vector3(_rng.randf_range(-7, 7), -0.07, _rng.randf_range(5.1, 7.4))
		if i % 2:
			p = Vector3(p.z, p.y, p.x)
		var ground := Vector2(p.x, p.z)
		if ground.distance_to(landmark(RESIDENT)) < 0.86 or ground.dot(Paths.FRONT) < 2.85:
			continue
		var scale_factor := _rng.randf_range(0.13, 0.46)
		_post(p, scale_factor, 0.08, scale_factor, MOSS.lightened(i % 3 * 0.08), 5)
		for j in 3:
			var blade := p + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2))
			_post(blade, 0.055, 0.005, _rng.randf_range(0.22, 0.57), Color("9b8e4c"), 3)
	_place(Vector2(-0.8, 5.6), PI / 4)
	_barrel(Vector3(-0.55, 0, 0))
	_barrel(Vector3(0.31, 0, -0.1))
	_barrel(Vector3(-0.1, 0, 0.61))
	_place(Vector2(4.2, 4.2), PI / 4)
	for i in range(-4, 5):
		var point := Vector3(i * 1.35, 0, 0)
		_box(point + Vector3.UP * 0.36, Vector3(0.24, 1.1, 0.24), OAK)
		_box(point + Vector3.UP * 0.85, Vector3(0.28, 0.1, 0.28), IRON)
		if i < 4:
			for y in [0.24, 0.63]:
				_box(point + Vector3(0.675, y, 0), Vector3(1.35, 0.14, 0.14), WOOD)
		if abs(i) == 2:
			_lantern(point + Vector3.UP * 1.18)
			_light(point + Vector3.UP * 1.55, FIRE, 2.7, 4.5)


func _pine(point: Vector3, height: float) -> void:
	_post(point - Vector3.UP, 0.25, 0.15, height, OAK)
	for tier in 4:
		var width := height * (0.26 - tier * 0.039)
		var green := Color("20433e").lightened(tier * 0.03)
		var foot := point + Vector3.UP * height * (0.17 + tier * 0.16)
		_post(foot, width, 0.01, height * 0.42, green, 7)


func _house(front: Vector2, angle: float, roof: Color) -> void:
	_place(front, angle)
	_box(Vector3(0, 1.24, -1.85), Vector3(5.25, 2.6, 3.7), PLASTER)
	_box(Vector3(0, 0.21, -1.85), Vector3(5.35, 0.55, 3.82), STONE)
	for x in [-2.57, -1.0, 1.0, 2.57]:
		_box(Vector3(x, 1.2, 0), Vector3(0.18, 2.4, 0.21), OAK)
	for y in [0.5, 2.05, 2.52]:
		_box(Vector3(0, y, 0), Vector3(4.5 if y > 2.5 else 5.38, 0.17, 0.24), OAK)
	for side in [-1, 1]:
		for i in 8:
			var offset := (i + 0.5) * 0.35
			var panel := Vector3(side * offset, 3.98 - 0.58 * offset, -1.85)
			_box(panel, Vector3(0.43, 0.15, 4.45), roof.lightened((i % 3) * 0.027),
				Basis(Vector3.BACK, -side * PI / 6))
			if i < 7:
				var height := panel.y - 2.59
				_box(Vector3(panel.x, 2.5 + height * 0.5, -0.1), Vector3(0.35, height, 0.2), WOOD)
		_beam(Vector3(0, 3.98, 0.36), Vector3(2.86 * side, 2.3, 0.36), 0.2, OAK)
		_beam(Vector3(0, 2.49, 0.09), Vector3(1.35 * side, 3.13, 0.09), 0.12, OAK)
		var window := Vector3(1.76 * side, 1.36, 0.07)
		_box(window, Vector3(1.06, 1.22, 0.12), SHADE)
		_leaded_panes(window, Color("ffce70"))
		_box(window - Vector3.UP * 0.63, Vector3(1.24, 0.14, 0.4), WOOD)
	_box(Vector3(0, 0.99, 0.09), Vector3(1.34, 2.0, 0.18), SHADE)
	for i in 5:
		_box(Vector3((i - 2) * 0.231, 0.95, 0.19), Vector3(0.224, 1.82, 0.06), OAK)
	for y in [0.36, 1.64]:
		_box(Vector3(0, y, 0.24), Vector3(1.3, 0.1, 0.07), IRON)
	_box(Vector3(0.42, 0.93, 0.32), Vector3.ONE * 0.12, BRONZE)
	_box(Vector3(0, 3.12, 0.13), Vector3(0.18, 1.18, 0.17), OAK)


func _forge() -> void:
	for i in 8:
		var width := maxf(0.64, 1.35 - 0.22 * (i - 2))
		_box(Vector3(1.67, 1.46 + i * 0.41, 0.66), Vector3(width, 0.4, width * 0.74), STONE)
	for side: int in [-1, 1]:
		_box(Vector3(1.67 + 0.58 * side, 0.68, 0.66), Vector3(0.26, 1.36, 1.05), IRON)
	_box(Vector3(1.67, 0.27, 0.8), Vector3(1.14, 0.52, 1.2), IRON)
	_box(Vector3(1.67, 1.31, 0.74), Vector3(1.64, 0.14, 1.29), SHADE)
	for i in 5:
		_box(Vector3(1.03 + i * 0.32, 1.32, 1.4), Vector3.ONE * 0.062, BRONZE)
	for i in 7:
		var flame := Vector3(1.36 + i * 0.105, 0.52, 1.06)
		_post(flame, 0.125, 0.008, _rng.randf_range(0.24, 0.65), LIGHT if i % 2 else FIRE, 5, true)
	_light(Vector3(1.4, 1.32, 1.67), Color("ff7122"), 5.2, 5.1)
	_light(Vector3(-0.54, 2.02, 2.3), FIRE, 2.25, 3.5)
	var anvil := Vector3(-1.12, 0, 1.18)
	_post(anvil, 0.41, 0.36, 0.58, WOOD)
	_box(anvil + Vector3.UP * 0.61, Vector3(0.61, 0.1, 0.4), IRON)
	_box(anvil + Vector3.UP * 0.79, Vector3(0.32, 0.26, 0.32), IRON)
	_box(anvil + Vector3.UP * 0.97, Vector3(0.87, 0.18, 0.4), IRON)
	_barrel(Vector3(-2.05, 0, 0.92))


func _market() -> void:
	for i in 9:
		var color := Color("327c73") if i % 2 == 0 else Color("f5d490")
		var x := (i - 4) * 0.51
		_box(Vector3(x, 2.36, 0.8), Vector3(0.51, 0.08, 1.8), color, Basis(Vector3.RIGHT, 0.27))
		_box(Vector3(x, 2.0, 1.65), Vector3(0.5, 0.25, 0.07), color)
	for side: int in [-1, 1]:
		_box(Vector3(2.12 * side, 1.05, 1.57), Vector3(0.1, 2.1, 0.1), OAK)
		_box(Vector3(1.37 * side, 0.41, 1.2), Vector3(1.36, 0.85, 0.88), WOOD)
		for i in 3:
			var point := Vector3(side * (0.9 + i * 0.46), 0.82, 1.24)
			var tint: Color = [Color("638977"), Color("a34c5a"), Color("cb963e")][i]
			_post(point, 0.16, 0.21, 0.22, tint)
			_post(point + Vector3.UP * 0.22, 0.21, 0.08, 0.12, tint)
			_post(point + Vector3.UP * 0.34, 0.08, 0.09, 0.1, BRONZE)
	_lantern(Vector3(-1.7, 1.63, 1.77))
	_light(Vector3(-0.62, 1.92, 2.12), FIRE, 4.4, 4.5)


func _barrel(point: Vector3) -> void:
	var models = preload("res://art/models.gd")
	var form := "Barrel2" if point.x < -1 else ("Barrel0" if point.z > 0 else "Barrel1")
	models.place(self, preload("res://art/barrels.glb"), form, _frame * point, _frame.basis)


func _lantern(point: Vector3) -> void:
	_post(point - Vector3.UP * 0.19, 0.14, 0.17, 0.36, LIGHT, 6, true)
	_post(point + Vector3.UP * 0.17, 0.23, 0.07, 0.15, SHADE, 6)
	_post(point - Vector3.UP * 0.26, 0.18, 0.19, 0.08, SHADE, 6)


func _well() -> void:
	_place(landmark(STAIRS), PI / 4)
	for i in range(2, 15):
		var angle := TAU * i / 16
		var axis := Vector3(sin(angle), 0, cos(angle))
		var rotation := Basis(Vector3.UP, angle)
		var broken := i == 2 or i == 14
		for row in (1 if broken else 3):
			var stone := axis * 1.18 + Vector3.UP * (0.12 + 0.25 * row)
			_box(stone, Vector3(0.47, 0.244, 0.42), STONE, rotation)
		if not broken:
			_box(axis * 1.18 + Vector3.UP * 0.84, Vector3(0.48, 0.16, 0.53), PLASTER, rotation)
	for i in 7:
		var depth := Vector3(0, -0.058 - i * 0.045, 1.31 - i * 0.23)
		_box(depth, Vector3(1.28, 0.12, 0.22), STONE.darkened(i * 0.12))
		_box(depth + Vector3(0, 0.066, 0.08), Vector3(1.25, 0.015, 0.035),
			BRONZE.darkened(i * 0.09), Basis.IDENTITY, true)
	for side: int in [-1, 1]:
		var foot := Vector3(side * 1.15, 0.88, 0)
		_box(foot + Vector3.UP * 0.85, Vector3(0.22, 1.7, 0.22), OAK)
		for y in [0.15, 1.45]:
			_box(foot + Vector3.UP * y, Vector3(0.255, 0.13, 0.255), BRONZE)
		_beam(foot + Vector3.UP * 1.0, Vector3(0.55 * side, 2.47, 0), 0.13, WOOD)
		for i in 4:
			var rubble := Vector3(side * (0.85 + _rng.randf() * 0.55), 0.1, 0.95 + i * 0.19)
			_box(rubble, Vector3(0.35, 0.23, 0.22), STONE, Basis(Vector3.UP, i + 0.4))
	_box(Vector3(0, 2.53, 0), Vector3(2.94, 0.24, 0.29), WOOD)
	_box(Vector3(0, 2.54, 0), Vector3(0.51, 0.32, 0.34), BRONZE)
	_box(Vector3(0, 2.54, 0.19), Vector3(0.21, 0.21, 0.06), IRON, Basis(Vector3.BACK, PI / 4))
	_beam(Vector3(0.8, 2.52, 0), Vector3(0.8, 1.74, 0), 0.045, WOOD)
	_post(Vector3(0.8, 1.42, 0), 0.15, 0.21, 0.34, WOOD)
	_light(Vector3(0, 1.08, 0.55), Color("57f1dc"), 2.7, 3.6)
	_bronze_dust()
	_plaque()


func _plaque() -> void:
	_memorial.name = "Memorial"
	_memorial.transform = _frame
	_memorial.hide()
	add_child(_memorial)
	var plate := MeshInstance3D.new()
	var board := BoxMesh.new()
	board.size = Vector3(2.07, 0.62, 0.09)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("613819")
	board.material = bronze
	plate.mesh = board
	plate.position = Vector3(0, 1.65, 0.31)
	_memorial.add_child(plate)
	var names := Label3D.new()
	names.text = "MARA  ·  VEIT\nILSE  ·  JON"
	names.font_size = 34
	names.pixel_size = 0.008
	names.modulate = Color("ffe6a5")
	names.position = plate.position + Vector3.BACK * 0.055
	_memorial.add_child(names)


func _bronze_dust() -> void:
	_motes.name = "BronzeDust"
	_motes.transform = _frame
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://art/bronze_dust.gdshader")
	glow.set_shader_parameter("light_color", LIGHT)
	_motes.material_override = glow
	var dust := MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	dust.use_custom_data = true
	dust.mesh = _cube
	dust.instance_count = 16
	for i in dust.instance_count:
		var start := Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf(), _rng.randf_range(0, 1.25))
		dust.set_instance_custom_data(i, Color(start.y, 0, 0))
		start.y = 0.0
		dust.set_instance_transform(i, Transform3D(Basis.IDENTITY, start))
	_motes.multimesh = dust
	_motes.custom_aabb = AABB(Vector3(-0.7, 0, 0), Vector3(1.4, 1.5, 1.25)).grow(0.05)
	add_child(_motes)


func _person(role: Vector2, angle: float) -> void:
	const Resident = preload("res://art/resident.gd")
	_place(landmark(role), angle)
	var kind := Resident.Role.ELDER
	if role == SMITH:
		kind = Resident.Role.SMITH
	elif role == MERCHANT:
		kind = Resident.Role.MERCHANT
	var person := Resident.new().model(kind)
	person.transform = _frame
	if role == MERCHANT:
		person.scale = Vector3.ONE * 0.95
	add_child(person)
	if role == RESIDENT:
		var lamp := Resident.STAFF + Vector3.UP * 1.443
		_lamp_spot = _frame * lamp
		_post(lamp - Vector3.UP * 0.122, 0.089, 0.101, 0.242, LIGHT, 8, true)
		_post(lamp - Vector3.UP * 0.158, 0.062, 0.121, 0.058, BRONZE)
		_post(lamp + Vector3.UP * 0.121, 0.136, 0.04, 0.09, SHADE)
		for i in 4:
			var post := lamp + Vector3.BACK.rotated(Vector3.UP, i * PI / 2) * 0.101
			_post(post - Vector3.UP * 0.125, 0.012, 0.012, 0.25, SHADE)
		_light(lamp + Vector3(0.17, 0.11, 0.085), FIRE, 1.45, 3.65)
