extends "res://art/village_parts.gd"

const OAK := Color("755846", 0.23)
const BEAM := Color("524338", 0.23)
const SLATE := Color("575552", 0.6)
const STONE := Color("94816f")
const BRICK := Color("995f49")
const TRIM := Color("b8ad99")
const DARK := Color("443e39")
const EAVES := 2.68
const DOOR := 2.16

var _random := RandomNumberGenerator.new()


func _init(id: String) -> void:
	name = id
	_random.seed = id.hash()


func finish() -> void:
	var material := Ashlar.material(preload("res://art/weathered.gdshader"))
	var blocks := _boxes.build(self, Ashlar.build(), material)
	blocks.name = "Blocks"
	# Feste Grenzen für die komplette Baugruppe vor dem ersten Renderdurchlauf.
	var stone := blocks.multimesh.mesh.get_aabb()
	var bounds := _boxes.transforms[0] * stone
	for placement in _boxes.transforms:
		bounds = bounds.merge(placement * stone)
	blocks.custom_aabb = bounds
	_boxes = Architecture.Parts.new()
	_finish()


func _aged(color: Color) -> Color:
	var wear := _random.randf_range(0.51, 1.16)
	return Color(color.r * wear, color.g * wear, color.b * wear, color.a)


func _wall(x: float, z: float, width: float, rows: int, rough := false) -> void:
	for row in rows:
		var left := x - width * 0.5
		var right := x + width * 0.5
		while left < right - 0.02:
			var size := _random.randf_range(0.36, 0.87)
			if right - left < size + 0.26:
				size = right - left
			if not rough or row + _random.randf_range(0, 2.5) < rows:
				var at := Vector3(left + size * 0.5, 0.15 + row * 0.3, z)
				var skew := sin(left * 37.2 + row * 1.53) if rough else 0.0
				at.z += skew * 0.066
				_box(at, Vector3(size - 0.008, 0.3, _random.randf_range(0.47, 0.6)), _aged(STONE),
					Basis.from_euler(Vector3(skew * 0.16, skew * 0.17, _random.randf_range(-0.065, 0.065))))
				if rough and row == rows - 2 and skew > 0.08:
					_box(at + Vector3(0, 0.19, 0.24), Vector3(size * 0.61, 0.19, 0.34), STONE,
						Basis.from_euler(Vector3(skew * 0.52, -0.17, 0.12)))
			left += size


func _lancet(at: Vector3, radius: float, depth: float) -> void:
	# Zwei Kreisbögen laufen über den Kämpfern zur Spitze zusammen.
	var crown := at + Vector3.UP * radius * 1.56
	_box(crown, Vector3(0.21 * radius, 0.38 * radius, depth + 0.27), TRIM)
	_box(crown + Vector3.UP * radius * 0.33, Vector3(0.39 * radius, 0.35 * radius, depth), STONE)
	var count := ceili(radius * 6.0)
	var step := acos(0.42) / count
	for side: int in [-1, 1]:
		var center := at - Vector3.RIGHT * side * radius * 0.724
		for i in count:
			var angle := (i + 0.5) * step
			var radial := Vector3(side * cos(angle), sin(angle), 0)
			var frame := Basis(Vector3.BACK, side * angle)
			var block := center + radial * 1.724 * radius
			_box(block, Vector3(0.31 * radius, 1.83 * radius * step, depth), _aged(STONE), frame)
			for edge: int in [-1, 1]:
				var lip := block + radial * radius * 0.131 * edge + Vector3.BACK * depth * 0.5
				_box(lip, Vector3(0.073 * radius, 1.9 * radius * step, 0.17), _aged(TRIM), frame)
			# Ein schmaler Ziegelkranz und die abgebrochene äußere Mauerschale.
			var brick := block + radial * radius * 0.211
			_box(brick, Vector3(0.12 * radius, 1.96 * radius * step, depth), _aged(BRICK), frame)
			var thickness := _random.randf_range(0.19, 0.32) * radius
			var crown_stone := block + radial * (0.25 * radius + thickness * 0.5)
			_box(crown_stone, Vector3(thickness, 2.26 * radius * step, depth * 0.88),
				_aged(STONE), frame * Basis(Vector3.BACK, _random.randf_range(-0.15, 0.15)))
			if i < count * 0.75:
				var course := crown_stone + radial * thickness * 0.85
				_box(course, Vector3(thickness * 0.95, 2.39 * radius * step, depth * 0.73),
					STONE.darkened(0.13 * (i % 3)), frame * Basis(Vector3.BACK, 0.22 * side))


