extends RefCounted

const MOURNER = preload("res://art/mourner.glb")
const STONE := Color("a39c8b")
const BURIAL = preload("res://art/burial.glb")


static func column(f, base: Vector3) -> void:
	# Hohlkehlen und Gesimse aus demselben Material wie die Wandarkaden.
	f._box(base + Vector3.UP * 0.435, Vector3(1.36, 0.19, 1.36), STONE)
	f._model(f.HALLS, "TombColumn", base)


static func sarcophagus(f, base: Vector3) -> void:
	# Quer zum Blick liegt der Sarg auf der Diagonale des vorhandenen Sockels.
	var frame := Basis(Vector3.UP, PI / 4)
	f._model(BURIAL, "Coffin", base, frame)
	_urn(f, base + frame * Vector3(-0.25, 0.34, 0.54), frame, 1.0)
	_urn(f, base + frame * Vector3(0.31, 0.34, 0.53), frame, 0.77)
	for candle: Vector3 in [Vector3(-0.84, 0.51, 0.05), Vector3(-0.78, 0.29, 0.17),
			Vector3(0.84, 0.39, -0.07), Vector3(-0.11, 0.17, 0.64),
			Vector3(0.03, 0.32, 0.51), Vector3(0.13, 0.23, 0.72)]:
		var foot := base + frame * Vector3(candle.x, 0.34, candle.z)
		f._model(f.FIXTURES, "Candle", foot, frame * Basis.from_scale(Vector3(1.34, candle.y / 0.2, 1.34)))
		f._model(f.FIXTURES, "WickLight", foot + Vector3.UP * candle.y, frame.scaled(Vector3.ONE * 1.6))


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


static func _urn(f, foot: Vector3, frame: Basis, size: float) -> void:
	f._model(BURIAL, "Urn", foot, frame.scaled(Vector3.ONE * size))
