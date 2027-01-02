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
