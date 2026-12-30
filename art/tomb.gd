extends RefCounted

const STONE := Color("a39c8b")
const PALE := Color("c8bfa9")
const MOSS := Color("65665a")
const GOLD := Color("dba951")
const BRONZE := Color("805333")
const SHADE := Color("211e23")


static func sarcophagus(f, base: Vector3) -> void:
	# Quer zum Blick liegt der Sarg auf der Diagonale des vorhandenen Sockels.
	var frame := Basis(Vector3.UP, PI / 4)
	_cross(f, base, frame)
	_coffin(f, base, frame)
	_urn(f, base + frame * Vector3(-0.25, 0.34, 0.54), frame, 1.0)
	_urn(f, base + frame * Vector3(0.31, 0.34, 0.53), frame, 0.77)
	for candle: Vector3 in [Vector3(-0.84, 0.51, 0.05), Vector3(-0.78, 0.29, 0.17),
			Vector3(0.84, 0.39, -0.07), Vector3(-0.11, 0.17, 0.64),
			Vector3(0.03, 0.32, 0.51), Vector3(0.13, 0.23, 0.72)]:
		var foot := base + frame * Vector3(candle.x, 0.34, candle.z)
		f._stone(foot + Vector3.UP * candle.y * 0.5, Vector3(0.095, candle.y, 0.095), PALE, frame)
		f._stone(foot + Vector3.UP * (candle.y + 0.06), Vector3(0.064, 0.12, 0.064),
			f.EMBER, frame * Basis(Vector3.BACK, 0.22))


static func _cross(f, base: Vector3, frame: Basis) -> void:
	f._stone(base + frame * Vector3(0, 0.76, -0.52), Vector3(0.63, 0.84, 0.3), MOSS, frame)
	f._stone(base + frame * Vector3(0, 1.25, -0.39), Vector3(0.68, 0.15, 0.53), STONE, frame)
	var center := base + frame * Vector3(0, 2.73, -0.25)
	# Aus dem steinernen Nimbus sind unten links zwei Segmente herausgebrochen.
	for i in 16:
		if i in [9, 10]:
			continue
		var arc := frame * Basis(Vector3.BACK, (i + 0.5) * TAU / 16)
		var point := center - frame.z * 0.14 + arc.x * 0.45
		f._stone(point, Vector3(0.09, 0.19, 0.12), MOSS if i % 3 else STONE, arc)
	f._stone(center - Vector3.UP * 0.42, Vector3(0.25, 2.01, 0.23), STONE, frame)
	f._stone(center + Vector3.UP * 0.62, Vector3(0.32, 0.14, 0.27), PALE,
		frame * Basis(Vector3.BACK, -0.08))
	for side: int in [-1, 1]:
		var arm := center + frame.x * side * 0.35
		f._stone(arm, Vector3(0.46, 0.23, 0.21), STONE, frame)
		var end := center + frame.x * side * 0.58
		f._stone(end, Vector3(0.13, 0.32, 0.27), PALE if side == 1 else MOSS, frame)
		f._stone(arm + frame.z * 0.11, Vector3(0.33, 0.055, 0.02), GOLD, frame)
	# Ein erhabenes Siegel verbindet die eingelegten Bänder.
	var face := center + frame.z * 0.12
	f._stone(face - Vector3.UP * 0.34, Vector3(0.058, 1.71, 0.025), GOLD, frame)
	var seal := frame * Basis(Vector3.BACK, PI / 4)
	f._stone(face, Vector3(0.31, 0.31, 0.09), BRONZE, seal)
	f._stone(face + frame.z * 0.055, Vector3(0.23, 0.23, 0.06), GOLD, seal)
	f._stone(face + frame.z * 0.1, Vector3(0.12, 0.12, 0.055), SHADE, seal)


static func _coffin(f, base: Vector3, frame: Basis) -> void:
	f._stone(base + Vector3.UP * 0.415, Vector3(1.41, 0.15, 0.69), MOSS, frame)
	f._stone(base + Vector3.UP * 0.59, Vector3(1.22, 0.2, 0.47), SHADE, frame)
	for side: int in [-1, 1]:
		var edge := base + frame * Vector3(0, 0.7, side * 0.28)
		f._stone(edge, Vector3(1.34, 0.42, 0.1), STONE, frame)
		f._stone(edge + Vector3.UP * 0.17, Vector3(1.38, 0.08, 0.15), PALE, frame)
		f._stone(base + frame * Vector3(0.62 * side, 0.7, 0), Vector3(0.1, 0.42, 0.46), STONE, frame)
		var clasp := base + frame * Vector3(0.41 * side, 0.67, 0.34)
		f._stone(clasp, Vector3(0.12, 0.36, 0.055), BRONZE, frame)
		f._stone(clasp + frame.z * 0.04, Vector3(0.13, 0.13, 0.06), GOLD,
			frame * Basis(Vector3.BACK, PI / 4))
	# Durch die Verschiebung nach hinten bleibt der dunkle Innenraum sichtbar.
	var lid := base + frame * Vector3(0, 0.98, -0.095)
	var skew := frame * Basis(Vector3.UP, -0.08)
	f._stone(lid, Vector3(1.36, 0.14, 0.46), STONE, skew)
	f._stone(lid + Vector3.UP * 0.12, Vector3(1.22, 0.1, 0.36), PALE, skew)
	for side: int in [-1, 1]:
		var strap := lid + skew * Vector3(side * 0.41, 0.055, 0)
		f._stone(strap, Vector3(0.09, 0.25, 0.47), GOLD, skew)


static func _urn(f, foot: Vector3, frame: Basis, size: float) -> void:
	var center := foot + Vector3.UP * 0.2 * size
	f._stone(center, Vector3(0.21, 0.34, 0.21) * size, BRONZE, frame)
	f._stone(center, Vector3(0.22, 0.25, 0.22) * size, MOSS, frame * Basis(Vector3.UP, PI / 4))
	for y: float in [0.03, 0.38]:
		f._stone(foot + Vector3.UP * y * size, Vector3(0.24, 0.06, 0.24) * size, GOLD, frame)
	f._stone(foot + Vector3.UP * 0.41 * size, Vector3(0.16, 0.02, 0.16) * size, SHADE, frame)
