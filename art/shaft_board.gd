extends "res://art/village_parts.gd"

const OAK := Color("75452b")
const BRASS := Color("c48f4e")
const BONE := Color("ffdea3")


func build(cleared: int) -> void:
	# Neben dem Brunnen hängt ein eigenes Brett. Die Namenstafel bleibt frei.
	for side in [-1, 1]:
		_box(Vector3(0.94 * side, 0.96, 0), Vector3(0.1, 1.94, 0.14), OAK)
	for i in 4:
		_box(Vector3(0, 1.17 + i * 0.21, 0), Vector3(2.16, 0.2, 0.12), OAK.lightened(i * 0.04))
	for i in 12:
		var x := (i - 5.5) * 0.15
		_box(Vector3(x, 1.61, 0.08), Vector3(0.065, 0.26, 0.055), BRASS if i < 11 else OAK)
		if cleared > 0:
			_box(Vector3(x, 1.31, 0.08), Vector3(0.036, 0.19, 0.045), BONE, Basis.IDENTITY, true)
	if cleared > 0:
		_box(Vector3(0.83, 1.62, 0.12), Vector3(0.23, 0.075, 0.065), BONE)
	_finish(1.35)
