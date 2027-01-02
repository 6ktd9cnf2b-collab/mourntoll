extends MultiMeshInstance3D

# Eine Instanz enthält den ganzen Einschlag. Der Shader übernimmt Flug,
# Zerreißen der Fäden und Bodenkontakt, auch bei vielen gleichzeitigen Treffern.
enum Medium { BLOOD, BONE, METAL, WOOD }
const LIMIT := 64
const SIDES := 5
const SPRAY = preload("res://art/hit_particles.gdshader")
static var _mesh: ArrayMesh
var _clock := 0.0
var _until := PackedFloat64Array()
var _cursor := 0
var _hero_slot := -1


func _init() -> void:
	name = "Impacts"
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	if not _mesh:
		_mesh = _fan()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _mesh
	multimesh.instance_count = LIMIT
	material_override = ShaderMaterial.new()
	material_override.shader = SPRAY
	_until.resize(LIMIT)
	reset()


func reset() -> void:
	_clock = 0.0
	material_override.set_shader_parameter("elapsed", 0.0)
	_cursor = 0
	_hero_slot = -1
	multimesh.visible_instance_count = 0
	hide()


static func medium(kind: String) -> Medium:
	if kind.begins_with("skeleton"):
		return Medium.BONE
	if kind == "bell_golem":
		return Medium.METAL
	if kind == "root_elder":
		return Medium.WOOD
	return Medium.BLOOD


func emit_hit(kind: String, origin: Vector3, direction: Vector3, height: float, power: float) -> void:
	var count := multimesh.visible_instance_count
	var index := count
	if count == LIMIT or (_cursor < count and _until[_cursor] <= _clock):
		# Bei Überlauf den jüngsten Spielertreffer schützen.
		if _cursor == _hero_slot:
			_cursor = (_cursor + 1) % LIMIT
		index = _cursor
		_cursor = (_cursor + 1) % LIMIT
	if kind == "hero":
		_hero_slot = index
	var frame := Basis(Vector3.UP, atan2(direction.x, direction.z))
	var substance := medium(kind)
	multimesh.set_instance_transform(index, Transform3D(frame, origin))
	multimesh.set_instance_custom_data(index, Color(_clock, height, power, substance))
	_until[index] = _clock + (1.7 if substance == Medium.BLOOD else 1.1)
	if index == count:
		multimesh.visible_instance_count = count + 1
	if count == 0:
		show()


func advance(delta: float, bright: bool) -> void:
	if not visible:
		return
	_clock += delta
	var count := multimesh.visible_instance_count
	while count > 0 and _until[count - 1] <= _clock:
		count -= 1
	if count == 0:
		reset()
		return
	if _hero_slot >= 0 and _until[_hero_slot] <= _clock:
		_hero_slot = -1
	if count < multimesh.visible_instance_count:
		multimesh.visible_instance_count = count
	material_override.set_shader_parameter("elapsed", _clock)
	material_override.set_shader_parameter("light_gain", 1.0 if bright else 0.58)


static func _fan() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	var mesh_data := SurfaceTool.new()
	mesh_data.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Die Nachbarn eines Fadens trennen sich erst im Flug. Kleine
	# Begleittropfen verlassen den Strahl früher und in größerem Winkel.
	var first := 0
	for i in 7:
		var ray := Vector3(rng.randf_range(-0.94, 0.94), rng.randf_range(-0.36, 0.96),
			-0.58 if i % 4 == 0 else 1.0) * rng.randf_range(2.6, 4.7)
		var radius := rng.randf_range(0.013, 0.029)
		for j in 8:
			var fine := j >= 6
			var speed := rng.randf() if fine else (j + rng.randf()) / 6.0
			var noise := Vector3(rng.randfn(), rng.randfn(), rng.randfn())
			var flow := ray * (0.25 + 0.75 * speed) + noise * (0.72 if fine else 0.056)
			var width := radius * rng.randf_range(0.48, 1.12) * (0.43 if fine else 1.0)
			mesh_data.set_uv(Vector2(flow.x, flow.z))
			mesh_data.set_uv2(Vector2(flow.y, width))
			mesh_data.set_color(Color(rng.randf(), rng.randf(), float(fine)))
			_bead(mesh_data, first)
			first += SIDES * 2 + 2
	var result := mesh_data.commit()
	result.custom_aabb = AABB(Vector3(-7, -1, -7), Vector3(14, 8, 14))
	return result


static func _bead(data: SurfaceTool, first: int) -> void:
	# Zwei Ringe zwischen den Polen, die Längsachse zeigt in Flugrichtung.
	for pole: int in [-1, 1]:
		var axis := Vector3.BACK * pole
		data.set_normal(axis)
		data.add_vertex(axis)
		for i in SIDES:
			var p := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / SIDES) + axis * 0.46
			data.set_normal(p.normalized())
			data.add_vertex(p)
	var end := first + SIDES + 1
	for i in SIDES:
		var a := i + 1
		var b := (i + 1) % SIDES + 1
		for index in [first, first + a, first + b, end, end + b, end + a,
				first + a, end + a, end + b, first + a, end + b, first + b]:
			data.add_index(index)