func church() -> void:
	for bay in 2:
		var z := -5.05 - 3.8 * bay
		var x := 3.92 + 0.39 * bay
		var radius := 2.12 - 0.87 * bay
		var rise := 3.0 - 1.5 * bay
		_lancet(Vector3(x, rise, z), radius, 0.79)
		for side: int in [-1, 1]:
			var foot := Vector3(x + side * radius, 0, z)
			_contact(foot, 3.25, 2.95)
			for i in (10 - bay * 5):
				_box(foot + Vector3.UP * (i * 0.3 + 0.15), Vector3(0.81, 0.3, 0.91), _aged(STONE))
				for j in 2:
					_box(foot + Vector3(0.45 * side, i * 0.3 + j * 0.15 + 0.075, 0.29),
						Vector3(0.37 - 0.07 * j, 0.15, 0.33), _aged(BRICK))
				for rib: int in [-1, 1]:
					_box(foot + Vector3(0.28 * rib, i * 0.3 + 0.15, 0.49),
						Vector3(0.145, 0.3, 0.22), _aged(TRIM))
			for y: float in [0.19, 0.49, rise - 0.16]:
				_box(foot + Vector3.UP * y, Vector3(1.11, 0.25, 1.23), _aged(TRIM))
			_wall(foot.x + side * 0.91, z, 1.13, 17 - 8 * bay, true)
			_wall(foot.x + side * 1.82, z, 0.76, 8 - 3 * bay, true)
			if bay == 0:
				_wall(foot.x + side * 1.52, z, 0.41, 15, true)
				_wall(foot.x + side * 0.93, z + 0.42, 0.65, 12, true)
				_wall(foot.x + side * 0.93, z + 0.77, 0.71, 4, true)
	for i in 4:
		_box(Vector3(3.92, i * 0.13, -3.41 - i * 0.4), Vector3(3.91, 0.19, 0.48), _aged(STONE))
	for i in 7:
		for j in 8:
			var tile := Vector3(2.12 + i * 0.6, 0.28, -5.23 - j * 0.63)
			_box(tile, Vector3(0.596, 0.33, 0.625), _aged(STONE))
	_beam(Vector3(5.42, 0.17, -3.51), Vector3(7.04, 1.0, -4.59), 0.28, BEAM)
	for i in 34:
		var at := Vector3(6.39 + _random.randf_range(-0.91, 0.93), 0.12, -4.02 + _random.randf_range(-0.57, 0.42))
		_box(at, Vector3(0.42, 0.36, 0.34), _aged(STONE), Basis.from_euler(at * 9.2))
	# Mauerreste des Seitenschiffs und ein geborstenes Fenster im Vordergrund.
	for window in [Vector3(-1.68, 0, -11.2), Vector3(8.86, 0, -8.8), Vector3(-7.65, 0, 7.84)]:
		_place(Vector2(window.x, window.z), 0.32 if window.z > 0 else -0.13)
		_wall(0, 0, 3.61, 3)
		for x: float in [-1.34, 1.34]:
			_wall(x, 0, 0.92, 8)
		_lancet(Vector3(0, 2.4, 0), 0.96, 0.58)
		_wall(2.31, 0, 1.06, 5, true)
		for side: int in [-1, 1]:
			var frame := Vector3(0.94 * side, 1.65, 0.29)
			_box(frame, Vector3(0.15, 1.53, 0.17), TRIM)
			_box(frame + Vector3.UP * 0.72, Vector3(0.33, 0.13, 0.28), STONE)
		_box(Vector3(0, 0.92, 0.06), Vector3(2.23, 0.14, 0.69), TRIM)


