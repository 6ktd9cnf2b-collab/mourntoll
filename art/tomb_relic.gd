extends "res://art/village_parts.gd"

const Story = preload("res://game/tomb_story.gd")
const Parts = preload("res://art/village_parts.gd")
const INSCRIPTION := "Wer Licht teilt, findet heim."
const NAMES := {Story.RILL: "Handbasin", Story.NICHE: "Rubbing"}
const KIT = preload("res://art/riddles.glb")
const SLATE := Color("212437")
const IVORY := Color("ffe6ac")
const GLASS := Color("91e7eb")

var pool: MeshInstance3D
var inscription: Label3D


func keepsake(id: String) -> void:
	name = NAMES[id]
	if id == Story.RILL:
		_basin(Vector3.UP * 0.83)
		_light(Vector3.UP * 1.3, GLASS, 1.2, 1.8)
	else:
		_tablet(Vector3.ZERO, 0.0, true)
		_light(Vector3(0, 1.2, 0.6), IVORY, 1.5, 2.0)


func _water(title: String, at: Vector3, size: Vector2, round_pool: bool) -> MeshInstance3D:
	var surface := MeshInstance3D.new()
	surface.name = title
	var plane := PlaneMesh.new()
	plane.size = size
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/trace_water.gdshader")
	material.set_shader_parameter("grain", Ashlar.grain())
	material.set_shader_parameter("width", size.x)
	material.set_shader_parameter("basin", round_pool)
	plane.material = material
	surface.mesh = plane
	surface.position = at
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	return surface


func _basin(at: Vector3) -> void:
	Models.place(self, KIT, "Font" if at.y > 0 else "Basin", at)
	pool = _water("Pool", at + Vector3.UP * 0.2, Vector2.ONE * 1.44, true)


func _tablet(at: Vector3, angle: float, copy: bool) -> void:
	_place(Vector2(at.x, at.z), angle)
	Models.place(self, KIT, "Print" if copy else "Tablet", at, _frame.basis)
	inscription = Label3D.new()
	inscription.font = preload("res://art/fonts/Mourntoll-Nachtdorn.ttf")
	inscription.name = "Inscription"
	inscription.text = INSCRIPTION.replace(", ", ",\n")
	inscription.font_size = 48
	inscription.pixel_size = 0.005
	inscription.outline_size = 0 if copy else 5
	inscription.modulate = SLATE if copy else IVORY
	inscription.transform = _frame.translated_local(Vector3(0, 0.95, 0.215))
	add_child(inscription)
	_frame = Transform3D.IDENTITY
