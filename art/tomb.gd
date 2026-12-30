extends RefCounted

const MOURNER = preload("res://art/mourner.glb")
const STONE := Color("a39c8b")
const PALE := Color("c8bfa9")
const MOSS := Color("65665a")
const GOLD := Color("dba951")
const BRONZE := Color("805333")
const SHADE := Color("211e23")


static func column(f, base: Vector3) -> void:
	# Hohlkehlen und Gesimse aus demselben Material wie die Wandarkaden.
	f._box(base + Vector3.UP * 0.435, Vector3(1.36, 0.19, 1.36), STONE)
	f._box(base + Vector3.UP * 3.26, Vector3(1.44, 0.245, 1.44), MOSS)
	f._box(base + Vector3.UP * 3.405, Vector3(1.47, 0.076, 1.47), STONE)
	for i in 18:
		var frame := Basis(Vector3.UP, TAU * i / 18)
		var y := 0.53
		for measure: Vector2 in [Vector2(0.14, 0.655), Vector2(0.105, 0.584), Vector2(0.08, 0.53),
				Vector2(0.67, 0.48), Vector2(0.65, 0.469), Vector2(0.61, 0.458),
				Vector2(0.093, 0.51), Vector2(0.13, 0.565), Vector2(0.14, 0.628)]:
			var h := measure.x
			var r := measure.y
			var at := base + Vector3.UP * (y + 0.5 * h)
			var tint := STONE.darkened(0.12 + 0.04 * sin(i * 0.77)) if h > 0.5 else MOSS
			f._stone(at + frame.z * (r - 0.11), Vector3(0.351 * r, h - 0.004, 0.22), tint, frame)
			if h > 0.5:
				f._stone(at + frame.z * r, Vector3(0.055, h - 0.014, 0.058), STONE, frame)
			y += h
		if i % 2:
			var leaf := base + frame * Vector3(0, 3.006, 0.576)
			f._stone(leaf, Vector3(0.137, 0.32, 0.142), STONE, frame * Basis(Vector3.RIGHT, 0.43))
			f._stone(leaf + frame.z * 0.114, Vector3.ONE * 0.078, BRONZE, frame)


static func sarcophagus(f, base: Vector3) -> void:
	# Quer zum Blick liegt der Sarg auf der Diagonale des vorhandenen Sockels.
	var frame := Basis(Vector3.UP, PI / 4)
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


static func mourner(base: Vector3, material: ShaderMaterial) -> MeshInstance3D:
	var scene := MOURNER.instantiate()
	var statue := scene.get_node("Mourner") as MeshInstance3D
	scene.remove_child(statue)
	scene.free()
	statue.material_override = material
	statue.rotation.y = PI / 4
	statue.scale = Vector3.ONE * 0.94
	statue.position = base + Vector3.UP * 1.15 - statue.basis.z * 0.07
	return statue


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
