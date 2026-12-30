extends RefCounted

const IRON := Color("29252a")
const STEEL := Color("60626a")
const RIM := Color("b4b1a2")
const BRASS := Color("dda251")
const OAK := Color("965329")
const SALT := Color("def9ec")
const Outcrop = preload("res://art/outcrop.gd")


# Am Gleisbett liegt grober Bruch, darunter Splitter an den Abbaukanten.
static func rubble(parts, rng: RandomNumberGenerator, rect: Rect2) -> void:
	var columns := ceili(rect.size.x / 0.38)
	var rows := ceili(rect.size.y / 0.38)
	for x in columns:
		for z in rows:
			var p := rect.position + rect.size * Vector2((x + 0.5) / columns, (z + 0.5) / rows)
			var size := Vector3(0.87, rng.randf_range(0.29, 0.49), 0.87)
			var at := Vector3(p.x, 0.183, p.y)
			var color := Color("72634f").darkened(rng.randf_range(0.05, 0.44))
			parts.add(Transform3D(Outcrop.cut(rng, size), at), color)
			if x > 0 and z > 0 and x < columns - 1 and z < rows - 1:
				continue
			for i in 5:
				var r := rng.randf_range(0.082, 0.37)
				var delta := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.15, 0.38)
				var offset := Vector3(delta.x, -0.14, delta.y)
				var chip := Outcrop.cut(rng, Vector3(r, r * 0.82, r))
				parts.add(Transform3D(chip, at + offset), color.lightened(rng.randf() * 0.23))


# Die Lore steht mit den Schwellen auf dem 34 cm hohen Hindernissockel.
static func cart(f, base: Vector3) -> void:
	for i in range(-2, 3):
		f._box(base + Vector3(i * 0.32, 0.37, 0), Vector3(0.12, 0.06, 1.34), OAK.darkened(0.45))
	for side: int in [-1, 1]:
		var rail := base + Vector3(0, 0.43, side * 0.5)
		f._box(rail, Vector3(1.49, 0.064, 0.1), STEEL)
		f._box(rail + Vector3.UP * 0.028, Vector3(1.49, 0.016, 0.077), RIM)
		var axle := base + Vector3(side * 0.354, 0.73, 0)
		f._box(axle, Vector3(0.084, 0.13, 1.13), IRON)
		for end: int in [-1, 1]:
			_wheel(f, axle + Vector3.BACK * end * 0.5, end)
	_body(f, base)
	_load(f, base)
	_pickaxe(f, base)


static func _wheel(f, center: Vector3, side: int) -> void:
	# Die Raumszene streckt die Lore in Fahrtrichtung auf die Breite der Felsinsel.
	var oval := Basis.from_scale(Vector3(0.54, 1.0, 1.0))
	var out := Vector3.BACK * side
	for i in 12:
		var turn := oval * Basis(Vector3.BACK, i * TAU / 12)
		var rim := center + turn.y * 0.231
		f._stone(rim, Vector3(0.143, 0.071, 0.128), IRON, turn)
		f._stone(rim + out * 0.066, Vector3(0.129, 0.028, 0.016), RIM, turn)
	for i in 4:
		var spoke := oval * Basis(Vector3.BACK, PI * (i + 0.5) / 4)
		f._stone(center, Vector3(0.042, 0.43, 0.061), STEEL, spoke)
	f._stone(center, Vector3(0.164, 0.164, 0.18), IRON, oval * Basis(Vector3.BACK, PI / 4))
	f._stone(center + out * 0.094, Vector3(0.103, 0.103, 0.056), BRASS, oval)


