extends RefCounted

# Die zweite Koordinate entspricht der Z-Achse der Szene.
const BOUNDS := Rect2(-8, -7, 16, 14)
const PILLAR := Rect2(-1.75, -1.75, 1.5, 1.5)
const WALLS := [Rect2(3.2, -7, 0.6, 7), Rect2(3.2, 2, 0.6, 5)]
const RADIUS := 0.38

var _blocks: Array[AABB] = []
var _graph := AStar2D.new()


func _init() -> void:
	# AABB unterstützt Streckenschnitte. Alle Wege liegen in der Ebene y = 0.
	for rect: Rect2 in [PILLAR] + WALLS:
		var origin := Vector3(rect.position.x, -1, rect.position.y)
		_blocks.append(AABB(origin, Vector3(rect.size.x, 2, rect.size.y)))

	# Ein Zentimeter Abstand verhindert, dass die eigene Ecke den Weg sperrt.
	for rect: Rect2 in [PILLAR] + WALLS:
		var padded := rect.grow(RADIUS + 0.01)
		for x in [padded.position.x, padded.end.x]:
			for z in [padded.position.y, padded.end.y]:
				var corner := Vector2(x, z)
				if walkable(corner):
					_connect_visible(corner)


func walkable(point: Vector2) -> bool:
	return _unblocked(point, point, RADIUS)


func clear(from: Vector2, to: Vector2) -> bool:
	return _unblocked(from, to, 0.0)


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _unblocked(from, to, RADIUS):
		return PackedVector2Array([to])
	if not walkable(from) or not walkable(to):
		return PackedVector2Array()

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
		if _unblocked(point, _graph.get_point_position(other), RADIUS):
			_graph.connect_points(id, other)
	return id


func _unblocked(from: Vector2, to: Vector2, margin: float) -> bool:
	var floor_area := BOUNDS.grow(-margin)
	if not floor_area.has_point(from) or not floor_area.has_point(to):
		return false
	var a := Vector3(from.x, 0, from.y)
	var b := Vector3(to.x, 0, to.y)
	for block in _blocks:
		if block.grow(margin).intersects_segment(a, b) != null:
			return false
	return true
