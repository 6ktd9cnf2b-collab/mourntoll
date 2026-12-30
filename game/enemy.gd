extends RefCounted

const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const NAMES := {
	"warden": "Glockenhüter", "archer": "Ascheschütze", "lancer": "Gratspieß",
	"cantor": "Kantor", "stalker": "Wegschneider", "hound": "Hetzer",
	"skeleton_sword": "Knochenwache", "skeleton_axe": "Hornschütze", "skeleton_pike": "Speerwache",
	"gnome": "Grubengnom", "troll": "Steintroll", "vampire": "Vampir",
	"boss": "Erzgießer",
}
const STATS := {
	"warden": Fighter.WARDEN,
	"archer": {"max_hp": 52, "damage": 21, "reach": 5.6, "windup": 1.0, "recovery": 1.6},
	"lancer": {"max_hp": 78, "damage": 29, "reach": 3.4, "windup": 0.85, "recovery": 1.4},
	"cantor": {"max_hp": 68, "damage": 28, "reach": 3.8, "windup": 1.2, "recovery": 1.5},
	"stalker": {"max_hp": 64, "damage": 23, "reach": 4.1, "windup": 0.85, "recovery": 1.3},
	"hound": {"max_hp": 46, "damage": 14, "reach": 1.3, "windup": 0.6, "recovery": 0.95},
	"skeleton_sword": {"max_hp": 96, "damage": 30, "reach": 1.85, "windup": 0.72, "recovery": 0.8},
	"skeleton_axe": {"max_hp": 84, "damage": 35, "reach": 5.2, "windup": 1.05, "recovery": 1.55},
	"skeleton_pike": {"max_hp": 72, "damage": 26, "reach": 2.06, "windup": 0.9, "recovery": 1.35},
	"gnome": {"max_hp": 40, "damage": 13, "reach": 1.0, "windup": 0.55, "recovery": 0.95},
	"troll": {"max_hp": 135, "damage": 42, "reach": 2.5, "windup": 1.25, "recovery": 1.8},
	"vampire": {"max_hp": 75, "damage": 24, "reach": 4.5, "windup": 1.0, "recovery": 1.55},
	"boss": {"max_hp": 210, "damage": 44, "reach": 2.5, "windup": 1.15, "recovery": 1.55},
}
const SPEED := {
	"warden": 2.6, "archer": 2.0, "lancer": 2.9, "cantor": 1.7, "stalker": 3.3, "hound": 4.4,
	"skeleton_sword": 3.1, "skeleton_axe": 2.4, "skeleton_pike": 2.7,
	"gnome": 4.6, "troll": 1.9, "vampire": 3.5,
	"boss": 2.4,
}
const DRAIN := 10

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


func _init(type: String, spawn: Vector2, in_horde := false) -> void:
	kind = type
	fighter = Fighter.new(STATS[kind])
	if in_horde:
		# Mit der Startwaffe fallen Schützen und Schwertträger nach einem Treffer.
		fighter.max_hp = 24 if kind == "skeleton_pike" else 15
		fighter.hp = fighter.max_hp
		fighter.damage = 21
	pos = spawn
	radius = fighter.reach
	match kind:
		"archer", "lancer", "skeleton_pike", "skeleton_axe":
			line = true
			radius = {"archer": 0.42, "lancer": 0.8, "skeleton_pike": 0.38, "skeleton_axe": 0.38}[kind]
		"cantor":
			inner = 1.75
		"stalker":
			radius = 1.65
		"vampire":
			radius = 1.35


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
		var length := 4.8 if kind == "boss" else fighter.reach
		if kind in ["skeleton_pike", "skeleton_axe"]:
			# Die runde Kappe endet genau an der Waffenreichweite.
			length -= radius
		end = _line_end(room, length)
	elif kind == "stalker":
		center = target.move_toward(goal, 3.25)
		aim = center
	elif kind == "vampire":
		center = target


func advance_attack(delta: float, hero: Fighter, point: Vector2, room: Room) -> void:
	var hits := fighter.phase == Fighter.Phase.WINDUP and contains(point) and room.clear(pos, point)
	var before := hero.hp
	fighter.advance_attack(delta, hero, hits)
	if kind == "vampire" and hero.hp < before:
		fighter.hp = mini(fighter.max_hp, fighter.hp + mini(DRAIN, before - hero.hp))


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