static func _body(f, base: Vector3) -> void:
	f._box(base + Vector3.UP * 0.82, Vector3(1.09, 0.15, 0.73), IRON)
	for side: int in [-1, 1]:
		for i in 3:
			var y := 0.966 + 0.148 * i
			var oak := OAK.lightened(0.066 * i)
			f._box(base + Vector3(0, y, side * (0.32 + i * 0.041)),
				Vector3(0.98 + i * 0.116, 0.139, 0.078), oak)
			f._box(base + Vector3(side * (0.46 + i * 0.058), y, 0),
				Vector3(0.083, 0.139, 0.62 + i * 0.082), oak.darkened(0.14))
		# Beschläge folgen der ausladenden Mulde und greifen um den Rand.
		for rib: int in [-1, 0, 1]:
			var start := base + Vector3(rib * 0.38, 0.86, side * 0.348)
			var bend := base + Vector3(rib * 0.43, 1.045, side * 0.423)
			var end := base + Vector3(rib * 0.5, 1.35, side * 0.466)
			_bar(f, start, bend, 0.074, IRON)
			_bar(f, bend, end, 0.074, IRON)
			for point: Vector3 in [bend, end.lerp(bend, 0.34)]:
				f._box(point + Vector3.BACK * side * 0.042, Vector3(0.034, 0.051, 0.028), BRASS)
		var rim := base + Vector3(0, 1.355, side * 0.43)
		f._box(rim, Vector3(1.3, 0.103, 0.114), IRON)
		f._box(rim + Vector3.UP * 0.055, Vector3(1.3, 0.016, 0.11), RIM)
		var cap := base + Vector3(side * 0.603, 1.355, 0)
		f._box(cap, Vector3(0.094, 0.103, 0.77), IRON)
		f._box(cap + Vector3.UP * 0.055, Vector3(0.094, 0.016, 0.77), RIM)
		var pivot := base + Vector3(side * 0.537, 1.1, 0)
		f._box(pivot, Vector3(0.092, 0.18, 0.24), STEEL)
		f._box(pivot + Vector3.RIGHT * side * 0.059, Vector3(0.052, 0.094, 0.094), BRASS)
		_bar(f, base + Vector3(0.54, 1.08, side * 0.29),
			base + Vector3(0.703, 1.29, side * 0.29), 0.051, STEEL)
	f._box(base + Vector3(0.703, 1.29, 0), Vector3(0.073, 0.079, 0.73), BRASS)


static func _load(f, base: Vector3) -> void:
	f._box(base + Vector3.UP * 1.22, Vector3(1.04, 0.26, 0.73), Color("42454b"))
	for i in range(-2, 3):
		for j in range(-1, 2):
			var point := base + Vector3(i * 0.198, 1.42 - 0.05 * absi(i), j * 0.218)
			var cut := Basis.from_euler(Vector3(i * 0.47, j * 0.71, (i - j) * 0.86))
			var tint := Color("71818a").lightened(0.068 * (i * j + 2))
			f._stone(point, Vector3(0.24, 0.25, 0.225), tint, cut)
	for i in range(-1, 2):
		var axis := Basis(Vector3.BACK, -0.5 * i + 0.13)
		var size := 0.42 - absi(i) * 0.124
		var foot := base + Vector3(0.21 + i * 0.094, 1.305, 0.092 + i * 0.105)
		f._stone(foot + axis.y * size * 0.5, Vector3(0.14, size, 0.125), Color("a6ddd8"), axis)
		f._stone(foot + axis.y * size, Vector3(0.1, 0.1, 0.125), SALT, axis * Basis(Vector3.BACK, PI / 4))


static func _pickaxe(f, base: Vector3) -> void:
	var socket := base + Vector3(-0.291, 1.904, -0.18)
	var foot := base + Vector3(-0.08, 1.16, 0.19)
	_bar(f, foot, socket, 0.075, OAK.lightened(0.16))
	_bar(f, socket.lerp(foot, 0.17), socket, 0.098, BRASS)
	f._box(socket, Vector3(0.127, 0.132, 0.144), STEEL, PI / 4)
	# Quer zur Blickrichtung bleibt das gebogene Blatt vor dem Boden erkennbar.
	for side: int in [-1, 1]:
		var previous := socket
		for j in range(1, 6):
			var t := j * 0.2
			var next := socket + Vector3(side * 0.39 * t, -0.225 * t * t, -side * 0.39 * t)
			_bar(f, previous, next, 0.112 - 0.084 * t, RIM if j >= 4 else STEEL)
			previous = next


static func _bar(f, start: Vector3, end: Vector3, width: float, color: Color) -> void:
	var axis := end - start
	f._stone(start.lerp(end, 0.5), Vector3(width, axis.length() + 0.016, width),
		color, Basis(Quaternion(Vector3.UP, axis.normalized())))