func stairs(center: Vector2) -> void:
	_place(center)
	var weathered := Models.Sculpture.raiment()
	weathered.set_shader_parameter("weathered", true)
	weathered.set_shader_parameter("fill", 0.13)
	Models.place(self, preload("res://art/square.glb"), "CryptArch",
		_frame * Vector3(0, 0, -1.14), Basis.IDENTITY, weathered)
	var bone := Basis(Vector3.RIGHT, -0.36) * Basis(Vector3.UP, -0.32)
	Models.place(self, preload("res://art/ossuary.glb"), "Ossuary_07",
		_frame * Vector3(0, 2.76, -0.36), bone.scaled(Vector3.ONE * 2.36), weathered)
	# Die letzten Stufen liegen unter dem Bogen. Das Tageslicht erreicht nur die ersten.
	for i in 12:
		var at := Vector3(0, -0.022 - i * 0.144, 1.21 - i * 0.277)
		var worn := clampf(0.08 + i * 0.096, 0, 0.96)
		var split := _random.randf_range(-0.74, 0.74)
		for side: int in [-1, 1]:
			var x := 0.5 * (split + side * 1.15)
			var width := 1.14 - side * split
			_box(at + Vector3(x, -0.114, 0), Vector3(width, 0.22, 0.29), _aged(STONE).darkened(worn))
			_box(at + Vector3(x, 0.0, -0.108), Vector3(width, 0.032, 0.064), TRIM.darkened(worn))
	for side: int in [-1, 1]:
		for i in 7:
			var at := Vector3(1.31 * side, 0, 1.097 - i * 0.484)
			_box(at - Vector3.UP * 0.92, Vector3(0.47, 1.88, 0.49), DARK)
			for row in (1 + i / 2):
				_box(at + Vector3.UP * (0.13 + row * 0.26), Vector3(0.46, 0.26, 0.48), _aged(STONE))
			_box(at + Vector3.UP * (0.33 + (i / 2) * 0.26), Vector3(0.59, 0.15, 0.49), _aged(TRIM))
		var pier := Vector3(1.32 * side, 0, 1.09)
		_box(pier + Vector3.UP * 0.4, Vector3(0.58, 0.8, 0.6), DARK)
		for y: float in [0.09, 0.71, 0.84]:
			_box(pier + Vector3.UP * y, Vector3(0.69, 0.11, 0.69), _aged(STONE))
		_post(pier + Vector3.UP * 0.89, 0.248, 0.033, 0.42, DARK, 6)
	# Tief im Schacht schließt die Silhouette des Gewölbes den Blick ab.
	for i in range(-10, 11):
		var x := i * 0.118
		var top := 0.92 + sqrt(4.0 - pow(absf(x) + 0.68, 2))
		_box(Vector3(x, top * 0.5 - 1, -1.91), Vector3(0.127, 2 + top, 0.2), Color("08060a"))
	var breath := MeshInstance3D.new()
	breath.name = "Breath"
	var cloud := QuadMesh.new()
	cloud.size = Vector2(2.28, 2.53)
	var vapor := ShaderMaterial.new()
	vapor.shader = preload("res://art/crypt_breath.gdshader")
	vapor.set_shader_parameter("grain", Ashlar.grain())
	cloud.material = vapor
	breath.mesh = cloud
	breath.position = _frame * Vector3(0, 0.47, -0.84)
	breath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(breath)


