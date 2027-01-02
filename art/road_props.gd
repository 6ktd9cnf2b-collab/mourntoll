extends "res://art/shaft_props.gd"

const IVORY := Color("eee3cf")
const EMBER := Color("ff733c")
const LINEN := Color("bd9764")


func brood(kind: int) -> void:
	_place(Vector2.ZERO)
	_box(Vector3.UP * 0.1, Vector3(1.7, 0.2, 1.7), DARK)
	match kind:
		0, 4:
			_box(Vector3.UP * 0.39, Vector3(1.15, 0.59, 1.9), IRON if not kind else PINE)
			_box(Vector3.UP * 0.72, Vector3(1.31, 0.14, 2.0), SILVER if not kind else DARK)
			for side in [-1, 1]:
				_box(Vector3(0.65 * side, 0.5, 0), Vector3(0.07, 0.08, 1.8), EMBER, Basis.IDENTITY, true)
			if not kind:
				_box(Vector3(0, 1.07, -0.75), Vector3(0.83, 1.08, 0.3), IRON)
				_box(Vector3(0, 1.18, -0.59), Vector3(0.42, 0.12, 0.04), IVORY, Basis.IDENTITY, true)
			else:
				for side in [-1, 1]:
					_box(Vector3(0.29 * side, 0.94, 0), Vector3(0.13, 0.43, 0.15), IVORY, Basis(Vector3.BACK, -side * 0.5))
		1:
			for i in 12:
				var p := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12)
				_beam(p * 1.7, Vector3.UP * 1.03, 0.042, IVORY)
				_box(Vector3.UP * 0.75, Vector3(0.75, 1.24, 0.43), IVORY, Basis(Vector3.UP, i * 0.4))
		2:
			for i in 5:
				var p := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5) * 0.5
				_post(p, 0.39, 0.28, 0.73, LINEN, 8)
				_post(p + Vector3.UP * 0.73, 0.19, 0.08, 0.16, OAK, 8)
				_box(p + Vector3.UP * 0.36, Vector3(0.23, 0.19, 0.67), DARK)
		3:
			for i in 16:
				var frame := Basis(Vector3.BACK, i * TAU / 16)
				_box(Vector3.UP + frame.y * 0.86, Vector3(0.29, 0.26, 0.46), IRON, frame)
				_box(Vector3.UP + frame.y * 0.71, Vector3(0.23, 0.07, 0.51), EMBER, frame, true)
			for i in range(-2, 3):
				_box(Vector3(i * 0.22, 1, 0), Vector3(0.06, 1.35, 0.06), EMBER, Basis.IDENTITY, true)
	_finish(1.55)


func ruin() -> void:
	_place(Vector2.ZERO)
	for i in 9:
		var frame := Basis(Vector3.UP, i * 2.4)
		_box(frame.x * 0.6 + Vector3.UP * 0.1, Vector3(0.58, 0.19, 0.37), DARK, frame)
	_finish()

func gallery(stone: bool, timber: bool, deck: bool) -> void:
	_place(Vector2.ZERO)
	var surface := OAK if timber else SILVER if stone else DARK
	if deck:
		_box(Vector3(0, 3.03, 0), Vector3(18, 0.53, 3.98), IRON)
		for j in 36:
			_box(Vector3(j * 0.5 - 8.75, 3.34, 0), Vector3(0.48, 0.12, 4), surface.lightened((j % 4) * 0.045))
		for x in [-5, 5]:
			for z in [-1.9, 1.9]:
				_box(Vector3(x, 3.83, z), Vector3(4, 0.86, 0.23), DARK if stone else PINE)
				_box(Vector3(x, 4.29, z), Vector3(4, 0.09, 0.29), LINEN)
				for k in [-1.89, 0, 1.89]:
					_box(Vector3(x + k, 3.98, z), Vector3(0.25, 1.16, 0.32), IRON)
					_box(Vector3(x + k, 4.61, z), Vector3(0.18, 0.11, 0.23), EMBER, Basis.IDENTITY, true)
	else:
		for side in [-1, 1]:
			var incline := Basis(Vector3.BACK, -side * atan(3.4 / 6))
			for j in 18:
				var p := Vector3(side * (14.8333 - j / 3.0), (j + 0.5) * 3.4 / 18, 0)
				var h := p.y if stone else maxf(0.01, p.y - 0.12)
				_box(p + Vector3.DOWN * (p.y - h * 0.5), Vector3(0.33, h, 3.98), DARK)
				_box(p + Vector3.DOWN * 0.06, Vector3(0.36, 0.12, 4), surface, Basis.IDENTITY if stone else incline)
			for z in [-1.95, 1.95]:
				_box(Vector3(side * 12, 1.76, z), Vector3(6.9, 0.16, 0.12), LINEN, incline)
				_box(Vector3(side * 9.3, 3.66, z), Vector3(0.32, 1.15, 0.27), IRON)
				_box(Vector3(side * 9.3, 4.28, z), Vector3(0.24, 0.2, 0.23), EMBER, Basis.IDENTITY, true)
	_finish()
	position.z = -44

