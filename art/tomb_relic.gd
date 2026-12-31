extends "res://art/village_parts.gd"

const Story = preload("res://game/tomb_story.gd")
const Parts = preload("res://art/village_parts.gd")
const INSCRIPTION := "Wer Licht teilt, findet heim."
const NAMES := {Story.RILL: "Handbasin", Story.NICHE: "Rubbing"}
const ROCK := Color("736668")
const SLATE := Color("212437")
const GOLD := Color("c4944c")
const BRONZE := Color("855732")
const IVORY := Color("ffe6ac")
const GLASS := Color("91e7eb")

var pool: MeshInstance3D
var inscription: Label3D


func keepsake(id: String) -> void:
	name = NAMES[id]
	if id == Story.RILL:
		_post(Vector3.ZERO, 0.48, 0.33, 0.83, ROCK)
		_post(Vector3.UP * 0.54, 0.38, 0.38, 0.08, GOLD)
		_basin(Vector3.UP * 0.83)
		_light(Vector3.UP * 1.3, GLASS, 1.2, 1.8)
	else:
		_tablet(Vector3.ZERO, 0.0, true)
		_light(Vector3(0, 1.2, 0.6), IVORY, 1.5, 2.0)
	_finish(1.5)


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
	_post(at, 0.74, 0.8, 0.1, SLATE, 24)
	for i in 24:
		var turn := Basis(Vector3.UP, i * TAU / 24)
		# Auf der Zulaufseite bleibt eine Lücke zwischen den Randsteinen.
		if i not in [17, 18, 19] or at.y > 0.0:
			_box(at + turn.z * 0.77 + Vector3.UP * 0.16, Vector3(0.19, 0.26, 0.17), ROCK, turn)
			_box(at + turn.z * 0.77 + Vector3.UP * 0.30, Vector3(0.2, 0.035, 0.15), GOLD, turn)
		if i % 4 == 0:
			_box(at + turn.z * 0.87 + Vector3.UP * 0.14, Vector3(0.09, 0.13, 0.05), BRONZE, turn)
	pool = _water("Pool", at + Vector3.UP * 0.2, Vector2.ONE * 1.44, true)


func _tablet(at: Vector3, angle: float, copy: bool) -> void:
	_place(Vector2(at.x, at.z), angle)
	_box(Vector3.UP * 0.11, Vector3(2.42, 0.22, 0.68), ROCK)
	_box(Vector3.UP * 1.06, Vector3(2.09, 1.77, 0.31), SLATE)
	for side in [-1, 1]:
		_box(Vector3(side * 1.07, 1.1, 0), Vector3(0.14, 1.83, 0.46), ROCK)
		_box(Vector3(side * 0.96, 1.1, 0.17), Vector3(0.038, 1.7, 0.04), GOLD)
		_beam(Vector3(side * 1.11, 1.94, 0), Vector3(0, 2.34, 0), 0.12, GOLD)
	for y in [0.35, 1.89]:
		_box(Vector3(0, y, 0.18), Vector3(1.97, 0.04, 0.065), GOLD)
	if copy:
		_box(Vector3(0, 1.12, 0.185), Vector3(1.86, 1.4, 0.025), IVORY)
	_box(Vector3(0, 1.58, 0.21), Vector3(0.18, 0.18, 0.052), GOLD, Basis(Vector3.BACK, PI / 4))
	inscription = Label3D.new()
	inscription.name = "Inscription"
	inscription.text = INSCRIPTION.replace(", ", ",\n")
	inscription.font_size = 48
	inscription.pixel_size = 0.005
	inscription.outline_size = 0 if copy else 5
	inscription.modulate = SLATE if copy else IVORY
	inscription.transform = _frame.translated_local(Vector3(0, 0.95, 0.215))
	add_child(inscription)
	_frame = Transform3D.IDENTITY
