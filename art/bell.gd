extends MeshInstance3D

const IDLE := 0.039
const STRIKE := 1.2
const COLORS := [Color("402d22"), Color("a47245"), Color("e6ad65"), Color("69513b")]
const PATINA := Color("44786a")

# Höhe ab Joch, Radius und Legierungston. Von innen über die Schlagkante
# bis zur Krone verläuft ein einziges Profil mit offener Mündung.
const BODY := [
	Vector3(-0.355, 0.04, 0), Vector3(-0.40, 0.303, 0), Vector3(-0.55, 0.368, 0),
	Vector3(-0.95, 0.403, 0), Vector3(-1.22, 0.483, 0), Vector3(-1.39, 0.563, 3),
	Vector3(-1.52, 0.654, 3), Vector3(-1.55, 0.702, 1), Vector3(-1.55, 0.769, 2),
	Vector3(-1.528, 0.79, 2), Vector3(-1.488, 0.79, 1), Vector3(-1.465, 0.759, 3),
	Vector3(-1.44, 0.733, 2), Vector3(-1.422, 0.735, 2), Vector3(-1.413, 0.718, 0),
	Vector3(-1.365, 0.656, 1), Vector3(-1.328, 0.622, 1), Vector3(-1.318, 0.628, 2),
	Vector3(-1.299, 0.616, 2), Vector3(-1.294, 0.596, 0), Vector3(-1.203, 0.552, 3),
	Vector3(-1.194, 0.563, 2), Vector3(-1.174, 0.554, 2), Vector3(-1.165, 0.536, 3),
	Vector3(-1.08, 0.507, 1), Vector3(-0.99, 0.48, 1), Vector3(-0.89, 0.463, 1),
	Vector3(-0.871, 0.46, 1), Vector3(-0.673, 0.445, 1), Vector3(-0.665, 0.458, 2),
	Vector3(-0.646, 0.458, 2), Vector3(-0.64, 0.446, 3), Vector3(-0.559, 0.441, 3),
	Vector3(-0.55, 0.453, 2), Vector3(-0.526, 0.453, 2), Vector3(-0.515, 0.442, 3),
	Vector3(-0.478, 0.439, 1), Vector3(-0.412, 0.419, 1), Vector3(-0.356, 0.368, 1),
	Vector3(-0.315, 0.309, 1), Vector3(-0.283, 0.204, 3), Vector3(-0.276, 0.176, 2),
	Vector3(-0.246, 0.177, 2), Vector3(-0.226, 0.111, 1), Vector3(-0.045, 0.098, 3),
	Vector3(0, 0.098, 0),
]
const CLAPPER := [
	Vector3(-1.52, 0.025, 3), Vector3(-1.49, 0.105, 2), Vector3(-1.435, 0.151, 1),
	Vector3(-1.375, 0.16, 1), Vector3(-1.292, 0.138, 1), Vector3(-1.22, 0.053, 3),
	Vector3(-1.15, 0.052, 3), Vector3(-0.05, 0.041, 3), Vector3(0, 0.068, 0),
]

static var _casting: ArrayMesh
static var _fractured: ArrayMesh
static var _hammer: ArrayMesh
var bronze := StandardMaterial3D.new()
var clapper := MeshInstance3D.new()


func _init(grain: Texture2D, broken := false) -> void:
	if not _casting:
		_casting = _turn(BODY, 96)
		_hammer = _turn(CLAPPER, 24)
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
	if broken and not _fractured:
		_fractured = _turn(BODY, 96, true)
	mesh = _fractured if broken else _casting
	material_override = bronze
	clapper.name = "Clapper"
	clapper.mesh = _hammer
	clapper.material_override = bronze
	clapper.position.y = -0.345
	add_child(clapper)


static func _turn(profile: Array, steps: int, broken := false) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var oxide := FastNoiseLite.new()
	oxide.seed = 1873
	oxide.frequency = 4.7
	for row in profile.size():
		var line: Vector3 = profile[row]
		for i in steps:
			var angle := TAU * i / steps
			var seam := broken and row >= 5 and row <= 28
			var distance := mini(i, steps - i)
			if seam and distance < 12:
				# Die Bruchlinie zieht schräg vom Schlagring bis unter den Fries.
				var crack := -0.33 if row < 15 else 0.14 if row < 23 else -0.13
				angle += crack * (1.0 - distance / 12.0)
			var point := Vector3(sin(angle) * line.y, line.x, cos(angle) * line.y)
			# Ein umlaufender Fries aus zwölf Bögen ist in die Schulter gegossen.
			if line.y > 0.4 and line.x >= -0.673 and line.x <= -0.64:
				point.y -= 0.175 * absf(sin(angle * 6.0))
			var color: Color = COLORS[int(line.z)]
			var wear := smoothstep(-0.12, 0.46, oxide.get_noise_3dv(point))
			color = color.lerp(PATINA, wear * (0.25 if line.z == 2 else 0.77))
			var glow := 0.96 if line.z == 2 else 0.16 - 0.08 * wear
			if seam and distance <= 2:
				if distance < 2:
					point -= Vector3(sin(angle), 0, cos(angle)) * 0.116
					color = Color("180f0d")
					glow = 0.0
				else:
					color = Color("ffdb7c")
					glow = 1.0
			surface.set_color(color)
			surface.set_uv2(Vector2(glow, 0.5))
			surface.add_vertex(point)
			if row:
				var a := row * steps + i
				var b := row * steps + (i + 1) % steps
				for index in [a - steps, a, b - steps, b - steps, a, b]:
					surface.add_index(index)
	surface.generate_normals()
	return surface.commit()
