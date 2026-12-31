extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const Room = preload("res://game/room.gd")
const DISTANCE := 3.0
const DURATION := 0.25
const WAIT := 2.0

var cooldown := 0.0
var drive := 0.0
var _start := Vector2.ZERO
var _goal := Vector2.ZERO
var _duration := DURATION
var _elapsed := DURATION


func active() -> bool:
	return _elapsed < _duration


func stop() -> void:
	_elapsed = _duration
	drive = 0.0


func begin(room: Room, enemies: Array[Enemy], origin: Vector2, target: Vector2, pace: float) -> bool:
	if cooldown > 0.0 or not target.is_finite():
		return false
	var reach := DISTANCE * pace
	var intended := origin.move_toward(target, reach)
	var end := _limit(room, enemies, origin, intended)
	if origin.distance_to(end) < Room.RADIUS:
		return false
	_duration = maxf(0.06, DURATION * origin.distance_to(end) / reach)
	_start = origin
	_goal = end
	_elapsed = 0.0
	cooldown = WAIT
	return true


func advance(delta: float, point: Vector2, enemies: Array[Enemy], room: Room) -> Vector2:
	cooldown = move_toward(cooldown, 0.0, delta)
	if is_zero_approx(cooldown):
		cooldown = 0.0
	if not active():
		return point
	_elapsed = move_toward(_elapsed, _duration, delta)
	var t := _elapsed / _duration
	var next := _start.lerp(_goal, smoothstep(0.0, 1.0, t))
	# Eine Wache kann nach dem Absprung in die Bahn treten.
	var result := _limit(room, enemies, point, next)
	if result != next or is_equal_approx(t, 1.0):
		stop()
	else:
		drive = 4.0 * t * (1.0 - t)
	return result


# Niemals um die Ecke lenken. Bei zu wenig Platz den letzten freien
# Punkt auf der Geraden suchen. Neun Halbierungen reichen für 7 mm.
static func _limit(room: Room, enemies: Array[Enemy], a: Vector2, b: Vector2) -> Vector2:
	if clear_path(room, enemies, a, b, true):
		return b
	var safe := a
	var blocked := b
	for i in 9:
		var middle := safe.lerp(blocked, 0.5)
		if clear_path(room, enemies, a, middle, true):
			safe = middle
		else:
			blocked = middle
	return safe


# Nur beim Spurt darf man sich aus einer Berührung nach hinten lösen.
static func clear_path(room: Room, enemies: Array[Enemy], a: Vector2, b: Vector2,
		retreat := false) -> bool:
	if not room.can_step(a, b):
		return false
	for foe in enemies:
		if foe.fighter.hp == 0 or (retreat and (foe.pos - a).dot(b - a) <= 0.0):
			continue
		var closest := a if a == b else Geometry2D.get_closest_point_to_segment(foe.pos, a, b)
		if foe.pos.distance_to(closest) < 2.0 * Room.RADIUS:
			return false
	return true
