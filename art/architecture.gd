extends RefCounted

# Die Außenkante des Bodens liegt bei z = 0. Die Baugruppen nutzen
# Wandkoordinaten, damit dasselbe Profil auch an der linken Wand passt.
const Outcrop = preload("res://art/outcrop.gd")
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
var _profiles := Parts.new()
var _rocks := Parts.new()


class Parts:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []

	func add(placement: Transform3D, tint: Color) -> void:
		transforms.append(placement)
		colors.append(tint.srgb_to_linear())

	func build(parent: Node3D, mesh: Mesh, material: ShaderMaterial) -> MultiMeshInstance3D:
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


func build(length: int) -> void:
	_block(Vector3(length * 0.5, 0.17, -0.42), Vector3(length, 0.34, 0.9), IRON)
	match _room._depth:
		0: _arcade(length)
		1: _tunnel(length)
		2: _smelter(length)
	if not _profiles.transforms.is_empty():
		var shaft := CylinderMesh.new()
		shaft.radial_segments = 16
		shaft.rings = 0
		shaft.height = 1.0
		_profiles.build(_room, shaft, _room._masonry)
	if not _rocks.transforms.is_empty():
		_rocks.build(_room, Outcrop.mesh(), _room._masonry)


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
				_block(p, Vector3(width - 0.009, 0.374, 0.52), STONE.darkened(_rng.randf_range(0.11, 0.38)))
			x += width
	for row: float in [0.41, 2.12]:
		_block(Vector3(length / 2.0, row, -0.41), Vector3(length, 0.14, 0.31), STONE)
	for i in bays + 1:
		_column(0.37 + i * span)
	var pattern := _rng.randi_range(0, 2)
	for i in bays:
		var center := Vector3(0.37 + (i + 0.5) * span, 0, 0)
		arch(center + Vector3(0, 2.24, -0.215), span * 0.5 - 0.12, 0.24, 0.48)
		_niche(center, (pattern + i) % 3)


func _column(x: float) -> void:
	_block(Vector3(x, 0.46, -0.30), Vector3(0.72, 0.26, 0.72), STONE)
	# Die Trommeln verjüngen sich bis zum Kapitell, darüber ein weit ausladender Kämpfer.
	var foot := Vector3(x, 0.59, -0.24)
	for step: Vector2 in [Vector2(0.08, 0.30), Vector2(0.07, 0.24), Vector2(0.52, 0.20),
			Vector2(0.49, 0.19), Vector2(0.22, 0.18), Vector2(0.065, 0.22),
			Vector2(0.08, 0.235), Vector2(0.065, 0.28), Vector2(0.06, 0.32)]:
		var end := foot + Vector3.UP * step.x
		_rod(foot, end, step.y, PALE if step.y > 0.2 else STONE)
		foot = end
	_block(Vector3(x, 2.29, -0.21), Vector3(0.73, 0.14, 0.67), PALE)
	for side: int in [-1, 1]:
		var curl := Vector3(x + side * 0.22, 2.14, -0.16)
		_rod(curl, curl + Vector3.BACK * 0.24, 0.085, STONE)
		_rod(curl, curl + Vector3.BACK * 0.26, 0.048, PALE)


func arch(spring: Vector3, radius: float, thick: float, depth: float) -> void:
	var count := 17 if radius > 1.0 else 9
	var joint := PI / count
	for i in count:
		var angle := joint * (i + 0.5)
		var normal := Vector3(cos(angle), sin(angle), 0)
		var at := spring + normal * radius
		var key := i * 2 + 1 == count
		var tone := STONE.lightened(_rng.randf_range(0.0, 0.12))
		_block(at, Vector3(thick * (1.42 if key else 1.0), radius * joint, depth), tone, angle)
		var curve := at - normal * (thick * 0.44) + Vector3.BACK * (depth * 0.5)
		_block(curve, Vector3(thick * 0.21, (radius - thick * 0.47) * joint, 0.065), PALE, angle)