func cottage(at: Vector2, angle: float, width: float, depth: float, damage: float, open := false) -> void:
	_place(at, angle)
	var half := width * 0.5
	_contact(_frame * Vector3(0, 0, -depth * 0.39), width * 1.65, depth * 2.3, _frame.basis)
	_wall(0, -depth, width, 9)
	for side: int in [-1, 1]:
		var edge := half * side
		for i in 4:
			var post := Vector3(edge, 0, -depth * i / 3.0)
			_beam(post, post + Vector3.UP * EAVES, 0.19, BEAM)
		for j in (3 if open else 9):
			_box(Vector3(edge, 0.15 + j * 0.3, -depth * 0.5), Vector3(0.17, 0.29, depth), _aged(OAK))
		_beam(Vector3(edge, 0.33, -depth * 0.48), Vector3(edge, EAVES, 0), 0.15, BEAM)
		if not open:
			_wall(side * (half + 0.65) * 0.5, 0, half - 0.65, 3)
			var sill := Vector3(side * (0.65 + 0.625 * (half - 0.65)), 1.28, 0.11)
			_box(sill, Vector3((half - 0.65) * 0.72, 0.082, 0.28), OAK)
			if side * angle > 0:
				_beam(sill + Vector3(-0.37, 0.21, 0.05), sill + Vector3(0.31, 0.47, 0.05), 0.11, BEAM)
				_beam(sill + Vector3(-0.41, 0.84, 0.05), sill + Vector3(0.29, 0.73, 0.05), 0.13, OAK)
			for i in 8:
				var pos := Vector3(side * (0.65 + (half - 0.65) * (i + 0.5) / 8.0), 1.76, 0)
				var shutter := i in [3, 4, 5, 6]
				if not shutter or _random.randf() > damage:
					_box(pos, Vector3((half - 0.65) / 8.0 - 0.01, 1.79, 0.16),
						_aged(OAK) if not shutter else _aged(BEAM), Basis(Vector3.BACK, 0.048 if shutter else 0.0))
			_box(Vector3(side * 0.63, DOOR * 0.5, 0.12), Vector3(0.17, DOOR, 0.27), BEAM)
			_box(Vector3(side * (half + 0.65) * 0.5, 1.02, 0.19), Vector3(half - 0.47, 0.13, 0.21), OAK)
			_beam(Vector3(side * half, 1.01, 0.17), Vector3(side * 0.78, 2.39, 0.17), 0.13, BEAM)
		else:
			_beam(Vector3(edge, 1.78, 0), Vector3(edge - side * 0.74, EAVES, 0), 0.15, BEAM)
	if not open:
		_box(Vector3(0, DOOR + 0.11, 0.06), Vector3(1.59, 0.22, 0.36), BEAM)
		_box(Vector3(0, 1.14, -0.75), Vector3(1.61, 2.34, 0.15), Color("171516"))
		for i in 3:
			_box(Vector3(-0.49 + 0.18 * i, 1.0, 0.04), Vector3(0.17, 2.01, 0.1), _aged(OAK))
		for y: float in [0.46, 1.59]:
			_box(Vector3(-0.31, y, 0.12), Vector3(0.55, 0.09, 0.07), DARK)
	_box(Vector3(0, EAVES, 0), Vector3(width + 0.4, 0.24, 0.27), BEAM)
	_roof(half, depth, damage)
	if (open and absf(angle) > 0.2) or (not open and damage > 0.72):
		_chimney(Vector3(-0.56 * half, EAVES + 0.23 * half, -depth * 0.37))
	if open and damage > 0.5:
		for i in 7:
			var foot := Vector3(half * 0.67 - i * 0.25, 0, -0.35 - 0.11 * sin(i))
			var end := foot + Vector3(0.78 - 0.045 * i, 1.12 + 0.51 * cos(i * 2.4), -0.83)
			_beam(foot, end, 0.18, BEAM if i % 2 else OAK)


