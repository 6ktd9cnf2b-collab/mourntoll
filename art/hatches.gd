extends MultiMeshInstance3D

const Ashlar = preload("res://art/ashlar.gd")
const LIMIT := 12
const DURATION := 0.74
const PARTS := 25
const GRAVE := Color("928575")
const OAK := Color("95623b")
const IRON := Color("535261")
const PIN := Color("bc8f55")
var _open: Array[Dictionary] = []
var _count := 0


func _init() -> void:
	name = "Hatches"
	var batch := MultiMesh.new()
	batch.mesh = Ashlar.build()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = PARTS * LIMIT
	batch.visible_instance_count = 0
	multimesh = batch
	var surface := Ashlar.material()
	surface.set_shader_parameter("depth", -1)
	material_override = surface
	set_instance_shader_parameter("ashlar", true)
	cast_shadow = SHADOW_CASTING_SETTING_OFF


func reset() -> void:
	_open.clear()
	multimesh.visible_instance_count = 0


func breach(origin: Vector3, depth: int) -> void:
	if _open.size() == LIMIT:
		_open.pop_front()
	var yaw := PI * 0.5 if absf(origin.x) > 7.5 else 0.0
	var tint := GRAVE if depth == 0 else OAK if depth == 1 else IRON
	_open.append({"frame": Transform3D(Basis(Vector3.UP, yaw), origin), "age": 0.0, "tint": tint})


func advance(delta: float) -> void:
	if _open.is_empty():
		return
	_count = 0
	for i in range(_open.size() - 1, -1, -1):
		var hatch := _open[i]
		hatch.age += delta
		if hatch.age >= DURATION:
			_open.remove_at(i)
		else:
			_lids(hatch.frame, hatch.tint, hatch.age / DURATION)
	multimesh.visible_instance_count = _count


func _lids(frame: Transform3D, tint: Color, t: float) -> void:
	var sink := smoothstep(0.65, 1.0, t)
	frame.origin.y += 0.092 - 0.28 * sink
	var pit := Color("a6380e") if tint == IRON else Color("100c11")
	_part(frame, Vector3.DOWN * 0.071, Vector3(1.3, 0.022, 1.54), pit)
	# Die Platten drehen sich um die äußere Kante, prallen kurz vom Boden
	# ab und versinken anschließend. Die Rahmen geben den Durchgang frei.
	var angle := PI * smoothstep(0.0, 0.51, t) - 0.28 * sin(PI * smoothstep(0.51, 0.74, t))
	for side: int in [-1, 1]:
		var pivot := Vector3.RIGHT * 0.649 * side
		var leaf := frame * Transform3D(Basis(Vector3.BACK, -side * angle), pivot)
		var bars := 2 if tint == GRAVE else 4
		var width := 0.642 / bars
		for i in bars:
			var p := Vector3.LEFT * side * width * (i + 0.5)
			var thick := 0.095 if tint == IRON else width - 0.012
			_part(leaf, p, Vector3(thick, 0.095, 1.54 - 0.036 * i), tint.darkened(i * 0.057))
		for edge: int in [-1, 1]:
			var end := Vector3.BACK * 0.48 * edge
			_part(leaf, end + Vector3(-0.31 * side, 0.046, 0), Vector3(0.62, 0.047, 0.112), IRON)
			_part(frame, pivot + end, Vector3(0.147, 0.161, 0.208), PIN)
		_part(leaf, Vector3(-0.466 * side, 0.051, 0), Vector3(0.09, 0.054, 0.38), PIN)
	for i in 6:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i + frame.origin.z)
		var point := ray * (0.32 + t * (0.63 + 0.28 * cos(i)))
		point.y += (2.31 + sin(i)) * t * (1.0 - t)
		var spin := Basis(ray, (i + 3) * t)
		_part(frame * Transform3D(spin, point), Vector3.ZERO, Vector3(0.13, 0.08, 0.171), tint)


func _part(frame: Transform3D, point: Vector3, size: Vector3, tint: Color) -> void:
	multimesh.set_instance_transform(_count, frame * Transform3D(Basis.from_scale(size), point))
	multimesh.set_instance_color(_count, tint.srgb_to_linear())
	_count += 1
