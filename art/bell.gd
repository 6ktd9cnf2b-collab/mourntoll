extends MeshInstance3D

const IDLE := 0.039
const STRIKE := 1.2
const Models = preload("res://art/models.gd")
const BELLS = preload("res://art/bells.glb")

var bronze := StandardMaterial3D.new()
var clapper := MeshInstance3D.new()


func _init(grain: Texture2D, broken := false) -> void:
	bronze.vertex_color_use_as_albedo = true
	bronze.vertex_color_is_srgb = true
	bronze.metallic = 0.64
	bronze.roughness = 0.79
	bronze.roughness_texture = grain
	bronze.uv1_triplanar = true
	bronze.uv1_scale = Vector3.ONE * 2.8
	bronze.emission_enabled = true
	bronze.emission = Color("ff8c35")
	# Die zweite UV-Koordinate gewichtet das Glühen der erhabenen Reifen.
	# Die Patina am Mantel bleibt dabei auch im Anschlag noch sichtbar.
	var glow := GradientTexture1D.new()
	glow.width = 16
	glow.gradient = Gradient.new()
	bronze.emission_on_uv2 = true
	bronze.emission_texture = glow
	bronze.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	bronze.emission_energy_multiplier = IDLE
	name = "Bell"
	mesh = Models.mesh(BELLS, "SplitToll" if broken else "Toll")
	material_override = bronze
	clapper.name = "Clapper"
	clapper.mesh = Models.mesh(BELLS, "Knocker")
	clapper.material_override = bronze
	clapper.position.y = -0.345
	add_child(clapper)
