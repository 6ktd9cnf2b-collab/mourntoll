extends RefCounted

# Die beiden Stege laufen waagrecht durchs Kamerabild. Innerhalb jedes
# Teilstücks ist die Fläche konvex. Die vier Übergänge liegen in den Überlappungen.
const EAST := Vector2(1, -1) * 0.70710678118
const FRONT := Vector2(1, 1) * 0.70710678118
const CROSSINGS := [-11.8, -4.55, 4.55, 11.8]
const MILLER := -17.4 * EAST - 2.2 * FRONT
const SEXTON := 17.4 * EAST - 2.2 * FRONT
const OUTSIDE := 99


static func zone(point: Vector2) -> int:
	var x := point.dot(EAST)
	var width := absf(x)
	var z := point.dot(FRONT)
	if width >= 11.45 and width <= 20.25 and z >= -2.6 and z <= 3.65:
		return 2 * int(signf(x))
	if width >= 4.35 and width <= 11.92 and z >= 0.25 and z <= 1.88:
		return int(signf(x))
	if absf(point.x) <= 4.35 and absf(point.y) <= 4.35 and point.x + point.y >= -3.85 and point.x + point.y <= 6.5:
		return 0
	return OUTSIDE


static func route(start: Vector2, finish: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	var current := zone(start)
	var goal := zone(finish)
	if current == OUTSIDE or goal == OUTSIDE:
		return result
	var step := signi(goal - current)
	while current != goal:
		var gate := mini(current, current + step) + 2
		result.append(EAST * CROSSINGS[gate] + FRONT)
		current += step
	result.append(finish)
	return result


# Am Platz steht die Kamera still, an beiden Stegenden beschleunigt und
# bremst sie auf je zwei Metern. In der Mitte ist die Geschwindigkeit konstant.
static func camera_offset(position: Vector2) -> Vector2:
	var x := position.dot(EAST)
	var d := clampf(absf(x) - 4.8, 0.0, 12.6)
	var shift := d - 1.0
	if d < 2:
		shift = d * d * 0.25
	elif d > 10.6:
		shift = 10.6 - (12.6 - d) ** 2 * 0.25
	return EAST * signf(x) * shift * (16.0 / 10.6)
