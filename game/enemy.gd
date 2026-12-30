extends RefCounted

const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const NAMES := {
	"warden": "Glockenhüter", "archer": "Ascheschütze", "lancer": "Gratspieß",
	"cantor": "Kantor", "stalker": "Wegschneider", "hound": "Hetzer",
	"boss": "Erzgießer",
}
const STATS := {
	"warden": Fighter.WARDEN,
	"archer": {"max_hp": 52, "damage": 21, "reach": 5.6, "windup": 1.0, "recovery": 1.6},
	"lancer": {"max_hp": 78, "damage": 29, "reach": 3.4, "windup": 0.85, "recovery": 1.4},
	"cantor": {"max_hp": 68, "damage": 28, "reach": 3.8, "windup": 1.2, "recovery": 1.5},
	"stalker": {"max_hp": 64, "damage": 23, "reach": 4.1, "windup": 0.85, "recovery": 1.3},
	"hound": {"max_hp": 46, "damage": 14, "reach": 1.3, "windup": 0.6, "recovery": 0.95},
	"boss": {"max_hp": 210, "damage": 44, "reach": 2.5, "windup": 1.15, "recovery": 1.55},
}
const SPEED := {
	"warden": 2.6, "archer": 2.0, "lancer": 2.9, "cantor": 1.7, "stalker": 3.3, "hound": 4.4,
	"boss": 2.4,
}

var kind: String
var fighter: Fighter
var pos: Vector2
var aim: Vector2
var center: Vector2
var end: Vector2
var radius: float
var inner := 0.0
var line := false
var _next_line := false


func _init(type: String, spawn: Vector2) -> void:
	kind = type
	fighter = Fighter.new(STATS[kind])
	pos = spawn
	radius = fighter.reach
	match kind:
		"archer", "lancer":
			line = true
			radius = 0.42 if kind == "archer" else 0.8
		"cantor":
			inner = 1.75
		"stalker":
			radius = 1.65


func begin_attack(target: Vector2, goal: Vector2, room: Room) -> void:
	if not fighter.begin_attack():
		return
	# Die Warnung bleibt bis zum Treffer fest in der Welt.
	aim = target
	center = pos
	if kind == "boss":
		# Der zweite Schlag reicht über den Rückzugsort des ersten hinaus.
		line = _next_line
		_next_line = not line
		radius = 0.95 if line else fighter.reach
	if line:
		end = _line_end(room, 4.8 if kind == "boss" else fighter.reach)
	elif kind == "stalker":
		center = target.move_toward(goal, 3.25)
		aim = center


func _line_end(room: Room, length: float) -> Vector2:
	var direction := pos.direction_to(aim) if aim != pos else Vector2.RIGHT
	var tip := pos + direction * length
	if room.clear(pos, tip):
		return tip
	# Die runde Spitze an der ersten Wand abschneiden, auf etwa 1 cm genau.
	var near := 0.0
	var far := length
	while far - near > 0.01:
		var middle := (near + far) * 0.5
		if room.clear(pos, pos + direction * middle):
			near = middle
		else:
			far = middle
	return pos + direction * maxf(0.01, near - radius)


func retreat(target: Vector2, room: Room, delta: float) -> void:
	if kind != "archer" or fighter.progress() < 0.6 or pos.distance_to(target) >= 3:
		return
	var next := pos + target.direction_to(pos) * minf(delta * SPEED[kind], 1.0)
	if room.path(pos, next).size() == 1:
		pos = next


func contains(point: Vector2) -> bool:
	if line:
		var nearest := Geometry2D.get_closest_point_to_segment(point, center, end)
		return nearest.distance_to(point) <= radius
	var distance := center.distance_to(point)
	return distance >= inner and distance <= radius
