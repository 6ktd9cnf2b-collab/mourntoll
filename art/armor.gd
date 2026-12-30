extends RefCounted

const HELMETS := {"cap": "PilgrimCap", "helm": "PilgrimHelm", "mask": "PilgrimMask"}
const SHIELDS := ["buckler", "kite", "tower"]
const CLOAKS := ["shawl", "cape", "shroud"]


# Figure bündelt die Teile am jeweiligen Gelenk in einem gemeinsamen Netz.
static func build(f, id: String) -> void:
	match id:
		"buckler": _buckler(f)
		"kite", "tower": _shield(f, id == "tower")
		"shawl": _cloak(f, f.VIOLET, 0.62, 0.32, 0.07)
		"cape": _cloak(f, f.RUST, 0.82, 0.47, 0.21)
		"shroud":
			_cloak(f, f.SCARF, 0.94, 0.44, 0.24)
			# Ein hoher, heller Kragen rahmt die Kapuze auch von hinten.
			for i in 4:
				var r := 0.252 + 0.021 * i
				var start := Vector3(0, -0.116 + i * 0.049, 0.047)
				f._span(start, start + Vector3.UP * 0.056, r, r + 0.02, f.IVORY, 0.43)
			f._span(Vector3(0, 0.069, 0.047), Vector3(0, 0.094, 0.047), 0.332, 0.336, f.GOLD, 0.45)


# Die Hand umschließt den Steg im Ursprung. Auf dem Rücken liegt er am Mantel.
static func _handle(f) -> void:
	f._span(Vector3.DOWN * 0.12, Vector3.UP * 0.12, 0.036, 0.036, f.ASH)
	for side: int in [-1, 1]:
		var end := Vector3.UP * side * 0.12
		f._span(end, end + Vector3.FORWARD * 0.14, 0.04, 0.055, f.STEEL)


static func _buckler(f) -> void:
	_handle(f)
	f._span(Vector3.FORWARD * 0.07, Vector3.FORWARD * 0.15, 0.29, 0.27, f.BRONZE, 1.0, 24)
	f._span(Vector3.FORWARD * 0.14, Vector3.FORWARD * 0.17, 0.235, 0.21, f.STEEL, 1.0, 24)
	f._span(Vector3.FORWARD * 0.16, Vector3.FORWARD * 0.25, 0.14, 0.055, f.GOLD)
	for i in 12:
		var stud := Vector3.FORWARD * 0.15 + Vector3.UP.rotated(Vector3.FORWARD, TAU * i / 12) * 0.25
		f._span(stud, stud + Vector3.FORWARD * 0.012, 0.015, 0.012, f.GOLD)


static func _shield(f, tower: bool) -> void:
	_handle(f)
	var width := 0.34 if tower else 0.29
	var top := Vector3(0, 0.49 if tower else 0.34, -0.14)
	var middle := Vector3(0, -0.34 if tower else -0.08, -0.14)
	var foot := Vector3(0, -0.5, -0.14)
	var tip := 0.275 if tower else 0.014
	var enamel: Color = f.SILVER if tower else f.SCARF
	f._span(top, middle, width, width, enamel, 0.17)
	f._span(middle, foot, width, tip, enamel, 0.17)
	f._span(top, top + Vector3.UP * 0.045, width + 0.02, width - 0.01, f.GOLD, 0.21)
	for side: int in [-1, 1]:
		var edge := Vector3.RIGHT * side * width
		f._span(top + edge, middle + edge, 0.03, 0.03, f.GOLD)
		f._span(middle + edge, foot + Vector3.RIGHT * side * tip, 0.03, 0.021, f.GOLD)
	var ridge := Vector3.FORWARD * 0.065
	f._span(top + ridge, foot + ridge * (1.0 if tower else 0.0), 0.038, 0.018, f.STEEL)
	f._span(Vector3(0, 0.1, -0.2), Vector3(0, 0.1, -0.26), 0.135, 0.08, f.GOLD, 1.4, 4)


static func _cloak(f, cloth: Color, length: float, width: float, fringe: float) -> void:
	f._sculpture.mantle(cloth, f.GOLD, length, width, fringe)
	f._span(Vector3(0, -0.18, 0.099), Vector3(0, -0.18, 0.177), 0.081, 0.056, f.GOLD, 1.35, 4)
