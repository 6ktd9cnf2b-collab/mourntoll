extends MultiMeshInstance3D

const Ashlar = preload("res://art/ashlar.gd")
const LIMIT := 12
const DURATION := 0.74
const PARTS := 12
const Models = preload("res://art/models.gd")
const GATES = preload("res://art/gates.glb")
const GRAVE := Color("928575")
const OAK := Color("95623b")
const IRON := Color("535261")
var _frames: MultiMesh
var _leaves: Array[MultiMesh] = []
var _open: Array[Dictionary] = []
var _count := 0


func _init() -> void:
	name = "Hatches"
	var surface := Ashlar.material()
	surface.set_shader_parameter("depth", -1)
	_setup(self, Models.mesh(preload("res://art/halls.glb"), "Rubble"), PARTS, surface)
	# Die Luken öffnen sich auch außerhalb der Lichtgrenzen des Mauerwerks.
	var fittings := Models.Sculpture.raiment()
	fittings.set_shader_parameter("fill", 0.19)
	for part in ["Trap", "StoneLeaf", "OakLeaf", "IronLeaf"]:
		var group := MultiMeshInstance3D.new()
		add_child(group)
		_setup(group, Models.mesh(GATES, part), 1 if part == "Trap" else 2, fittings)
		if part == "Trap":
			_frames = group.multimesh
		else:
			_leaves.append(group.multimesh)


func _setup(group: MultiMeshInstance3D, model: Mesh, per_hatch: int, surface: Material) -> void:
	var batch := MultiMesh.new()
	batch.mesh = model
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = group == self
	batch.instance_count = per_hatch * LIMIT
	batch.visible_instance_count = 0
	group.multimesh = batch
	group.material_override = surface
	group.cast_shadow = SHADOW_CASTING_SETTING_OFF


func _clear_counts() -> void:
	_count = 0
	_frames.visible_instance_count = 0
	for batch in _leaves:
		batch.visible_instance_count = 0


func reset() -> void:
	_open.clear()
	_clear_counts()
	multimesh.visible_instance_count = 0


func breach(origin: Vector3, depth: int) -> void:
	if _open.size() == LIMIT:
		_open.pop_front()
	var yaw := PI * 0.5 if absf(origin.x) > 7.5 else 0.0
	_open.append({"frame": Transform3D(Basis(Vector3.UP, yaw), origin), "age": 0.0, "depth": depth})


func advance(delta: float) -> void:
	if _open.is_empty():
		return
	_clear_counts()
	for i in range(_open.size() - 1, -1, -1):
		var hatch := _open[i]
		hatch.age += delta
		if hatch.age >= DURATION:
			_open.remove_at(i)
		else:
			_lids(hatch.frame, hatch.depth, hatch.age / DURATION)
	multimesh.visible_instance_count = _count


func _lids(frame: Transform3D, depth: int, t: float) -> void:
	var sink := smoothstep(0.65, 1.0, t)
	frame.origin.y += 0.092 - 0.28 * sink
	var tint: Color = [GRAVE, OAK, IRON][depth]
	_frames.set_instance_transform(_frames.visible_instance_count, frame)
	_frames.visible_instance_count += 1
	var batch := _leaves[depth]
	# Die Platten drehen sich um die äußere Kante, prallen kurz vom Boden
	# ab und versinken anschließend. Die Rahmen geben den Durchgang frei.
	var angle := PI * smoothstep(0.0, 0.51, t) - 0.28 * sin(PI * smoothstep(0.51, 0.74, t))
	for side: int in [-1, 1]:
		var pivot := Vector3.RIGHT * 0.649 * side
		var leaf := frame * Transform3D(Basis(Vector3.BACK, -side * angle), pivot)
		if side > 0:
			leaf.basis *= Basis(Vector3.UP, PI)
		batch.set_instance_transform(batch.visible_instance_count, leaf)
		batch.visible_instance_count += 1
	for i in PARTS:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i + frame.origin.z)
		var point := ray * (0.32 + t * (0.63 + 0.28 * cos(i)))
		point.y += (2.31 + sin(i)) * t * (1.0 - t)
		var spin := Basis(ray, (i + 3) * t)
		var size := Vector3(0.13, 0.08, 0.171) * (0.65 if i % 2 else 1.0)
		multimesh.set_instance_transform(_count, frame * Transform3D(spin * Basis.from_scale(size), point))
		multimesh.set_instance_color(_count, tint.srgb_to_linear())
		_count += 1