func crossing() -> void:
	_place(Vector2.ZERO)
	_box(Vector3(0, 0.006, 0), Vector3(12, 0.01, 4.1), DARK)
	for j in 24:
		var tint := OAK.lightened(0.04 * (j % 4))
		_box(Vector3(j * 0.5 - 5.75, 0.018, 0), Vector3(0.47, 0.012, 4), tint)
	for side in [-1, 1]:
		_box(Vector3(0, 0.044, side * 0.62), Vector3(13.5, 0.04, 0.095), SILVER)
		_box(Vector3(0, 0.05, side * 1.94), Vector3(12.1, 0.08, 0.15), IRON)
		for j in 7:
			_box(Vector3(2 * j - 6, 0.095, side * 1.94), Vector3(0.14, 0.02, 0.14), LINEN)
	_finish()
	position = Vector3(15, 0, 42)


func hazard_piece(id: int) -> void:
	_place(Vector2.ZERO)
	match id:
		0:
			_post(Vector3.ZERO, 0.62, 0.47, 4.1, SILVER, 8)
			for y in [0.18, 3.9]:
				_box(Vector3.UP * y, Vector3(1.34, 0.33, 1.34), DARK)
			_box(Vector3(0, 0.73, 0.54), Vector3(0.12, 0.87, 0.13), EMBER, Basis(Vector3.BACK, -0.5), true)
		1:
			for i in 12:
				var p := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12) * 1.64
				_beam(p, Vector3.UP * 0.48, 0.08, LINEN)
				_post(p, 0.068, 0.068, 0.38, IVORY, 6)
				_box(p + Vector3.UP * 0.42, Vector3(0.12, 0.23, 0.12), EMBER, Basis.IDENTITY, true)
		2:
			_box(Vector3.UP * 0.74, Vector3(1.8, 0.85, 1.3), OAK)
			for x in [-0.62, 0.62]:
				_box(Vector3(x, 0.8, 0), Vector3(0.15, 0.83, 1.4), IRON)
				for z in [-0.67, 0.67]:
					_box(Vector3(x, 0.29, z), Vector3(0.53, 0.53, 0.16), DARK, Basis(Vector3.BACK, 0.65))
			for j in 7:
				_box(Vector3(j * 0.2 - 0.6, 1.2, sin(j) * 0.3), Vector3(0.37, 0.38, 0.45), SILVER, Basis(Vector3.BACK, j))
		3:
			_post(Vector3.ZERO, 0.81, 1, 0.88, IRON, 12)
			_post(Vector3.UP * 0.88, 0.89, 0.9, 0.045, EMBER, 12)
		4:
			for z in 4:
				for y in 4:
					_box(Vector3(1.5, 0.3 + y * 0.6, z - 1.5), Vector3(1.98, 0.58, 0.98), SILVER.darkened(0.09 * ((y + z) % 4)))
		5:
			_box(Vector3.UP * 0.02, Vector3(1.5, 0.04, 1.5), DARK)
		6, 7:
			_post(Vector3.ZERO, 0.46, 0.47, 1.12, OAK, 10)
			for y in [0.17, 0.98]:
				_post(Vector3.UP * y, 0.48, 0.48, 0.08, IRON, 10)
			_box(Vector3.UP * 1.15, Vector3(0.62, 0.07, 0.09), EMBER, Basis.IDENTITY, true)
		8:
			for z in [-0.48, 0.48]:
				_box(Vector3(6, 0.07, z), Vector3(14, 0.08, 0.09), SILVER)
			for j in 14:
				_box(Vector3(j, 0.025, 0), Vector3(0.21, 0.05, 1.39), PINE)
		9:
			for z in [-1.25, 1.25]:
				_box(Vector3(-5, 0.08, z), Vector3(10, 0.16, 0.2), IRON)
		10:
			_beam(Vector3.ZERO, Vector3.UP * 3.7, 0.08, SILVER)
			_beam(Vector3.UP * 3.7, Vector3(4, 3.7, 0), 0.08, SILVER)
	if id in [0, 2, 3, 4, 10]:
		var grip := Vector3(1.46 if id == 0 else 0, 0.72, 0.09)
		for side in [-1, 1]:
			_box(grip + Vector3(0, 0.25 * side, 0), Vector3(0.12, 0.69, 0.13), EMBER, Basis(Vector3.BACK, side * 0.58), true)
	_finish()

