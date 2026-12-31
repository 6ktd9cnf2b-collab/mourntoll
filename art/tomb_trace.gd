extends "res://art/tomb_relic.gd"

const HEIGHT := 1.58
const WATER_START := Story.SOURCE.x + 0.41
const WATER_END := Story.BASIN.x - 0.56

var markers := PackedVector2Array()
var _story: Story
var _waterway: MeshInstance3D
var _wedge: Node3D
var _fill := 0.0
var _mirrors: Array[Node3D] = []
var _light_path: Node3D


func build(story: Story, door := Vector2.INF) -> void:
	name = "Trace"
	_story = story
	if door.is_finite():
		_trail(door)
	elif story.id == Story.RILL:
		_rill()
		_fill = 1.0 if story.solved() else 0.0
		advance(0.0)
	else:
		_niche()
		reflect()
	_finish(1.6)


func _point(at: Vector2, height := 0.0) -> Vector3:
	return Vector3(at.x, height, at.y)


func _trail(door: Vector2) -> void:
	var axis := door.normalized()
	var frame := Basis.looking_at(_point(axis))
	var wet := _story.id == Story.RILL
	for i in range(1, floori(door.length())):
		var point := axis * i
		markers.append(point)
		var at := _point(point, 0.034)
		for side: int in [-1, 1]:
			var tilt := frame * Basis(Vector3.UP, side * 0.9)
			var mark := at + frame.x * side * 0.19
			_box(mark, Vector3(0.13, 0.018, 0.57), SLATE, tilt)
			_box(mark + Vector3.UP * 0.012, Vector3(0.06, 0.012, 0.53), GLASS if wet else IVORY, tilt, true)
		if wet:
			_post(at + frame.z * 0.29, 0.074, 0.072, 0.016, GLASS, 8, true)
		else:
			_box(at + frame.z * 0.29, Vector3(0.17, 0.02, 0.17), IVORY,
				frame * Basis(Vector3.UP, PI / 4), true)


func _source() -> void:
	var at := _point(Story.SOURCE)
	_post(at, 0.55, 0.49, 0.18, ROCK, 8)
	_post(at + Vector3.UP * 0.18, 0.36, 0.32, 1.16, BRONZE)
	for y in [0.24, 0.39, 1.32]:
		_post(at + Vector3.UP * y, 0.39, 0.39, 0.06, GOLD)
	_post(at + Vector3.UP * 1.38, 0.43, 0.1, 0.34, ROCK)
	_post(at + Vector3.UP * 1.72, 0.105, 0, 0.2, GOLD)
	for i in 8:
		var turn := Basis(Vector3.UP, i * TAU / 8)
		_box(at + turn.z * 0.32 + Vector3.UP * 0.86, Vector3(0.073, 0.74, 0.06), GOLD, turn)


func _rill() -> void:
	_source()
	var start := _point(Story.SOURCE)
	_box(start + Vector3(0.34, 0.37, 0), Vector3(0.31, 0.32, 0.61), GOLD)
	_box(start + Vector3(0.5, 0.31, 0), Vector3(0.025, 0.19, 0.47), GLASS, Basis.IDENTITY, true)
	_light(start + Vector3(0.75, 0.63, 0), GLASS, 1.7, 2.4)
	var length := WATER_END - WATER_START
	var center := Vector3((WATER_START + WATER_END) * 0.5, 0, start.z)
	_box(center + Vector3.UP * 0.05, Vector3(length, 0.1, 0.66), SLATE)
	for i in 16:
		var p := Vector2(WATER_START + (i + 0.5) * length / 16, start.z)
		markers.append(p)
		for side: int in [-1, 1]:
			var curb := _point(p, 0.12) + Vector3.BACK * 0.36 * side
			_box(curb, Vector3(0.49, 0.24, 0.13), ROCK)
			if i % 2 == 0:
				_box(curb + Vector3.UP * 0.13, Vector3(0.054, 0.018, 0.14), GOLD)
	_waterway = _water("Rill", center + Vector3.UP * 0.205, Vector2(length, 0.62), false)
	_basin(_point(Story.BASIN))
	markers.append(Story.BASIN)
	var plug := Parts.new()
	plug.name = "Wedge"
	plug.position = _point(Story.WEDGE)
	plug._box(Vector3.UP * 0.39, Vector3(0.24, 0.72, 0.79), BRONZE)
	for y in [0.28, 0.68]:
		plug._box(Vector3.UP * y, Vector3(0.3, 0.075, 0.86), GOLD)
	plug._box(Vector3.UP * 0.87, Vector3(0.19, 0.33, 0.19), SLATE)
	plug._box(Vector3.UP * 1.05, Vector3(0.19, 0.13, 0.84), IVORY, Basis.IDENTITY, true)
	plug._finish()
	_wedge = plug
	add_child(plug)


