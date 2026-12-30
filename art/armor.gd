extends RefCounted

const HELMETS := ["cap", "helm", "mask"]
const SHIELDS := ["buckler", "kite", "tower"]
const CLOAKS := ["shawl", "cape", "shroud"]


# Figure bündelt die Teile am jeweiligen Gelenk in einem gemeinsamen Netz.
static func build(f, id: String) -> void:
	match id:
		"jerkin": _jerkin(f)
		"plate": _plate(f)
		"mail": _mail(f)
		"cap": _cap(f)
		"helm": _helm(f)
		"mask": _mask(f)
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


static func _jerkin(f) -> void:
	f._band(0.13, 0.52, 0.295, 0.427, f.ASH)
	f._band(0.08, 0.16, 0.28, 0.29, f.DARK)
	for side: int in [-1, 1]:
		var shoulder := Vector3(side * 0.29, 0.61, -0.17)
		var clasp := Vector3(0, 0.36, -0.337)
		f._span(shoulder, clasp, 0.065, 0.04, f.DARK, 0.6)
		f._span(shoulder, Vector3(side * 0.33, 0.618, 0.18), 0.061, 0.058, f.LEATHER)
		for i in 4:
			var stud := shoulder.lerp(clasp, i * 0.23) + Vector3.FORWARD * 0.039
			f._span(stud, stud + Vector3.FORWARD * 0.021, 0.017, 0.012, f.GOLD)
	f._span(Vector3(0, 0.36, -0.313), Vector3(0, 0.36, -0.373), 0.09, 0.07, f.GOLD, 1.0, 4)


static func _plate(f) -> void:
	f._band(0.09, 0.5, 0.27, 0.44, f.GOLD)
	f._band(0.5, 0.608, 0.44, 0.271, f.SILVER)
	f._span(Vector3(0, 0.56, -0.32), Vector3(0, 0.09, -0.23), 0.095, 0.035, f.SILVER, 0.75, 4)
	for side: int in [-1, 1]:
		var pad := Vector3(side * 0.39, 0.55, 0)
		f._sculpture.oval(pad, Vector3(0.232, 0.15, 0.232), f.SILVER, f.Sculpture.METAL, 24)
		f._span(pad + Vector3.UP * 0.09, pad + Vector3.UP * 0.117, 0.206, 0.153, f.GOLD)
		f._span(pad, pad + Vector3.DOWN * 0.034, 0.249, 0.257, f.STEEL)
		f._span(pad + Vector3.DOWN * 0.034, pad + Vector3.DOWN * 0.047, 0.257, 0.25, f.GOLD)


static func _mail(f) -> void:
	f._band(-0.26, 0.09, 0.39, 0.28, f.STEEL)
	f._band(0.15, 0.51, 0.28, 0.41, f.STEEL)
	# Die versetzten Ringe lesen sich aus der Spielkamera als helle Schuppenreihen.
	for row in 3:
		for i in range(-2, 3):
			var axis := Vector3.FORWARD.rotated(Vector3.UP, (i + 0.5 * (row % 2)) * 0.36)
			var center := Vector3.UP * (0.25 + 0.105 * row) + axis * (0.27 + 0.035 * row)
			f._span(center, center + axis * 0.028, 0.066, 0.054, f.SILVER, 1.0, 6)
			f._span(center + axis * 0.027, center + axis * 0.032, 0.03, 0.029, f.STEEL, 1.0, 6)
	f._band(-0.26, -0.21, 0.4, 0.39, f.SILVER)
	f._band(0.49, 0.58, 0.43, 0.39, f.SILVER)


static func _cap(f) -> void:
	f._band(0.96, 1.11, 0.31, 0.21, f.SILVER)
	f._band(1.11, 1.16, 0.21, 0.09, f.STEEL)
	f._band(0.92, 0.97, 0.37, 0.31, f.GOLD)
	f._span(Vector3(0, 0.81, -0.33), Vector3(0, 0.97, -0.28), 0.024, 0.045, f.GOLD)
	for side: int in [-1, 1]:
		f._span(Vector3(0, 1.15, 0), Vector3(0, 0.96, side * 0.265), 0.058, 0.04, f.GOLD)


static func _helm(f) -> void:
	f._band(0.72, 0.94, 0.27, 0.31, f.BRONZE)
	f._band(0.88, 0.97, 0.32, 0.32, f.DARK)
	f._band(0.96, 1.136, 0.32, 0.297, f.STEEL)
	f._band(0.955, 0.993, 0.334, 0.324, f.GOLD)
	f._band(1.117, 1.149, 0.312, 0.298, f.SILVER)
	f._band(1.148, 1.191, 0.302, 0.247, f.STEEL)
	f._band(1.187, 1.214, 0.248, 0.123, f.STEEL)
	f._span(Vector3(0, 0.74, -0.33), Vector3(0, 1.17, -0.25), 0.056, 0.038, f.SILVER)
	for side: int in [-1, 1]:
		var cheek := Vector3(0.123 * side, 0.8, -0.21)
		f._span(cheek, cheek + Vector3.FORWARD * 0.11, 0.127, 0.088, f.BRONZE, 1.05, 6)
		for i in 3:
			var vent := cheek + Vector3(0.044 * (i - 1), 0, -0.114)
			f._span(vent - Vector3.UP * 0.043, vent + Vector3.UP * 0.042, 0.013, 0.013, f.DARK)


static func _mask(f) -> void:
	f._band(0.91, 1.06, 0.29, 0.25, f.RUST)
	f._band(1.06, 1.19, 0.25, 0.07, f.IVORY)
	f._span(Vector3(0, 0.69, -0.33), Vector3(0, 1.01, -0.23), 0.085, 0.235, f.RUST, 0.53)
	for side: int in [-1, 1]:
		var eye := Vector3(0.105 * side, 0.89, -0.33)
		f._span(eye, eye + Vector3.FORWARD * 0.043, 0.085, 0.057, f.DARK, 0.7)
		f._span(eye + Vector3.UP * 0.05, Vector3(0.33 * side, 1.13, 0.07), 0.075, 0.01, f.IVORY)
	f._span(Vector3(0, 1.03, -0.28), Vector3(0, 0.77, -0.41), 0.06, 0.013, f.GOLD, 0.8, 4)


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
