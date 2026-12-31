extends RefCounted

const CASTING = preload("res://art/casting.glb")
const WELLS = preload("res://art/wells.glb")


static func cover(f, base: Vector3) -> void:
	f._box(base + Vector3.UP * 0.14, Vector3(1.5, 0.28, 1.5), Color("292933"))
	for side: int in [-1, 1]:
		var turn := Basis(Vector3.UP, PI if side < 0 else 0.0)
		f._model(CASTING, "MouldHalf", base + Vector3.BACK * side * 0.41, turn)


static func pour(f, base: Vector3) -> void:
	f._model(CASTING, "Frame", base)
	f._model(CASTING, "Ladle", base)
	# Die Glut erhält dieselbe animierte Schlackenschicht wie die Bodenrinnen.
	f._model(CASTING, "Pour", base, Basis.IDENTITY, f.EMBER.linear_to_srgb())
