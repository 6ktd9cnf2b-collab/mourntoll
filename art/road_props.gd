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
