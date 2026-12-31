extends "res://art/wilderness.gd"

const Wardrobe = preload("res://art/wardrobe.gd")
const MULCH := Color("472334")
const RUST := Color("ba4926")
const COPPER := Color("d98c4b")
const WINE := Color("863351")
var _caps := Architecture.Parts.new()


func _water(room: Room) -> void:
	var pits := Gallery._sheet(self, "Hollows", room.bounds.size + Vector2(110, 110),
		preload("res://art/hollows.gdshader"))
	pits.position.y = -0.62
	pits.material_override.set_shader_parameter("shore", _half)


func _cap(at: Vector3, height: float) -> void:
	var width := height * _rng.randf_range(0.61, 1.02)
	var tilt := Basis(Vector3.BACK, _rng.randf_range(-0.26, 0.26))
	var twist := Basis(Vector3.UP, _rng.randf() * TAU)
	var frame := twist * tilt * Basis.from_scale(Vector3(width, height, width))
	var tint := Color.WHITE.lerp(Color("ffbabc"), _rng.randf())
	_caps.add(Transform3D(frame, at), tint)


func _fronds(at: Vector3, size: float) -> void:
	for i in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i + at.x)
		var rib := (ray + Vector3.UP * 0.75) * size * _rng.randf_range(0.64, 1.04)
		var tip := at + rib
		_beam(at, tip, 0.025, WINE)
		for j in 3:
			var leaf := tip - rib * (0.25 * j)
			var span := ray.cross(Vector3.UP) * size * (0.17 + 0.064 * j)
			var color := RUST.lerp(COPPER, 0.29 * (2 - j))
			_beam(leaf - rib * 0.21, leaf + span, 0.047, color)
			_beam(leaf - rib * 0.21, leaf - span, 0.047, color)


func _bank(gap: Rect2) -> void:
	for j in 4:
		var step := Vector2.from_angle(j * PI * 0.5).round()
		var outward := step.orthogonal()
		var length := roundi(gap.size.dot(step.abs()))
		var point := gap.get_center() + 0.5 * (outward - step) * gap.size
		var footing := point + step * length * 0.5 + outward * 0.08
		_box(Vector3(footing.x, -0.55, footing.y), Vector3(length + 0.19, 1.03, 0.17),
			MULCH, Basis(Vector3.UP, -step.angle()))
		for i in length:
			var p := point + step * (0.5 + i) - outward * _rng.randf_range(0.0, 0.26)
			var foot := Vector3(p.x, -0.93, p.y)
			var height := _rng.randf_range(0.71, 1.09)
			_post(foot, 0.79, 0.51, height, MULCH.lerp(BARK, _rng.randf()), 7)
			var at := foot + Vector3.UP * height
			_cap(at, _rng.randf_range(0.25, 0.76))
			if i % 2:
				_fronds(at, 0.36)
			else:
				_cap(at + Vector3(step.x, 0, step.y) * 0.29, _rng.randf_range(0.16, 0.28))
	var center := gap.get_center()
	_light(Vector3(center.x, 0.88, center.y), Color("ff6745"), 3.35, 5.41)


func _border(room: Room) -> void:
	# Bäume und hohe Schirme stehen hinter der Spielfläche. Der vordere
	# Saum bleibt niedriger als die Figuren und lässt die Ausgänge frei.
	for direction: Vector2i in Dungeon.DIRECTIONS:
		var axis := Vector2(direction)
		var along := axis.orthogonal()
		var center := axis * _half
		var count := roundi(along.abs().dot(_half))
		var tall := direction.x + direction.y < 0
		var open := direction in room.doors
		for i in range(-count, count):
			if open and absi(i) < 2:
				continue
			var p := center + along * (i + 0.5) + axis * _rng.randf_range(0.32, 0.73)
			var root := Vector3(p.x, -1.12, p.y)
			var height := _rng.randf_range(1.34, 2.11) if tall else _rng.randf_range(0.82, 1.21)
			_post(root, 1.27, 0.82, height, MULCH, 7)
			var soil_edge := root + Vector3.UP * height
			_fronds(soil_edge, 0.62)
			_cap(soil_edge, _rng.randf_range(0.42, 0.85) * (2.4 if tall else 1.0))
			var distance := _rng.randf_range(2.21, 6.43)
			var far := root + Vector3(axis.x * distance, 0, axis.y * distance)
			var rise := _rng.randf_range(0.71, 1.14) if tall else _rng.randf_range(0.63, 0.93)
			_post(far, 1.86, 1.29, rise, MULCH.darkened(distance * 0.085), 7)
			far.y += rise
			if tall and i % 4 == 0:
				Blackthorn.plant(self, far, _rng.randf_range(6.7, 11.6), i)
			else:
				_cap(far, _rng.randf_range(1.54, 4.12) if tall else _rng.randf_range(0.62, 1.42))
		if open:
			_door(center, axis)


