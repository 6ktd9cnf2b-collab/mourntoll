extends RefCounted

const COAST = preload("res://art/coast.glb")


static func mesh() -> Mesh:
	return preload("res://art/models.gd").mesh(COAST, "Rock")


static func cut(rng: RandomNumberGenerator, span: Vector3) -> Basis:
	# Auch schräg liegende Brocken bleiben innerhalb der vorgegebenen Maße.
	var turn := Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25),
		rng.randf_range(-PI, PI), rng.randf_range(-0.27, 0.27)))
	var extent := turn.x.abs() + turn.y.abs() + turn.z.abs()
	return Basis.from_scale(span / extent) * turn