func _chimney(at: Vector3) -> void:
	for row in 11:
		var level := at + Vector3(0.008, 0.157, -0.005) * row
		for i in 4:
			if row == 10 and i == 2:
				continue
			var frame := Basis(Vector3.UP, i * PI / 2)
			var brick := Vector3(0.073 if row % 2 else -0.073, 0, 0.224)
			var tint := BRICK.darkened(0.22 * (i % 2) + 0.21 * row / 10.0)
			_box(level + frame * brick, Vector3(0.442, 0.154, 0.148), tint, frame)
		if row == 8:
			_box(level, Vector3(0.74, 0.105, 0.74), DARK)


func _roof(half: float, depth: float, damage: float) -> void:
	var rise := half * 0.76
	var peak := Vector3(0, EAVES + rise, 0)
	var count := ceili((depth + 0.8) / 0.38)
	var spacing := (depth + 0.8) / count
	var pitch := atan2(rise, half)
	var rows := ceili((half + 0.35) / cos(pitch) / 0.27)
	_beam(peak + Vector3.BACK * 0.54, peak - Vector3.BACK * (depth + 0.45), 0.22, BEAM)
	for side: int in [-1, 1]:
		var tilt := Basis(Vector3.BACK, -side * pitch)
		var down := tilt.x * side
		for i in range(0, count + 1, 2):
			var start := peak + Vector3.BACK * (0.41 - i * spacing)
			var span := 0.27 * rows
			if i > 0 and _random.randf() < damage * 0.38:
				span *= 0.65
			_beam(start, start + down * span, 0.16, _aged(OAK))
		for row in rows:
			var rib := peak + down * (row * 0.27) + tilt.y * 0.087
			if row % 2 == 0 or _random.randf() > damage:
				_beam(rib + Vector3.BACK * 0.45, rib - Vector3.BACK * (depth + 0.41), 0.084, BEAM)
			for col in count:
				var hole := Vector2(float(col) / count - 0.4, float(row) / rows - 0.5)
				if _random.randf() < damage * 0.2 or hole.length() < damage * (0.41 + _random.randf() * 0.22):
					continue
				var at := rib + tilt.y * 0.096 + down * _random.randf_range(0.11, 0.16)
				at.z += 0.4 - (col + 0.34 + 0.41 * (row % 2)) * spacing
				var frame := tilt * Basis(Vector3.BACK, side * _random.randf_range(0.11, 0.21))
				_box(at, Vector3(0.384, 0.055, spacing - 0.008), _aged(SLATE), frame)


func outskirts() -> void:
	for point in [Vector3(-5.84, 0, 6.95), Vector3(8.13, 0, 7.57),
			Vector3(-10.2, 0, 8.81), Vector3(-3.31, 0, -7.16)]:
		_place(Vector2(point.x, point.z), point.x * 0.51)
		_wall(0, 0, 3.54, 6, true)
		_wall(1.59, 0, 0.58, 8, true)
		_beam(Vector3(-1.64, 0.19, 0.49), Vector3(0.27, 1.59, 0.22), 0.15, BEAM)
	_place(Vector2.ZERO)
	for at in [Vector3(-1.87, 0, -3.03), Vector3(5.68, 0, -3.47), Vector3(-4.83, 0, 6.38),
			Vector3(4.03, 0, 1.46), Vector3(5.58, 0, 7.82)]:
		_box(at + Vector3.UP * 0.13, Vector3(0.87, 0.26, 0.87), STONE)
		_post(at + Vector3.UP * 0.25, 0.42, 0.37, 0.25, TRIM, 12)
		var height := 0.21 if at.z < 1.5 else 1.34
		_post(at + Vector3.UP * 0.5, 0.28, 0.26, height, STONE, 12)
		for i in 12:
			var rib := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12) * 0.258
			var length := height * (0.91 + 0.12 * sin(i * 2.71))
			_post(at + rib + Vector3.UP * 0.53, 0.052, 0.046, length, _aged(TRIM), 6)
		_contact(at, 2.25, 1.74)
	for i in 18:
		var x := _random.randf_range(-5.6, 0.8) if i < 10 else _random.randf_range(7.7, 11.6)
		var p := Vector3(x, 0, _random.randf_range(-5.26, -3.21))
		var tilt := Basis(Vector3.UP, sin(x) * 0.55) * Basis(Vector3.BACK, sin(i * 3.93) * 0.31)
		_box(p + tilt.y * 0.5, Vector3(0.58, 1.17, 0.22), _aged(STONE), tilt)
		_box(p + tilt.y * 1.1, Vector3(0.41, 0.15, 0.2), STONE, tilt)
		_contact(p, 1.23, 0.73)


