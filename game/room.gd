extends RefCounted

const Hall = preload("res://game/hall.gd")

# Die zweite Koordinate entspricht der Z-Achse der Szene.
const BOUNDS := Rect2(-8, -7, 16, 14)
const PILLAR := Rect2(-1.75, -1.75, 1.5, 1.5)
const WALLS := [Rect2(3.2, -7, 0.6, 7), Rect2(3.2, 2, 0.6, 5)]
const RADIUS := 0.38
const PILLAR_CENTERS := [
	[Vector2(-1, -1)],
	[Vector2(-3, -3), Vector2(3, 3)],
	[Vector2(-3, 3), Vector2(2, -3)],
	[Vector2(-3, -3), Vector2(-3, 3), Vector2(3, 3)],
]
# Die versetzten Inseln brechen die Sichtachsen zwischen den Durchgängen.
const SALT_ROCKS := [
	[Rect2(-5.1, -3.0, 2.9, 2.4), Rect2(-0.4, -1.6, 1.8, 3.3), Rect2(2.7, 1.6, 2.4, 3.1)],
	[Rect2(-5.3, -4.7, 1.8, 3.2), Rect2(1.4, 1.0, 3.2, 1.8), Rect2(-2.9, 2.4, 1.9, 2.5)],
	[Rect2(-3.3, -2.9, 2.4, 1.8), Rect2(1.6, -4.1, 1.8, 3.4), Rect2(-2.4, 1.9, 1.6, 3.0)],
	[Rect2(-1.9, -1.4, 3.5, 1.6), Rect2(-2.8, 2.2, 1.8, 2.4), Rect2(3.5, -2.1, 2.1, 3.3)],
]
# Seitliche Öfen lassen Platz für einen durchgehenden Mittelgang.
const FOUNDRY_FURNACES := [
	[Rect2(-5.3, -3.6, 1.9, 1.9), Rect2(3.4, -3.6, 1.9, 1.9), Rect2(3.4, 1.7, 1.9, 1.9)],
	[Rect2(-5.4, -1, 2, 2), Rect2(3.4, -1, 2, 2)],
	[Rect2(-5.4, -4.4, 2, 2), Rect2(3.4, 2.4, 2, 2)],
	[Rect2(-5.2, -3.8, 1.8, 1.8), Rect2(-5.2, 1.6, 1.8, 1.8), Rect2(3.6, -0.9, 1.8, 1.8)],
]

var variant: int
var hall: Hall
var bounds := BOUNDS
var pillars: Array[Rect2] = []
var walls: Array[Rect2] = []
var doors: Array[Vector2i]
var _blocks: Array[AABB] = []
var _walking_blocks: Array[AABB] = []
var _graph := AStar2D.new()


func _init(layout := 0, passages: Array[Vector2i] = [], depth := 0, extension: Hall = null, open_center := false) -> void:
	variant = layout
	doors = passages
	hall = extension
	if not open_center and (not hall or hall.expedition.is_empty()):
		_crypt(depth)
	# AABB unterstützt Streckenschnitte. Alle Wege liegen in der Ebene y = 0.
	if hall:
		bounds = hall.bounds
	for rect in obstacles():
		var origin := Vector3(rect.position.x, -1, rect.position.y)
		var block := AABB(origin, Vector3(rect.size.x, 2, rect.size.y))
		_blocks.append(block)
		_walking_blocks.append(block.grow(RADIUS))


func obstacles() -> Array[Rect2]:
	var result := pillars + walls
	if hall:
		result.append_array(hall.blocks())
	return result


func _crypt(depth: int) -> void:
	if hall and hall.final_arena:
		pillars.assign([Rect2(-4.42, -0.22, 1.52, 1.12), Rect2(1.0, 0.07, 1.73, 1.14)])
		return
	match depth:
		1: pillars.assign(SALT_ROCKS[variant])
		2: pillars.assign(FOUNDRY_FURNACES[variant])
		_:
			if variant == 0:
				walls.assign(WALLS)
			for center: Vector2 in PILLAR_CENTERS[variant]:
				pillars.append(Rect2(center - PILLAR.size * 0.5, PILLAR.size))
	if hall and depth > 0 and hall.offset != 0:
		# Nur die seitlichen Inseln versetzen. Die Mitte und der Rüstungsfund bleiben frei.
		for i in pillars.size():
			var x := pillars[i].get_center().x
			if absf(x) > 2.0:
				pillars[i].position.y += signf(x) * hall.offset * 1.25


func _build_graph() -> void:
	# Ein Zentimeter Abstand verhindert, dass die eigene Ecke den Weg sperrt.
	for block in _blocks:
		var padded := block.grow(RADIUS + 0.01)
		for x in [padded.position.x, padded.end.x]:
			for z in [padded.position.z, padded.end.z]:
				var corner := Vector2(x, z)
				if walkable(corner):
					_connect_visible(corner)


func door_point(direction: Vector2i) -> Vector2:
	return Vector2(direction) * (bounds.size * 0.5 - Vector2.ONE * 0.6)


func arrival(direction: Vector2i) -> Vector2:
	return door_point(direction) - Vector2(direction) * 1.2


# Je Achse gehört das äußere Sechstel zu den Ecken. Die mittigen
# Türschwellen bleiben damit auch in kleinen Räumen frei.
func corner_at(point: Vector2) -> int:
	var offset := point - bounds.get_center()
	if absf(offset.x) < bounds.size.x / 3.0 or absf(offset.y) < bounds.size.y / 3.0:
		return 0
	return 1 << (int(offset.x > 0) + 2 * int(offset.y > 0))


func walkable(point: Vector2) -> bool:
	return can_step(point, point)


func clear(from: Vector2, to: Vector2) -> bool:
	return _unblocked(from, to, bounds, _blocks)


func can_step(from: Vector2, to: Vector2) -> bool:
	return _unblocked(from, to, bounds.grow(-RADIUS), _walking_blocks)


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if can_step(from, to):
		return PackedVector2Array([to])
	if not walkable(from) or not walkable(to):
		return PackedVector2Array()

	if _graph.get_point_count() == 0:
		_build_graph()
	var start := _connect_visible(from)
	var goal := _connect_visible(to)
	var route := _graph.get_point_path(start, goal)
	_graph.remove_point(goal)
	_graph.remove_point(start)
	return route.slice(1)


func _connect_visible(point: Vector2) -> int:
	var id := _graph.get_point_count()
	_graph.add_point(id, point)
	for other in id:
		if can_step(point, _graph.get_point_position(other)):
			_graph.connect_points(id, other)
	return id


func _unblocked(from: Vector2, to: Vector2, floor_area: Rect2, blocks: Array[AABB]) -> bool:
	if not floor_area.has_point(from) or not floor_area.has_point(to):
		return false
	var a := Vector3(from.x, 0, from.y)
	var b := Vector3(to.x, 0, to.y)
	for block in blocks:
		if block.intersects_segment(a, b) != null:
			return false
	return true
