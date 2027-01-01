extends RefCounted

# Ortsplan in Kamerarichtung. X läuft nach rechts, Z zum Betrachter.
const EAST := Vector2(1, -1) * 0.70710678118
const FRONT := Vector2(1, 1) * 0.70710678118
const OUTSIDE := 99
const START := FRONT * 7.87
const MILLER := -5.85 * EAST - 3.15 * FRONT
const SEXTON := 5.84 * EAST - 2.15 * FRONT
const BORDER := [
	# Vom Galgen hinter den Häusern an der Schmiede vorbei zur Mühle.
	Vector2(-22.0, -9.6), Vector2(-21.7, 0.5), Vector2(-18.9, 1.0), Vector2(-17.7, -0.5),
	Vector2(-17.3, -4.88), Vector2(-13.1, -4.8), Vector2(-12.2, 0.25), Vector2(-10.5, 1.07),
	Vector2(-7.3, 1.0), Vector2(-5.6, -0.5),
	# Kirchplatz, Abstieg und Gräber.
	Vector2(-6.97, -3.16), Vector2(-6.0, -3.8), Vector2(-4.83, -2.0), Vector2(-3.3, -1.7),
	Vector2(-2.1, -0.45), Vector2(-0.88, -0.4), Vector2(0.0, -1.85), Vector2(0.91, -1.85),
	Vector2(1.15, 0.55), Vector2(4.87, 0.55), Vector2(5.57, -2.9), Vector2(6.96, -2.0),
	Vector2(6.35, 0.6),
	# Östliche Gasse um den Hof der Krämerin.
	Vector2(6.7, 1.74), Vector2(10.1, 1.3), Vector2(12.4, 0.2), Vector2(13.7, -4.51),
	Vector2(18.1, -7.88), Vector2(21.0, -6.5), Vector2(21.0, -2.11), Vector2(18.9, -1.2),
	Vector2(19.88, 0.8), Vector2(22.91, 1.0), Vector2(24.0, -0.91), Vector2(26.0, -1.0),
	Vector2(27.0, 3.0), Vector2(26.0, 8.0), Vector2(23.4, 10.6), Vector2(24.0, 13.3),
	Vector2(16.0, 15.02), Vector2(12.8, 11.9), Vector2(11.9, 8.0), Vector2(10.7, 6.43),
	Vector2(10.1, 3.8), Vector2(7.81, 2.52), Vector2(6.52, 2.88), Vector2(6.08, 2.91),
	# Vordere Ruinen und der Weg am alten Brunnen.
	Vector2(4.5, 3.52), Vector2(3.2, 5.0), Vector2(2.0, 7.15), Vector2(1.56, 8.1),
	Vector2(-3.48, 8.1), Vector2(-3.07, 6.72), Vector2(-2.85, 4.45), Vector2(-4.7, 3.22),
	Vector2(-6.5, 2.73),
	# Zurück über den unteren Weg hinter der Schmiede.
	Vector2(-8.1, 3.55), Vector2(-9.43, 5.6), Vector2(-11.6, 6.0), Vector2(-12.94, 10.18),
	Vector2(-17.2, 13.23), Vector2(-21.1, 11.3), Vector2(-24.0, 12.4), Vector2(-26.8, 10.6),
	Vector2(-27.7, 4.87), Vector2(-26.1, 1.35), Vector2(-27.4, -3.6), Vector2(-26.8, -10.0),
]

# Der Säulenrest und die beiden eingestürzten Häuser bleiben ausgespart.
const ISLANDS := [
	[Vector2(3.21, 0.93), Vector2(4.62, 0.92), Vector2(4.82, 1.62), Vector2(3.53, 2.1)],
	[Vector2(-16.0, 4.8), Vector2(-14.0, 4.4), Vector2(-13.6, 6.4), Vector2(-15.42, 7.42), Vector2(-17.9, 5.91)],
	[Vector2(14.4, 1.7), Vector2(16.8, 2.43), Vector2(16.1, 5.3), Vector2(13.67, 4.1)],
]

static var _paths := _build()


static func _build() -> PolygonPathFinder:
	var graph := PolygonPathFinder.new()
	var corners := PackedVector2Array()
	var edges := PackedInt32Array()
	for loop: Array in [BORDER] + ISLANDS:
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
	# Beim Einstieg bleibt die Kirche im Blick. In den Gassen folgt
	# die Kamera der Figur, sodass die nächsten Abzweige sichtbar werden.
	var x := position.dot(EAST)
	var z := position.dot(FRONT)
	var outer := smoothstep(3.0, 12.0, absf(x))
	var focus_x := x - 0.67 * clampf(x, -5.0, 5.0)
	var focus_z := lerpf((z - START.dot(FRONT)) * 0.16, z - 1.7, outer)
	return EAST * focus_x + FRONT * focus_z