func advance(delta: float) -> void:
	if not _waterway:
		return
	if _story.solved():
		_fill = move_toward(_fill, 1.0, delta / 1.7)
	var lift := smoothstep(0.0, 0.18, _fill)
	_wedge.position = _point(Story.WEDGE, 0.52 * lift) + Vector3.FORWARD * lift
	_wedge.rotation.x = -1.32 * lift
	var before := inverse_lerp(WATER_START, WATER_END, Story.WEDGE.x)
	var front := lerpf(before, 1.0, smoothstep(0.05, 0.74, _fill))
	_waterway.mesh.material.set_shader_parameter("fill", front)
	var depth := smoothstep(0.71, 1.0, _fill)
	pool.visible = depth > 0.0
	pool.mesh.material.set_shader_parameter("fill", depth)
	pool.position.y = lerpf(0.12, 0.2, depth)


func _niche() -> void:
	_source()
	markers.append(Story.SOURCE)
	_box(_point(Story.SOURCE, HEIGHT) + Vector3.RIGHT * 0.33, Vector3(0.38, 0.31, 0.31), IVORY,
		Basis(Vector3.RIGHT, PI / 4), true)
	for point in _story.controls():
		markers.append(point)
		var at := _point(point)
		_post(at, 0.56, 0.48, 0.21, ROCK, 12)
		_post(at + Vector3.UP * 0.21, 0.47, 0.47, 0.06, GOLD, 12)
		_post(at + Vector3.UP * 0.27, 0.15, 0.08, 0.82, BRONZE)
		_post(at + Vector3.UP * 0.86, 0.15, 0.15, 0.06, GOLD)
		var mirror := Parts.new()
		mirror.position = at + Vector3.UP * HEIGHT
		mirror._box(Vector3.ZERO, Vector3(0.92, 0.92, 0.08), GLASS, Basis.IDENTITY, true)
		for side in [-1, 1]:
			var facet := Vector3(0.22, -0.22, side * 0.046)
			mirror._box(facet, Vector3(0.46, 0.036, 0.01), IVORY, Basis(Vector3.BACK, PI / 4), true)
			mirror._box(facet + Vector3(0.096, -0.096, 0), Vector3(0.28, 0.02, 0.01), IVORY,
				Basis(Vector3.BACK, PI / 4), true)
			mirror._box(Vector3.RIGHT * side * 0.48, Vector3(0.09, 1.04, 0.14), GOLD)
			mirror._box(Vector3.UP * side * 0.48, Vector3(1.04, 0.09, 0.14), GOLD)
			mirror._box(Vector3.UP * side * 0.57, Vector3(0.14, 0.14, 0.17), IVORY,
				Basis(Vector3.BACK, PI / 4), true)
		mirror._finish(1.24)
		add_child(mirror)
		_mirrors.append(mirror)
	_tablet(_point(Story.TABLET), PI / 4, false)
	markers.append(Story.TABLET)


func reflect() -> void:
	if _mirrors.is_empty():
		return
	for i in 2:
		_mirrors[i].rotation.y = _story.mirror_angle(i)
	if _light_path:
		_light_path.free()
	var path := Parts.new()
	path.name = "LightPath"
	var rays := _story.rays()
	for i in range(1, rays.size()):
		var a := _point(rays[i - 1], HEIGHT)
		var b := _point(rays[i], HEIGHT)
		var beam := Basis.looking_at(b - a)
		path._box((a + b) * 0.5, Vector3(0.057, 0.057, a.distance_to(b)), IVORY, beam, true)
		path._light(a + (b - a).normalized() * 0.49, IVORY, 1.8, 2.45)
	# Die letzte Lichtspur endet an der Kerbe oder im Staub der Kammer.
	var end := _point(rays[-1], HEIGHT)
	if not _story.solved():
		path._box(end, Vector3(0.17, 0.17, 0.17), IVORY, Basis(Vector3.BACK, PI / 4), true)
	path._light(end + Vector3(0.38, 0.06, 0.35), IVORY, 2.6, 2.4)
	inscription.visible = _story.solved()
	path._finish(2.2)
	_light_path = path
	add_child(path)
