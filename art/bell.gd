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


# Beim Wenden schleift Ketils Stiefel immer über dieselben Platten.
# Die dunkle Sohle und der blanke Saum liegen unter den Warnflächen.
static func boot_track() -> MeshInstance3D:
	var track := MeshInstance3D.new()
	track.name = "BootTrack"
	track.position = Vector3(-1.44, 0.004, -4.06)
	track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = 0.72
	stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	track.material_override = stone
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tones := [Color("695545"), Color("1e191a"), Color("0d0a09"), Color("b79b7c"), Color("594538")]
	var offsets := [-1.0, -0.71, 0.22, 0.57, 1.0]
	var stride := tones.size()
	for i in 49:
		var phase := i / 48.0
		var direction := Vector3.LEFT.rotated(Vector3.UP, 0.77 + 2.71 * phase)
		var radius := 1.65 + 0.009 * sin(i * 2.71)
		var width := (0.138 + 0.018 * sin(i * 2.39)) * pow(maxf(0, sin(PI * phase)), 0.39)
		for j in stride:
			surface.set_normal(Vector3.UP)
			surface.set_color(tones[j].srgb_to_linear() * (0.87 + 0.26 * cos(i * 2.5)))
			surface.add_vertex(direction * (radius + width * offsets[j]))
			if i and j:
				var k := i * stride + j
				for index in [k - stride - 1, k - 1, k, k, k - stride, k - stride - 1]:
					surface.add_index(index)
	track.mesh = surface.commit()
	return track