func _niche(at: Vector3, pattern: int) -> void:
	var rim := at + Vector3(0, 1.66, -0.305)
	_block(rim - Vector3.UP * 0.52, Vector3(1.05, 1.16, 0.25), SHADE.darkened(0.62))
	_rod(rim - Vector3.BACK * 0.13, rim + Vector3.BACK * 0.122, 0.51, SHADE.darkened(0.62))
	arch(rim, 0.555, 0.13, 0.36)
	for side: int in [-1, 1]:
		_block(rim + Vector3(0.555 * side, -0.56, 0), Vector3(0.13, 1.12, 0.36), STONE)
	_block(at + Vector3(0, 0.52, -0.2), Vector3(1.48, 0.16, 0.51), PALE)
	# Eine vergitterte Grabkammer, ein Totenrelief oder der zerbrochene Verschluss.
	if pattern == 0:
		for i in range(-2, 3):
			var foot := at + Vector3(i * 0.19, 0.59, -0.117)
			_rod(foot, foot + Vector3.UP * (1.53 - i * i * 0.045), 0.024, STEEL)
		for y: float in [0.83, 1.58]:
			_block(at + Vector3(0, y, -0.106), Vector3(1.12, 0.05, 0.045), BRASS)
	elif pattern == 1:
		var head := at + Vector3(0, 1.76, -0.15)
		_rod(head, head + Vector3.BACK * 0.09, 0.242, BRASS)
		_rod(head - Vector3.UP * 0.16, head + Vector3.UP * 0.13, 0.136, PALE)
		for i in range(-3, 4):
			var foot := at + Vector3(i * 0.094, 0.6, -0.08)
			_rod(foot, head + Vector3(i * 0.052, -0.21, 0.08), 0.07, STONE)
		for side: int in [-1, 1]:
			var elbow := at + Vector3(side * 0.245, 1.13, -0.045)
			_rod(elbow, head + Vector3(side * 0.18, -0.23, 0.07), 0.084, PALE)
			_rod(elbow, at + Vector3(side * 0.036, 1.39, 0.002), 0.056, PALE)
	else:
		_block(at + Vector3(-0.18, 1.15, -0.11), Vector3(0.42, 1.13, 0.18), STONE, -0.24)
		_block(at + Vector3(0.19, 0.82, -0.085), Vector3(0.63, 0.31, 0.18), PALE, 0.29)
	for i in _rng.randi_range(2, 5):
		var foot := at + Vector3(0.62 - i * 0.088, 0.6, 0.024)
		var wick := foot + Vector3.UP * _rng.randf_range(0.07, 0.30)
		_rod(foot, wick, 0.034, Color("dcc498"))
		_rod(wick, wick + Vector3.UP * 0.07, 0.021, _room.EMBER)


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
			_rocks.add(_wall * Transform3D(Outcrop.cut(_rng, size), foot), Color("98aaa4"))
	var bays := roundi(length / 3.8)
	for i in bays:
		_support((i + 0.5) * length / bays, float(length) / bays)


func _support(x: float, span: float) -> void:
	var height := _rng.randf_range(2.47, 3.4)
	var top := Vector3(x, height, -0.16)
	var half := span * 0.5 - 0.42
	_block(top, Vector3(span - 0.07, 0.32, 0.42), OAK)
	for i in 4:
		var plank := top + Vector3(0, -0.25 * i - 0.27, -0.39)
		_block(plank, Vector3(span - 0.43, 0.21, 0.08), OAK.darkened(_rng.randf_range(0.18, 0.46)))
	for side: int in [-1, 1]:
		var post := top + Vector3.RIGHT * side * half
		var angle := -side * _rng.randf_range(0.016, 0.06)
		var foot := post - Vector3.UP.rotated(Vector3.BACK, angle) * height
		_block(foot.lerp(post, 0.5), Vector3(0.31, height, 0.36), OAK.darkened(0.12), angle)
		var brace := post + Vector3(-side * 0.38, -0.46, 0.04)
		_block(brace, Vector3(0.23, 1.23, 0.24), OAK, side * 0.79)
		for p: Vector3 in [post, post.lerp(foot, 0.32), foot.lerp(post, 0.21)]:
			_block(p, Vector3(0.37, 0.17, 0.42), IRON, angle)
			_rod(p, p + Vector3.BACK * 0.23, 0.049, STEEL)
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
	var lamp := top + Vector3(0, -sag - 0.24, 0.2)
	_rod(lamp - Vector3.UP * 0.18, lamp + Vector3.UP * 0.18, 0.114, _room.EMBER)
	for edge: int in [-1, 1]:
		_rod(lamp + Vector3.UP * edge * 0.18, lamp + Vector3.UP * edge * 0.24, 0.166, IRON)
	for j in 6:
		var point := lamp + Vector3.BACK.rotated(Vector3.UP, j * TAU / 6) * 0.13
		_rod(point - Vector3.UP * 0.18, point + Vector3.UP * 0.18, 0.016, IRON)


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
		var joint := Vector3(i, 2.84, -0.155)
		_rod(joint, joint + Vector3.RIGHT, 0.133, STEEL)
		_rod(joint + Vector3.RIGHT * 0.01, joint + Vector3.RIGHT * 0.12, 0.19, IRON)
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
			_room._furnace(anchor, _wall.basis)


func _in_belfry(point: Vector3, margin: float) -> bool:
	return _room._chamber and not _room._hall and absf(point.x - _room.YOKE.x) < 0.21 \
		and absf(point.z - _room.YOKE.z) < margin


func _pipe(x: float) -> void:
	var high := _rng.randf_range(3.41, 4.33)
	var finish := Vector3(x - 0.66, high, -0.04)
	var elbow := Vector3(x + 0.33, high, -0.04)
	var start := Vector3(x + 0.74, 0.39, -0.14)
	var bend := Vector3(x + 0.74, high - 0.41, -0.04)
	_rod(start, bend, 0.18, STEEL)
	for t: float in [0.09, 0.6, 0.95]:
		var flange := start.lerp(bend, t)
		_rod(flange, flange + Vector3.UP * 0.08, 0.235, BRASS)
	var previous := bend
	for i in range(1, 7):
		var angle := i * PI / 12
		var point := elbow + Vector3(cos(angle), sin(angle) - 1, 0) * 0.41
		var step := previous.direction_to(point) * 0.035
		_rod(previous - step, point + step, 0.184, STEEL)
		previous = point
	_rod(elbow, finish, 0.18, STEEL)
	_rod(finish, finish + Vector3.RIGHT * 0.09, 0.225, BRASS)
	_rod(finish, Vector3(finish.x, 3.08, finish.z), 0.19, STEEL)
