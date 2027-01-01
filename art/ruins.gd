extends "res://art/village_parts.gd"

const OAK := Color("755846", 0.23)
const BEAM := Color("524338", 0.23)
const SLATE := Color("575552", 0.6)
const STONE := Color("94816f")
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
				_box(at, Vector3(size - 0.008, 0.3, _random.randf_range(0.47, 0.6)), _aged(STONE),
					Basis(Vector3.BACK, _random.randf_range(-0.065, 0.065)))
			left += size


func _lancet(at: Vector3, radius: float, depth: float) -> void:
	# Zwei Kreisbögen laufen über den Kämpfern zur Spitze zusammen.
	var crown := at + Vector3.UP * radius * 1.56
	_box(crown, Vector3(0.21 * radius, 0.38 * radius, depth + 0.27), TRIM)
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
				for rib: int in [-1, 1]:
					_box(foot + Vector3(0.28 * rib, i * 0.3 + 0.15, 0.49),
						Vector3(0.145, 0.3, 0.22), _aged(TRIM))
			for y: float in [0.19, 0.49, rise - 0.16]:
				_box(foot + Vector3.UP * y, Vector3(1.11, 0.25, 1.23), _aged(TRIM))
			_wall(foot.x + side * 0.91, z, 1.13, 14 - 7 * bay, true)
			_wall(foot.x + side * 1.82, z, 0.76, 8 - 3 * bay, true)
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
	for i in 9:
		var height := -0.03 - i * 0.095
		var at := Vector3(0, height, 1.18 - i * 0.35)
		_box(at - Vector3.UP * 0.12, Vector3(1.64, 0.24, 0.36), STONE.darkened(i * 0.09))
		_box(at + Vector3(0, 0.01, -0.108), Vector3(1.6, 0.031, 0.075), TRIM.darkened(i * 0.086))
	for side: int in [-1, 1]:
		for i in 6:
			var at := Vector3(0.98 * side, 0, 1.02 - i * 0.57)
			_box(at - Vector3.UP * 0.82, Vector3(0.42, 1.67, 0.58), DARK)
			for row in (2 + i / 2):
				_box(at + Vector3.UP * (0.13 + row * 0.26), Vector3(0.41, 0.26, 0.56), _aged(STONE))
			_box(at + Vector3.UP * (0.6 + (i / 2) * 0.26), Vector3(0.51, 0.15, 0.57), _aged(TRIM))
	_box(Vector3(0, -0.48, -1.83), Vector3(1.68, 2.9, 0.36), Color("171516"))
	for side: int in [-1, 1]:
		_wall(0.95 * side, -1.83, 0.48, 4)
	for i in 9:
		var angle := PI * (i + 0.5) / 9.0
		var point := Vector3(0.78 * cos(angle), 0.61 + 0.52 * sin(angle), -1.52)
		_box(point, Vector3(0.21, 0.295, 0.31), _aged(STONE), Basis(Vector3.BACK, angle))
	for i in 4:
		_box(Vector3(i * 0.57 - 0.855, 1.27, -1.8), Vector3(0.57, 0.18, 0.65), _aged(TRIM))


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
	for point in [Vector3(-5.84, 0, 6.95), Vector3(8.13, 0, 7.57), Vector3(11, 0, 5.79),
			Vector3(-10.2, 0, 6.81), Vector3(-3.31, 0, -7.16), Vector3(13.71, 0, -1.32)]:
		_place(Vector2(point.x, point.z), point.x * 0.51)
		_wall(0, 0, 3.54, 6, true)
		_wall(1.59, 0, 0.58, 8, true)
		_beam(Vector3(-1.64, 0.19, 0.49), Vector3(0.27, 1.59, 0.22), 0.15, BEAM)
	_place(Vector2.ZERO)
	for at in [Vector3(-1.87, 0, -3.03), Vector3(4.91, 0, -1.38), Vector3(-4.83, 0, 6.38),
			Vector3(3.83, 0, 1.35), Vector3(5.58, 0, 7.82)]:
		_box(at + Vector3.UP * 0.13, Vector3(0.87, 0.26, 0.87), STONE)
		_post(at + Vector3.UP * 0.25, 0.42, 0.37, 0.25, TRIM, 12)
		_post(at + Vector3.UP * 0.5, 0.28, 0.26, 0.21 if at.z < 1.4 else 1.34, STONE, 12)
		_contact(at, 2.25, 1.74)
	for i in 18:
		var x := _random.randf_range(-5.6, 0.8) if i < 10 else _random.randf_range(7.7, 11.6)
		var p := Vector3(x, 0, _random.randf_range(-5.26, -3.21))
		var tilt := Basis(Vector3.UP, sin(x) * 0.55) * Basis(Vector3.BACK, sin(i * 3.93) * 0.31)
		_box(p + tilt.y * 0.5, Vector3(0.58, 1.17, 0.22), _aged(STONE), tilt)
		_box(p + tilt.y * 1.1, Vector3(0.41, 0.15, 0.2), STONE, tilt)
		_contact(p, 1.23, 0.73)
