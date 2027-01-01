extends RefCounted

const CASTING = preload("res://art/casting.glb")
const WELLS = preload("res://art/wells.glb")
static var _plume: ShaderMaterial


static func cover(f, base: Vector3) -> void:
	f._box(base + Vector3.UP * 0.14, Vector3(1.5, 0.28, 1.5), Color("292933"))
	for side: int in [-1, 1]:
		var turn := Basis(Vector3.UP, PI if side < 0 else 0.0)
		f._model(CASTING, "MouldHalf", base + Vector3.BACK * side * 0.41, turn)


static func pour(f, base: Vector3, size: Vector2) -> void:
	# Die Gruppe folgt dem Sockel. Pfanne, Handrad und Gussstrahl behalten ihre Proportionen.
	var frame := Basis.from_scale(Vector3(1.5 / size.x, 1, 1.5 / size.y))
	f._model(CASTING, "Frame", base, frame)
	f._model(CASTING, "Ladle", base, frame)
	f._model(CASTING, "Pour", base, frame, f.EMBER.linear_to_srgb())


static func updraft(parent: Node3D, base: Vector3) -> void:
	if not _plume:
		_plume = ShaderMaterial.new()
		_plume.shader = preload("res://art/updraft.gdshader")
		_plume.set_shader_parameter("grain", preload("res://art/ashlar.gd").grain())
	var plane := QuadMesh.new()
	plane.size = Vector2(1.85, 2.71)
	var sparks := MeshInstance3D.new()
	sparks.name = "Updraft"
	sparks.mesh = plane
	sparks.material_override = _plume
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.position = base + Vector3.UP * 4.27
	sparks.rotation.y = PI / 4
	parent.add_child(sparks)
