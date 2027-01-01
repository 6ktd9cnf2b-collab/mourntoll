extends RefCounted

# Derselbe Umriss bestimmt den Treffer und die Bodenwarnung.
var start: Vector2
var end: Vector2
var radius: float
var inner: float
var origin: Vector2
var duration: float


func _init(a: Vector2, b: Vector2, width: float, source: Vector2, delay := 1.1, hole := 0.0) -> void:
	start = a
	end = b
	radius = width
	inner = hole
	origin = source
	duration = delay


func contains(point: Vector2) -> bool:
	var closest := start if start == end else Geometry2D.get_closest_point_to_segment(point, start, end)
	var distance := point.distance_to(closest)
	return distance <= radius and distance >= inner
