extends RefCounted

# Die Oberseite hat eigene Wegkoordinaten. Die Zuordnung zum Weltboden
# ist umkehrbar und bleibt auch für gespeicherte Ziele eindeutig.
const SHIFT := Vector2(0, -40)
const DECK := Rect2(-15, -86, 30, 4)
const RISE := 3.4
const WEST := Vector2(-15, -44)
const EAST := Vector2(15, -44)
const RAMPS := [Rect2(-14.5, -46, 5.5, 4), Rect2(9, -46, 5.5, 4)]


static func upper(p: Vector2) -> bool:
	return p.y < -64


static func flat(p: Vector2) -> Vector2:
	return p - SHIFT if upper(p) else p


static func inside(p: Vector2) -> bool:
	# Rect2 schließt seine rechte Kante aus. Dort liegt der östliche Treppenfuß.
	return DECK.has_point(p) or p == EAST + SHIFT


static func height(p: Vector2) -> float:
	return RISE * clampf((15 - absf(p.x)) / 6, 0, 1) if upper(p) else 0.0


static func join(a: Vector2, b: Vector2) -> bool:
	return upper(a) != upper(b) and flat(a) in [WEST, EAST] and flat(a) == flat(b)


static func roof(p: Vector2) -> bool:
	return DECK.has_point(p + SHIFT) and absf(p.x) < 9


static func covered(p: Vector2) -> bool:
	return absf(p.x) < 9 and p.y >= -49.5 and p.y < -42


static func hidden(p: Vector2, hero: Vector2) -> bool:
	return absf(p.x) < 9 and upper(p) and covered(hero)


static func shot(a: Vector2, b: Vector2) -> bool:
	var top := a if upper(a) else b
	var low := b if upper(a) else a
	if roof(low):
		return false
	var origin := flat(top)
	if absf(low.y + 44) < 2:
		return absf(top.x) > 10
	var edge := -44 + signf(low.y + 44) * 2
	var x := lerpf(top.x, low.x, (edge - origin.y) / (low.y - origin.y))
	return absf(x) < 3 or absf(x) > 7


static func path(room, a: Vector2, b: Vector2) -> PackedVector2Array:
	var top := a if upper(a) else b
	var low := b if upper(a) else a
	var best := INF
	var route := PackedVector2Array()
	for foot: Vector2 in [WEST, EAST]:
		var steps: PackedVector2Array = room.path(low, foot)
		if steps.is_empty():
			continue
		var candidate := PackedVector2Array([low])
		candidate.append_array(steps)
		candidate.append(foot + SHIFT)
		candidate.append(top)
		var length := 0.0
		for i in range(1, candidate.size()):
			length += flat(candidate[i - 1]).distance_to(flat(candidate[i]))
		if length < best:
			best = length
			route = candidate
	if upper(a):
		route.reverse()
	while not route.is_empty() and route[0] == a:
		route.remove_at(0)
	return route


static func pick(ground: Vector2, slope: Vector2, covered: bool) -> Vector2:
	# Schnitt mit Podest und beiden linearen Rampen, von oben nach unten.
	var top := ground + slope * RISE + SHIFT
	if not covered and DECK.has_point(top) and absf(top.x) <= 9:
		return top
	for side in [-1, 1]:
		var rise: float = RISE * (15 - side * ground.x) / (6 + side * slope.x * RISE)
		var point := ground + slope * rise + SHIFT
		if rise >= 0 and rise <= RISE and DECK.has_point(point) and point.x * side >= 9:
			return point
	return Vector2.INF if upper(ground) else ground