func secret_room(vault, part: int) -> void:
	_place(Vector2.ZERO)
	var side := signf(vault.at.x)
	var door := Vector3(-3.55 * side, 0, 0)
	match part:
		0:
			for rect in vault.blocks:
				var p: Vector2 = rect.get_center() - vault.at
				for y in 4:
					_box(Vector3(p.x, 0.19 + y * 0.38, p.y), Vector3(rect.size.x, 0.36, rect.size.y), DARK if y < 3 else SILVER)
			for z in [-2, 2]:
				_post(door + Vector3.BACK * z, 0.57, 0.46, 2.45, IRON)
				_box(door + Vector3(0, 2.45, z), Vector3(0.82, 0.22, 0.82), LINEN)
		1:
			_box(Vector3.UP * 0.5, Vector3(6, 1.0, 9.94), DARK)
			for i in 5:
				_box(door + Vector3.UP * (0.25 + 0.5 * i), Vector3(1, 0.48, 4), SILVER.darkened(i % 2 * 0.18))
			var grip := door - Vector3.RIGHT * side * 0.67
			for i in 5:
				var angle := 0.55 if i % 2 else -0.55
				_box(grip + Vector3.UP * (0.22 + 0.4 * i), Vector3(0.13, 0.49, 0.065), LINEN, Basis(Vector3.RIGHT, angle))
			match vault.kind:
				0:
					_box(grip + Vector3.UP * 1.49, Vector3(0.15, 0.12, 0.94), IVORY)
				1:
					for z in [-0.62, 0.62]:
						_box(grip + Vector3(-1.2 * side, 0.11, z), Vector3(2.6, 0.19, 0.11), SILVER)
					for i in 4:
						_box(grip + Vector3(-i * side * 0.7, 0.05, 0), Vector3(0.17, 0.1, 1.52), PINE)
				2:
					for i in 3:
						var p := grip + Vector3(-0.54 * side, 0, i * 0.86 - 0.86)
						_post(p, 0.39, 0.24, 0.63, LINEN, 8)
						_box(p + Vector3(0, 0.49, 0.2), Vector3(0.27, 0.31, 0.22), DARK)
		2, 3, 4:
			var chest := Vector3(vault.chest.x - vault.at.x, 0, vault.chest.y - vault.at.y)
			_box(chest + Vector3.UP * 0.39, Vector3(1.46, 0.76, 0.95), OAK)
			var open := part == 4
			_box(chest + Vector3(0, 1.14 if open else 0.87, -0.42 if open else 0.0),
				Vector3(1.57, 0.24, 1.0), LINEN, Basis(Vector3.RIGHT, 1.24 if open else 0.0))
			for x in [-0.53, 0.53]:
				_box(chest + Vector3(x, 0.4, 0), Vector3(0.12, 0.82, 1.02), IRON)
			if not open:
				_box(chest + Vector3(0, 0.73, 0.53), Vector3(0.27, 0.44, 0.14), IVORY if part == 3 else IRON, Basis.IDENTITY, part == 3)
			for i in 6:
				var p := Vector3(-1.5 + i % 3 * 1.5, 0.09, -3.4 if i < 3 else 3.4)
				_box(p, Vector3(0.98, 0.16, 1.6), [SILVER, IRON, PINE][vault.kind])
	_finish()
	position = Vector3(vault.at.x, 0, vault.at.y)