func culvert(at: Vector2) -> void:
	# Der Graben verschwindet unter einem gebrochenen Tonnengewölbe.
	_place(at, PI / 2)
	_wall(0, -0.81, 3.91, 8, true)
	_box(Vector3(0, 0.74, -0.46), Vector3(2.21, 1.46, 0.12), Color("171516"))
	for side: int in [-1, 1]:
		_wall(1.48 * side, 0.06, 0.95, 4, true)
		_wall(1.77 * side, 0.51, 0.46, 3, true)
	for i in 13:
		var frame := Basis(Vector3.BACK, PI * (i + 0.5) / 13)
		var block := Vector3(0, 0.65, 0.03) + frame.x * 1.13
		_box(block, Vector3(0.39, 0.3, 1.18), _aged(STONE), frame)
		_box(block + Vector3.BACK * 0.58, Vector3(0.44, 0.27, 0.2), _aged(TRIM), frame)
	for i in range(-4, 5):
		_box(Vector3(0.19 * i, 0.87, 0.19), Vector3(0.052, 1.42, 0.052), DARK)


func lane(side: int) -> void:
	if side < 0:
		cottage(Vector2(-19.89, -1.47), 0.06, 3.48, 4.12, 0.42, true)
		cottage(Vector2(-19.78, -6.31), -0.07, 3.55, 3.86, 0.71)
		cottage(Vector2(-29.36, -4.43), 1.29, 4.21, 3.92, 0.88)
		cottage(Vector2(-28.74, 3.72), 1.53, 5.83, 4.12, 0.62)
		cottage(Vector2(-24.6, -14.73), -0.21, 4.34, 3.72, 0.93)
		_place(Vector2(-15.27, 5.91), -0.29)
	else:
		cottage(Vector2(22.27, -2.52), -0.09, 4.08, 3.74, 0.49)
		cottage(Vector2(16.74, -9.32), 0.21, 5.4, 3.54, 0.78)
		cottage(Vector2(23.61, -8.67), -0.19, 4.92, 3.64, 0.87)
		cottage(Vector2(28.31, 2.74), -1.26, 5.71, 4.23, 0.38, true)
		cottage(Vector2(27.5, 10.02), -1.35, 4.22, 3.78, 0.66)
		_place(Vector2(15.27, 3.48), 0.13)
	# Die niedrigen Mauern lassen den Blick auf die Wege dahinter frei.
	_wall(0, -0.48, 2.34, 4, true)
	_wall(-0.74, 0.27, 0.68, 6, true)
	_wall(0.56, 0.64, 0.59, 3, true)
	_beam(Vector3(-0.86, 1.29, 0.3), Vector3(0.72, 0.32, 0.73), 0.18, BEAM)
	for ruin in [Vector2(12.54, 12.77), Vector2(18.47, 16.25), Vector2(24.14, 15.18),
			Vector2(29, -5.02), Vector2(21.3, -12.98)]:
		_place(Vector2(ruin.x * side, ruin.y), sin(ruin.x) * 0.42)
		_wall(0, 0, 4.6, 5, true)
		_wall(1.37, 0, 1.31, 8, true)
		_wall(-2.51, 0.35, 0.86, 6, true)
