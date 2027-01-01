extends "res://art/village_parts.gd"

const Figure = preload("res://art/figure.gd")
const Resident = preload("res://art/resident.gd")
const WATERFRONT = preload("res://art/waterfront.glb")
const MECHANISM = preload("res://art/mill.glb")
const WEST_LAMP := Vector3(-3.52, 1.18, -2.02)
const WHEEL := Vector3(-9.37, 1.56, -5.96)

var _guest: Figure
var _wheel: Node3D


# Beide Gruppen bündeln nur die Requisiten der jeweiligen Geschichte.
# Ihre Ziele liegen im gleichen Ortsplan wie die übrigen Bewohner.
func build(side: int, at: Vector3, marker: Vector3) -> void:
	var mill := side < 0
	name = "Mill" if mill else "Churchyard"
	if mill:
		_wheel = waterwheel()
		_wheel.name = "Waterwheel"
		_wheel.position = WHEEL
		_wheel.scale = Vector3.ONE * 0.88
		var wood := Models.Sculpture.raiment()
		wood.set_shader_parameter("fill", 0.44)
		wood.set_shader_parameter("glow", Color("989ca5"))
		wood.set_shader_parameter("radiance", 0.12)
		_wheel.get_node("Rotor").material_override = wood
		add_child(_wheel)
		_west_lamp()
		Models.place(self, STORY_PROPS, "CarvedBench", Vector3(-1.64, 0, -1.35), Basis.from_scale(Vector3.ONE * 0.63))
		_contact(Vector3(-1.64, 0, -1.35), 1.65, 0.95)
	else:
		Models.place(self, STORY_PROPS, "Shell", Vector3(5.32, 0, -3.17), Basis.from_scale(Vector3.ONE * 0.64))
	var role := Resident.Role.MILLER if mill else Resident.Role.SEXTON
	var person := Resident.new().model(role, Color("454849") if mill else Color("443e43"))
	person.position = at
	person.rotation.y = -0.51 * side
	_contact(person.position, 1.64, 1.22, person.basis)
	add_child(person)
	_marker(marker, side)
	_finish(1.29)


func _marker(at: Vector3, side: int) -> void:
	# Die geschnitzten Bugfiguren markieren nun die beiden Nebenpfade.
	var key := "StagProw" if side < 0 else "OwlProw"
	var middle := Models.mesh(WATERFRONT, key).get_aabb().get_center()
	_post(at, 0.46, 0.43, 0.23, Color("817665"))
	_post(at + Vector3.UP * 0.21, 0.36, 0.31, 0.66, Color("786956"))
	_post(at + Vector3.UP * 0.82, 0.39, 0.41, 0.13, Color("928878"))
	var frame := Basis.from_scale(Vector3.ONE * 0.72)
	var carving := Models.Sculpture.raiment()
	carving.set_shader_parameter("weathered", true)
	Models.place(self, WATERFRONT, key, at + Vector3.UP * 1.21 - frame * middle, frame, carving)
	_contact(at, 1.21, 0.9)


func shelter(freed: bool) -> void:
	if freed and not _guest:
		var mill := _wheel != null
		_guest = Figure.new(true, "stag" if mill else "owl")
		_guest.name = "Stag" if mill else "Owl"
		_guest.reset(true)
		_guest.scale = Vector3.ONE * (0.57 if mill else 0.44)
		_guest.position = Vector3(-2.51, 0.08, -3.62) if mill else Vector3(4.79, 0.84, -2.14)
		_guest.rotation.y = -2.51 if mill else 2.72
		var light := OmniLight3D.new()
		light.position = Vector3(-0.74, 2.4, -1.21)
		light.light_color = Color("acffca" if mill else "9cdcff")
		light.light_energy = 2.4 if mill else 1.72
		light.omni_range = 3.42
		_guest.add_child(light)
		add_child(_guest)
	if _guest:
		_guest.visible = freed


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _guest and _guest.visible:
		_guest.pose(delta, false, -1.0, -1.0, false)
	if _wheel:
		_wheel.rotate_z(-0.31 * delta)


func _west_lamp() -> void:
	var foot := Vector3(WEST_LAMP.x, 0, WEST_LAMP.z)
	Models.place(self, STORY_PROPS, "WestPost", foot)
	var ladder := Models.place(self, STORY_PROPS, "Ladder", foot + Vector3(-0.9, -0.2, 0.61))
	ladder.rotation.x = -0.38
	ladder.hide()
	var old := foot + Vector3(0.65, 0, 0.21)
	_fixture(WEST_LAMP, Color("d6af7c"))
	_halo(WEST_LAMP, 1.2, Color("ffae61"), 0.28)
	_light(WEST_LAMP, Color("ffbc7b"), 0.62, 2.25)
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.76, 1.57)
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/twin_lights.gdshader")
	material.set_shader_parameter("grain", Ashlar.grain())
	plane.material = material
	for light in [WEST_LAMP, old]:
		var beam := MeshInstance3D.new()
		beam.name = "LampReflection" if light == WEST_LAMP else "SecondReflection"
		beam.mesh = plane
		beam.position = Vector3(light.x, 0.012, light.z + 0.93)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)


static func waterwheel() -> Node3D:
	var pivot := Node3D.new()
	Models.place(pivot, MECHANISM, "Rotor", Vector3.ZERO)
	return pivot
