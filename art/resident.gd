extends "res://art/sculpture.gd"

enum Role { SMITH, MERCHANT, ELDER, MILLER, SEXTON }
const Models = preload("res://art/models.gd")
const RESIDENTS = preload("res://art/residents.glb")
const FACES := ["SmithFace", "MerchantFace", "ElderFace", "MillerFace", "SextonFace"]
const Wardrobe = preload("res://art/wardrobe.gd")
const STAFF := Vector3(0.39, 0, 0.439)
const GRIP := Vector3(-0.385, 1.21, 0.295)

static var _fabric: ShaderMaterial


class Neck extends Node3D:
	var time := 0.0
	var face: MeshInstance3D

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		time += delta
		Wardrobe.eyelids(face, Wardrobe.blink(time))
		rotation.y = PI + 0.106 * sin(1.13 * time) + 0.054 * sin(0.7 * time)
		rotation.x = 0.026 * sin(time * 2.23)
		position.y = 1.48 + 0.004 * sin(time * 2.23 - 0.4)


func model(role: Role, cloth := Color.TRANSPARENT) -> MeshInstance3D:
	if not _fabric:
		_fabric = raiment()
		_fabric.set_shader_parameter("fill", 0.14)
	var figure := MeshInstance3D.new()
	figure.name = Role.keys()[role]
	figure.mesh = Models.mesh(RESIDENTS, String(figure.name).capitalize() + "Body")
	figure.material_override = _fabric
	if cloth != Color.TRANSPARENT:
		var tint := raiment()
		tint.set_shader_parameter("livery", cloth)
		figure.material_override = tint
	var neck := Neck.new()
	neck.time = role * 1.87
	neck.name = "Neck"
	neck.position = Vector3(0, 1.48, 0.027)
	neck.rotation.y = PI
	figure.add_child(neck)
	neck.face = Wardrobe.attach(neck, FACES[role], _fabric)
	if role == Role.SMITH:
		var lift := Basis(Quaternion(Vector3.UP, Vector3(-0.27, 1, -0.24).normalized()))
		Models.place(figure, preload("res://art/forge.glb"), "HandHammer", GRIP, lift)
	if role == Role.ELDER:
		Models.place(neck, RESIDENTS, "ElderHat", Vector3.ZERO, Basis.IDENTITY, _fabric)
	return figure
