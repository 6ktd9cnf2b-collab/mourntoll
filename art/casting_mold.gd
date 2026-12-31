extends "res://art/village_parts.gd"

const BRONZE := Color("bd8650")
const CLAY := Color("6e4240")
const COAL := Color("231923")
const EMBER := Color("ffbe68")


func _init(at: Vector2) -> void:
	name = "CastingMold"
	_place(at)
	# Die zweiteilige, aufgespreizte Form trägt die Rillen der Glockenhaube.
	_post(Vector3.ZERO, 0.77, 0.7, 0.13, COAL)
	for side: int in [-1, 1]:
		for i in 12:
			var turn := Basis(Vector3.UP, side * PI * (i + 0.5) / 12)
			var radial := turn.z
			var foot := Vector3.RIGHT * side * 0.14
			for band in 4:
				var radius := 0.49 - 0.045 * band
				var center := foot + radial * radius + Vector3.UP * (0.23 + band * 0.19)
				_box(center, Vector3(radius * 0.28, 0.2, 0.14), CLAY, turn)
				if band in [0, 3]:
					_box(center + Vector3.UP * 0.09, Vector3(radius * 0.28, 0.04, 0.18), BRONZE, turn)
		_box(Vector3(0.27 * side, 0.2, 0), Vector3(0.15, 0.08, 0.55), EMBER, Basis.IDENTITY, true)
	_light(Vector3.UP * 1.15, EMBER, 2.2, 3.2)
	_finish(1.7)
