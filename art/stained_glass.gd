extends MeshInstance3D

func _init() -> void:
	name = "StainedGlass"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.vertex_color_use_as_albedo = true
	glass.albedo_color = Color(1.21, 1.21, 1.21)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh = preload("res://art/models.gd").mesh(preload("res://art/chapel.glb"), "StainedGlass")
	material_override = glass
