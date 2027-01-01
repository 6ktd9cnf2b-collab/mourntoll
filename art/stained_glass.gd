extends MeshInstance3D


func _init() -> void:
	name = "StainedGlass"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = preload("res://art/models.gd").mesh(preload("res://art/chapel.glb"), "StainedGlass")
	material_override = panes(true)


static func panes(rose := false) -> ShaderMaterial:
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://art/stained_glass.gdshader")
	glass.set_shader_parameter("grain", preload("res://art/ashlar.gd").grain())
	glass.set_shader_parameter("rose", rose)
	return glass
