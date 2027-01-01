extends MultiMeshInstance3D

# Lage im Ortsplan, Breite, Höhe und Dichte der einzelnen Nebelbänke.
const BANKS := [
	[Vector2(-7.3, -5.9), 14.0, 2.7, 0.24],
	[Vector2(4.5, -8.1), 15.0, 2.3, 0.24],
	[Vector2(9.2, -3.2), 8.0, 1.7, 0.32],
	[Vector2(-3.1, -2.7), 8.5, 1.1, 0.23],
	[Vector2(-6.9, 5.3), 10.1, 1.55, 0.31],
	[Vector2(5.5, 6.1), 11.6, 1.56, 0.27],
	[Vector2(-0.2, 3.0), 9.0, 0.95, 0.12],
	[Vector2(-15.3, -3.4), 12.5, 2.5, 0.35],
	[Vector2(-20.9, 6.3), 15.3, 1.9, 0.33],
	[Vector2(15.7, -4.7), 15.4, 3.9, 0.44],
	[Vector2(23.6, 4.7), 13.7, 1.8, 0.33],
	[Vector2(13.9, 9.1), 10.1, 1.7, 0.29],
	# Hinter der Schmiede lichtet sich der hohe Nebel beim Näherkommen.
	[Vector2(-24.6, -8.7), 14.2, 7.6, 0.86],
	[Vector2(-23.8, -8.1), 12.6, 6.8, 0.73],
]

var elapsed := 0.0


func _init(slope: float) -> void:
	name = "Mist"
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://art/november_mist.gdshader")
	haze.set_shader_parameter("grain", preload("res://art/ashlar.gd").grain())
	material_override = haze
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = BANKS.size()
	for i in BANKS.size():
		var bank: Array = BANKS[i]
		var at: Vector2 = bank[0]
		var face := Basis(Vector3.RIGHT, -asin(slope)) * Basis.from_scale(Vector3(bank[1], bank[2], 1))
		# Die untere Kante darf nicht in der Bodenebene verschwinden.
		var high: bool = bank[2] > 4.0
		var center := Vector3(at.x, 1.74 if high else 0.93, at.y) + face.z * (3.4 if high else 1.48)
		multimesh.set_instance_transform(i, Transform3D(face, center))
		multimesh.set_instance_custom_data(i, Color(i * 0.173, bank[3], float(high)))


func _process(delta: float) -> void:
	if is_visible_in_tree():
		elapsed += delta
		material_override.set_shader_parameter("elapsed", elapsed)