func _route(room: Room) -> void:
	match room.variant:
		Dungeon.HUB:
			for i in 52:
				var turn := Basis(Vector3.UP, TAU * i / 52.0)
				var at := turn.x * (2.94 + 0.22 * sin(4.0 * TAU * i / 52.0))
				_cap(at, 0.47 if i % 4 == 0 else _rng.randf_range(0.13, 0.24))
		Dungeon.CACHE:
			_shrine()
			_light(Vector3(0, 2.35, 0), _tint, 4.3, 5.3)
			for i in 128:
				var angle := TAU * i / 128.0
				var turn := Basis(Vector3.UP, angle)
				var p := turn.x * (2.14 + 0.52 * cos(angle * 8))
				_box(p, Vector3(0.14, 0.023, 0.131), WINE if i % 4 else COPPER, turn)
		Dungeon.EXIT:
			_eyes()


func _eyes() -> void:
	# Versunkene Einlegearbeit mit vier Augen wie auf den Flügeln.
	var side := Vector3(1, 0, -1).normalized()
	var along := side.cross(Vector3.UP)
	for sign_value: int in [-1, 1]:
		for wing in 2:
			var span := 2.12 if wing == 0 else 1.54
			var center := side * span * sign_value + along * (-1.01 if wing == 0 else 1.49)
			for i in 48:
				var turn := Basis(Vector3.UP, TAU * i / 48)
				var ray := turn.x * span
				_box(center + ray * 0.63, Vector3(0.094, 0.018, 0.154), WINE, turn)
				_box(center + ray * 0.52, Vector3(0.087, 0.02, 0.141), BRASS, turn)
				if i % 3 == 0:
					_box(center + ray * 0.31, Vector3(0.079, 0.026, 0.065), COPPER, turn, true)
			_post(center - Vector3.UP * 0.022, 0.33, 0.31, 0.034, MULCH, 16)


func _dress(room: Room) -> void:
	# Ein instanziertes Netz für alle Schirme, vom kleinen Ring bis zum Waldrand.
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/cap.gdshader")
	material.set_shader_parameter("shore", _half)
	_caps.build(self, Wardrobe.part_mesh("Cap"), material).name = "Caps"
	_caps.transforms.clear()
	_caps.colors.clear()
	for i in 336:
		var pos := _half * Vector2(_rng.randf_range(-0.99, 0.99), _rng.randf_range(-0.99, 0.99))
		if not room.walkable(pos) or room.hall.floor_height(pos) > 0.0:
			continue
		var at := Vector3(pos.x, -0.002, pos.y)
		var turn := Basis(Vector3.UP, _rng.randf() * TAU)
		if minf(absf(pos.x), absf(pos.y)) > 2.8 and i % 4 == 0:
			_fronds(at, _rng.randf_range(0.22, 0.47))
		else:
			var tint := RUST.lerp(WINE, _rng.randf()).darkened(_rng.randf_range(0, 0.38))
			_box(at, Vector3(0.174, 0.012, 0.083), tint, turn)
			_box(at + turn.x * 0.087, Vector3(0.091, 0.016, 0.052), tint, turn)
