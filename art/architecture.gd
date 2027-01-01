extends RefCounted

# Die Außenkante des Bodens liegt bei z = 0. Die Baugruppen nutzen
# Wandkoordinaten, damit dasselbe Profil auch an der linken Wand passt.
const Outcrop = preload("res://art/outcrop.gd")
const Cobweb = preload("res://art/cobweb.gd")
const STONE := Color("95806a")
const PALE := Color("b8a58d")
const SHADE := Color("453b31")
const IRON := Color("373336")
const STEEL := Color("847974")
const OAK := Color("896041")
const BRASS := Color("b08957")

var _room
var _wall: Transform3D
var _rng: RandomNumberGenerator
var _weather: RandomNumberGenerator
var _profiles := Parts.new()
var _rocks := Parts.new()
var _webs := Parts.new()


class Parts:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []

	func add(placement: Transform3D, tint: Color) -> void:
		transforms.append(placement)
		colors.append(tint.srgb_to_linear())

	func build(parent: Node3D, mesh: Mesh, material: Material) -> MultiMeshInstance3D:
		var batch := MultiMesh.new()
		batch.mesh = mesh
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i, transforms[i])
			batch.set_instance_color(i, colors[i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = batch
		group.material_override = material
		parent.add_child(group)
		return group


func _init(room, origin: Vector3, frame: Basis) -> void:
	_room = room
	_wall = Transform3D(frame, origin)
	_rng = room._rng
	_weather = room._weather


func build(length: int) -> void:
	_block(Vector3(length * 0.5, 0.17, -0.42), Vector3(length, 0.34, 0.9), IRON)
	match _room._depth:
		0: _arcade(length)
		1: _tunnel(length)
		2: _smelter(length)
	if not _profiles.transforms.is_empty():
		var shaft := CylinderMesh.new()
		shaft.radial_segments = 32
		shaft.rings = 0
		shaft.height = 1.0
		_profiles.build(_room, shaft, _room._masonry)
	if not _rocks.transforms.is_empty():
		_rocks.build(_room, _room.Models.mesh(_room.Mine.MINING, "Rock"), _room._masonry)
	if not _webs.transforms.is_empty():
		Cobweb.mount(_room, _webs)


func _web(x: float, y: float, z: float, reach: float, rise: float) -> void:
	var at := Vector3(x, y, z)
	var drop := _weather.randf_range(0.79, 1.64)
	var frame := Basis(Vector3(reach, rise, 0), Vector3.UP * drop, Vector3.BACK)
	_webs.add(_wall * Transform3D(frame, at), Color.WHITE)


func _block(at: Vector3, size: Vector3, tint: Color, tilt := 0.0) -> void:
	_room._stone(_wall * at, size, tint, _wall.basis * Basis(Vector3.BACK, tilt))


func _rod(a: Vector3, b: Vector3, radius: float, tint: Color) -> void:
	var turn := Basis(Quaternion(Vector3.UP, a.direction_to(b)))
	var size := Vector3(radius * 2, a.distance_to(b), radius * 2)
	_profiles.add(_wall * Transform3D(turn * Basis.from_scale(size), a.lerp(b, 0.5)), tint)


func _arcade(length: int) -> void:
	var bays := roundi(length / 3.25)
	var span := (length - 0.74) / bays
	# Zurückgesetztes Mauerwerk mit versetzten Fugen und ausgebrochener Krone.
	for row in 9:
		var x := 0.0
		while x < length - 0.01:
			var width := _rng.randf_range(0.82, 1.48)
			if length - x < width + 0.36:
				width = length - x
			if row < 8 or _rng.randf() > 0.39:
				var p := Vector3(x + width * 0.5, row * 0.38 + 0.51, _rng.randf_range(-0.74, -0.69))
				var tint := STONE.darkened(_rng.randf_range(0.11, 0.38))
				var loose: bool = not _room.lighting.original and _weather.randf() < 0.21
				if loose:
					p.z += _weather.randf_range(-0.15, 0.12)
				var gap := 0.055 if loose else 0.009
				_block(p, Vector3(width - gap, 0.374, 0.52), tint,
					_weather.randf_range(-0.095, 0.095) if loose else 0.0)
			x += width
	for row: float in [0.41, 2.12]:
		_block(Vector3(length / 2.0, row, -0.41), Vector3(length, 0.14, 0.31), STONE)
	for i in bays + 1:
		_column(0.37 + i * span)
	var pattern := _rng.randi_range(0, 2)
	for i in bays:
		var center := Vector3(0.37 + (i + 0.5) * span, 0, 0)
		arch(center + Vector3(0, 2.24, -0.215), "Arcade", (span * 0.5 - 0.12) / 1.5)
		_niche(center, (pattern + i) % 3)
		if not _room.lighting.original and _weather.randf() < 0.39:
			_broken_cornice(center.x, span)
		else:
			_cornice(center.x, span)
		if not _room.lighting.original and _weather.randf() < 0.58:
			var side := 1 if _weather.randi() % 2 else -1
			var radius := span * 0.5 - 0.18
			_web(center.x - side * radius, 2.26, 0.012, side * radius * 0.63, radius * 0.91)


func _broken_cornice(x: float, span: float) -> void:
	# Beiderseits der Bresche bleiben versetzte Stümpfe über dem Rundbogen stehen.
	for side: int in [-1, 1]:
		var width := span * _weather.randf_range(0.14, 0.41)
		var start := x + side * span * 0.5
		_block(Vector3(start - side * width * 0.5, 3.64, -0.46),
			Vector3(width, 0.32, 0.64), SHADE)
		_block(Vector3(start - side * width * 0.38, 3.79, -0.43),
			Vector3(width * 0.76, 0.15, 0.73), STONE, side * 0.12)
		for i in 6:
			var at := Vector3(start - side * width * _weather.randf_range(0.28, 1.0), 3.76, -0.25)
			_shard(at, 0.32)
	_collapse(x)


func _shard(at: Vector3, size: float) -> void:
	var turn := Basis(Vector3.BACK, _weather.randf_range(-0.76, 0.76))
	var span := Vector3(size, size * 0.85, minf(size, 0.4))
	_room._model(_room.HALLS, "Rubble", _wall * at, _wall.basis * turn * Basis.from_scale(span),
		STONE.darkened(_weather.randf_range(0.04, 0.58)).linear_to_srgb())


func _collapse(x: float) -> void:
	# Schwere Brocken gegen den Sockel, hinter der Grenze des Laufwegs.
	for i in 19:
		var offset := _weather.randf_range(-0.93, 0.93)
		var size := _weather.randf_range(0.17, 0.63)
		# Das schmalste Ofenjoch ist zwei Meter breit, auch direkt neben dem Portal.
		if _room._depth == _room.FOUNDRY:
			offset *= 1.0 - size * 0.68
		var height := 0.08 + _weather.randf_range(0.0, 0.39) * (1.0 - absf(offset))
		_shard(Vector3(x + offset, height, minf(0.14, size * 0.36)), size)


func _cornice(x: float, span: float) -> void:
	# Der Zahnfries über den Bögen wirft eine zweite, schmale Schattenkante.
	_block(Vector3(x, 3.68, -0.46), Vector3(span, 0.38, 0.64), SHADE)
	_block(Vector3(x, 3.91, -0.39), Vector3(span, 0.13, 0.81), STONE)
	_block(Vector3(x, 3.55, -0.23), Vector3(span, 0.09, 0.41), PALE)
	var count := roundi(span / 0.24)
	for i in count:
		var at := x + ((i + 0.5) / count - 0.5) * span
		_block(Vector3(at, 3.76, -0.14), Vector3(0.13, 0.19, 0.25), STONE)
	# Die kleine Raute am Schlussstein wiederholt das Glockensiegel.
	_block(Vector3(x, 3.55, 0.005), Vector3(0.32, 0.32, 0.11), IRON, PI / 4)
	_block(Vector3(x, 3.55, 0.068), Vector3(0.18, 0.18, 0.04), BRASS, PI / 4)


func _column(x: float) -> void:
	_room._model(_room.HALLS, "ArcadeColumn", _wall * Vector3(x, 0, -0.24), _wall.basis)


func arch(spring: Vector3, part: StringName, scale_xy := 1.0, scale_z := 1.0) -> void:
	# Die Farbwahl der 17 Keilsteine ist jetzt im Modell enthalten.
	# Die nachfolgenden Raumdetails behalten ihre Positionen beim selben Seed.
	for i in 17:
		_rng.randf()
	var frame := Basis.from_scale(Vector3(scale_xy, scale_xy, scale_z))
	_room._model(_room.HALLS, part, _wall * spring, _wall.basis * frame)


func _niche(at: Vector3, pattern: int) -> void:
	for i in 9:
		_rng.randf()
	_room._model(_room.HALLS, ["Grille", "Votive", "Seal"][pattern], _wall * at, _wall.basis)
	for i in _rng.randi_range(2, 5):
		var foot := at + Vector3(0.62 - i * 0.088, 0.6, 0.024)
		var height := _rng.randf_range(0.07, 0.30)
		var wax := _wall.basis * Basis.from_scale(Vector3(1, height / 0.2, 1))
		_room._model(_room.FIXTURES, "Candle", _wall * foot, wax)
		_room._model(_room.FIXTURES, "WickLight", _wall * (foot + Vector3.UP * height), _wall.basis)


func _tunnel(length: int) -> void:
	# Die Bruchkanten folgen mächtigen, teils verkippten Salzschichten.
	for i in length:
		var rise := _rng.randf_range(2.6, 4.65)
		var behind := Vector3(i + 0.5, rise * 0.5, -0.98)
		_block(behind, Vector3(1, rise, 1.2), Color("4e4b46"))
		var x := i + 0.5
		var span := minf(_rng.randf_range(1.3, 2.92), 2 * minf(x, length - x))
		var y := 0.0
		while y < rise:
			var height := _rng.randf_range(0.35, 1.29)
			var point := Vector3(x, y + height * 0.36, -0.72)
			var size := Vector3(span, height * 2.31, _rng.randf_range(1.33, 1.52))
			var tint := Color("615950").lightened(_rng.randf_range(0.0, 0.25))
			_rocks.add(_wall * Transform3D(Outcrop.cut(_rng, size), point), tint)
			y += height * 0.74
		for j in _rng.randi_range(2, 6):
			var foot := Vector3(x + _rng.randf_range(-0.16, 0.16), _rng.randf_range(0.32, 1.28), -0.42)
			var size := Vector3(0.67, _rng.randf_range(0.42, 0.99), 0.95)
			_room._model(_room.Mine.MINING, "Crystal", _wall * foot,
				_wall.basis * Outcrop.cut(_rng, size), Color("baccce"))
	var bays := roundi(length / 3.8)
	for i in bays:
		_support((i + 0.5) * length / bays, float(length) / bays)


func _support(x: float, span: float) -> void:
	var height := _rng.randf_range(2.47, 3.4)
	var broken: bool = not _room.lighting.original and _weather.randf() < 0.4
	var top := Vector3(x, height, -0.16)
	var half := span * 0.5 - 0.42
	_block(top, Vector3(span - 0.07, 0.32, 0.42), OAK)
	for i in 4:
		var plank := top + Vector3(0, -0.25 * i - 0.27, -0.39)
		var scale := Basis.from_scale(Vector3(1.39, span - 0.43, 1.9))
		var tint := Color.WHITE.darkened(_rng.randf_range(0.18, 0.46))
		if broken and i >= 2:
			plank += Vector3(-0.22, -0.42, 0.41)
			scale = Basis.from_scale(Vector3(1.39, span * 0.68, 1.9))
		var tilt := 0.56 if broken and i >= 2 else 0.0
		_room._model(_room.Mine.MINING, "Plank", _wall * plank,
			_wall.basis * Basis(Vector3.BACK, PI / 2 + tilt) * scale, tint)
	for side: int in [-1, 1]:
		var post := top + Vector3.RIGHT * side * half
		var angle := -side * _rng.randf_range(0.016, 0.06)
		var foot := post - Vector3.UP.rotated(Vector3.BACK, angle) * height
		var turn := Basis(Vector3.BACK, angle) * Basis.from_scale(Vector3(1, height / 3, 1))
		_room._model(_room.HALLS, "PitPost", _wall * foot, _wall.basis * turn)
		var brace := post + Vector3(-side * 0.38, -0.46, 0.04)
		_block(brace, Vector3(0.23, 1.23, 0.24), OAK, side * 0.79)
		for i in 3:
			var knot := post + Vector3((-0.57 + i * 0.062) * side, 0, 0)
			_block(knot, Vector3(0.05, 0.38, 0.46), BRASS)
	var sag := _rng.randf_range(0.47, 0.82)
	var previous := top + Vector3(-half, 0, 0.21)
	for i in range(1, 13):
		var t := i / 6.0 - 1
		var point := top + Vector3(half * t, sag * (t * t - 1), 0.21)
		_rod(previous, point, 0.027, BRASS)
		previous = point
	var turn := Basis.IDENTITY
	if broken:
		_collapse(x)
		_web(x - half + 0.09, height, 0.06, half * 0.93, 0.0)
		turn = Basis(Vector3.BACK, 0.53)
	# Die Lampe dreht sich am tiefsten Punkt des Seils in Wandkoordinaten.
	var lamp := top + Vector3(0, -sag, 0.21) - turn.y * 0.24
	var frame := _wall.basis * turn.scaled(Vector3.ONE * 0.76)
	_room._model(_room.FIXTURES, "Pendant", _wall * lamp, frame)
	if not broken and _room.lighting.fire_power > 0:
		_room._model(_room.FIXTURES, "Glass", _wall * lamp, frame, _room.EMBER.linear_to_srgb())


func _smelter(length: int) -> void:
	for i in length:
		var x := i + 0.5
		var at := _wall * Vector3(x, 0, 0)
		if _in_belfry(at, 2.0):
			continue
		_block(Vector3(x, 1.62, -0.72), Vector3(0.992, 3.24, 0.52), IRON)
		_block(Vector3(x, 0.34, -0.37), Vector3(0.988, 0.25, 0.79), STEEL)
		_block(Vector3(x, 3.23, -0.43), Vector3(1, 0.18, 0.57), STEEL)
		# Die Verbindungsleitung läuft über der Feueröffnung und unter der Haube.
		_room._model(_room.Foundry.CASTING, "Conduit", _wall * Vector3(x, 2.84, -0.155), _wall.basis)
	var bays := floori(length / 2.0)
	var pattern := _rng.randi_range(0, 1)
	for i in bays:
		var x := (i + 0.5) * length / bays
		var anchor := _wall * Vector3(x, 0, -0.15)
		if _in_belfry(anchor, 3.0):
			continue
		if not _room._hall and _room._stair_center.y < 0 and absf(anchor.z - _room._area.position.y) < 0.2 \
				and absf(anchor.x - _room._stair_center.x) < 1.95:
			continue
		if (i + pattern) % 2:
			_room._casting_mould(anchor, _wall.basis)
			_pipe(x)
		else:
			var dead: bool = not _room.lighting.original and _weather.randf() < 0.32
			_room._furnace(anchor, _wall.basis, dead)
			if dead:
				_collapse(x)


func _in_belfry(point: Vector3, margin: float) -> bool:
	return _room._chamber and not _room._hall and absf(point.x - _room.YOKE.x) < 0.21 \
		and absf(point.z - _room.YOKE.z) < margin


func _pipe(x: float) -> void:
	var high := _rng.randf_range(3.41, 4.33)
	var frame := _wall.basis * Basis.from_scale(Vector3(1, high / 3.83, 1))
	_room._model(_room.Foundry.CASTING, "Pipe", _wall * Vector3(x, 0, 0), frame)
