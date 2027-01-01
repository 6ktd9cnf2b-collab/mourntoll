extends ColorRect

const GLASS = preload("res://art/globe.gdshader")
const Ashlar = preload("res://art/ashlar.gd")
const Portrait = preload("res://art/portrait.gd")
const Tomb = preload("res://art/tomb.gd")

var _glass := ShaderMaterial.new()
var _last := Vector2i(-1, -1)


func _init(id: String, tint: Color) -> void:
	name = id
	size = Vector2(118, 118)
	show_behind_parent = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_glass.shader = GLASS
	_glass.set_shader_parameter("grain", Ashlar.grain())
	_glass.set_shader_parameter("pigment", tint)
	material = _glass


func fill(title: String, current: int, maximum: int) -> void:
	if _last == Vector2i(current, maximum):
		return
	_last = Vector2i(current, maximum)
	_glass.set_shader_parameter("level", clampf(float(current) / maxi(1, maximum), 0.0, 1.0))
	accessibility_name = "%s · %d von %d" % [title, current, maximum]


func flank(other: ColorRect) -> void:
	# Einmalige Aufnahme der Trauernden vom Steinsarg für beide Fassungen.
	var statue := Tomb.mourner(Vector3.ZERO, null)
	statue.position = Vector3.ZERO
	statue.rotation.y = 0.68
	var bronze := StandardMaterial3D.new()
	bronze.vertex_color_use_as_albedo = true
	bronze.vertex_color_is_srgb = true
	bronze.albedo_color = Color("ac9f8c")
	bronze.metallic = 0.34
	bronze.roughness = 0.62
	statue.material_override = bronze
	var view := Portrait.render(self, statue, Vector2i(264, 360), Color("ffcb85"), 2.7, 1.27, 0.04)
	for side: int in [-1, 1]:
		var figure := TextureRect.new()
		figure.show_behind_parent = true
		figure.mouse_filter = MOUSE_FILTER_IGNORE
		figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figure.texture = view.get_texture()
		figure.flip_h = side > 0
		figure.size = Vector2(132, 180)
		figure.position = size - figure.size + Vector2(7 + side * 52, 6)
		var parent := other if side > 0 else self
		parent.add_child(figure)
