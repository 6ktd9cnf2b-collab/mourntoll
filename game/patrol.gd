extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const FIRST := 3.0
const REST := 10.0
const WARNING := 1.1
const DIRECTIONS := 16
const MIN_DISTANCE := 3.0

var arrivals: Array[Vector2] = []
var remaining := REST
var active := false
var _sector: int


func _init(value: int, passage: bool) -> void:
	_sector = posmod(value, DIRECTIONS)
	if passage:
		remaining = FIRST


func rest() -> void:
	active = false
	arrivals.clear()
	remaining = REST


func defer_arrival() -> void:
	arrivals.clear()
	remaining = maxf(remaining, FIRST)


func advance(delta: float, game: Encounter, allowed: Callable) -> Array[Vector2]:
	remaining = move_toward(remaining, 0.0, delta)
	if remaining > 0.0:
		return []
	if arrivals.is_empty():
		_mark(game, allowed)
		_sector = (_sector + 7) % DIRECTIONS
		remaining = 1.0 if arrivals.is_empty() else WARNING
		return []
	# Belegte Markierungen verfallen. Ein Ersatz muss erneut angekündigt werden.
	var ready: Array[Vector2] = []
	for point in arrivals:
		var distance := point.distance_to(game.hero_pos)
		if distance < MIN_DISTANCE or distance > 9.0:
			continue
		if game.room.can_step(game.hero_pos, point) and allowed.call(point):
			ready.append(point)
	arrivals.clear()
	remaining = 1.0
	active = not ready.is_empty()
	return ready


func _mark(game: Encounter, allowed: Callable) -> void:
	# Unterwegs zuerst beide Flanken vor dem Pilger prüfen. Im Stand wechseln
	# die Richtungen unabhängig von den Zufallsfolgen für Grundriss und Beute.
	var axis := Vector2.from_angle(_sector * TAU / DIRECTIONS)
	if not game.route.is_empty():
		var lead := minf(7.5, Encounter.HERO_SPEED * game.hero.pace * WARNING + 1.8)
		# Ein naher Knick am Pfeiler ist schon vor Ablauf der Warnung passiert.
		for next in game.route:
			axis = game.hero_pos.direction_to(next)
			if game.hero_pos.distance_to(next) >= lead:
				break
		var ahead := game.hero_pos + axis * lead
		for side: float in [-3.6, 3.6, -3.1, 3.1, -4.5, 4.5]:
			_try_mark(ahead + axis.orthogonal() * side, game, allowed)
			if arrivals.size() == 2:
				return
	# Auf schmalen Stegen bleibt auch im inneren Kreis der Sicherheitsabstand erhalten.
	for radius: float in [6.0, 4.5, MIN_DISTANCE + 0.25]:
		for i in DIRECTIONS:
			var angle := (i * 5 + 2) * TAU / DIRECTIONS
			_try_mark(game.hero_pos + axis.rotated(angle) * radius, game, allowed)
			if arrivals.size() == 2:
				return


func _try_mark(point: Vector2, game: Encounter, allowed: Callable) -> void:
	if not arrivals.is_empty() and point.distance_to(arrivals[0]) < 2.0:
		return
	if game.room.can_step(game.hero_pos, point) and allowed.call(point):
		arrivals.append(point)
