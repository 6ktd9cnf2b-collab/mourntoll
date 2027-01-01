extends RefCounted

# Ortsplan in Kamerarichtung. X läuft nach rechts, Z zum Betrachter.
const EAST := Vector2(1, -1) * 0.70710678118
const FRONT := Vector2(1, 1) * 0.70710678118
const OUTSIDE := 99
const START := FRONT * 7.87
const MILLER := -5.85 * EAST - 3.15 * FRONT
const SEXTON := 5.84 * EAST - 2.15 * FRONT
const BORDER := [
	# Hinter der Schmiede führt der Karrenweg bis vor die Mühle.
	Vector2(-5.65, 2.8), Vector2(-5.55, -0.5), Vector2(-6.97, -3.16),
	Vector2(-6.0, -3.8), Vector2(-4.83, -2.0), Vector2(-3.3, -1.7),
	# Säulenrest, Gräber und der offene Treppenschacht.
	Vector2(-2.1, -0.45), Vector2(-0.88, -0.4), Vector2(0.0, -1.85),
	Vector2(1.05, -1.85), Vector2(1.43, 0.21), Vector2(3.92, 0.21),
	Vector2(5.47, -2.9), Vector2(6.96, -2.0), Vector2(6.35, 0.6),
	# Vor dem Markt knickt die Fahrspur um die eingestürzte Mauer.
	Vector2(6.08, 2.91), Vector2(4.5, 3.52), Vector2(3.2, 5.0),
	Vector2(2.0, 7.15), Vector2(1.56, 8.1), Vector2(-3.48, 8.1),
	Vector2(-3.07, 6.72), Vector2(-2.85, 4.45), Vector2(-4.7, 3.22),
]

# Der Mauerstumpf in der östlichen Fahrspur lässt sich beidseitig umgehen.
const RUBBLE := [Vector2(3.12, 0.92), Vector2(4.23, 0.45), Vector2(4.66, 1.4), Vector2(3.44, 1.87)]

static var _paths := _build()


static func _build() -> PolygonPathFinder:
	var graph := PolygonPathFinder.new()
	var corners := PackedVector2Array()
	var edges := PackedInt32Array()
	for loop: Array in [BORDER, RUBBLE]:
		var start := corners.size()
		for i in loop.size():
			var point: Vector2 = loop[i]
			corners.append(EAST * point.x + FRONT * point.y)
			edges.append(start + i)
			edges.append(start + (i + 1) % loop.size())
	graph.setup(corners, edges)
	return graph


static func zone(point: Vector2) -> int:
	# Auch beim Zielwechsel genau an einer Polygonecke weiterlaufen.
	if point.is_finite() and (_paths.is_point_inside(point)
			or point.distance_squared_to(_paths.get_closest_point(point)) < 0.000001):
		return 0
	return OUTSIDE


static func approach(point: Vector2) -> Vector2:
	return _paths.get_closest_point(point)


static func route(start: Vector2, finish: Vector2) -> PackedVector2Array:
	if zone(start) == OUTSIDE or zone(finish) == OUTSIDE:
		return PackedVector2Array()
	var path := _paths.find_path(start, finish)
	if path.size() > 1:
		path.remove_at(0)
	return path


static func camera_offset(position: Vector2) -> Vector2:
	return (position - START) * 0.064
