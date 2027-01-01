extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const NAMES := {
	"warden": "Glockenhüter", "archer": "Ascheschütze", "lancer": "Gratspieß",
	"mage": "Teuflischer Magier", "cantor": "Kantor", "stalker": "Wegschneider", "hound": "Hetzer",
	"skeleton_sword": "Knochenwache", "skeleton_axe": "Hornschütze", "skeleton_pike": "Speerwache",
	"gnome": "Grubengnom", "troll": "Steintroll", "vampire": "Vampir",
	"boss": "Erzgießer", "stag": "Moorhirsch", "owl": "Eisuhu", "moth": "Nachtpfau",
}
const STATS := {
	"warden": Fighter.WARDEN,
	"archer": {"max_hp": 52, "damage": 21, "reach": 5.6, "windup": 1.0, "recovery": 1.6},
	"lancer": {"max_hp": 78, "damage": 29, "reach": 3.4, "windup": 0.85, "recovery": 1.4},
	"mage": {"max_hp": 52, "damage": 23, "reach": 5.2, "windup": 1.15, "recovery": 1.6},
	"cantor": {"max_hp": 68, "damage": 28, "reach": 3.8, "windup": 1.2, "recovery": 1.5},
	"stalker": {"max_hp": 64, "damage": 23, "reach": 4.1, "windup": 0.85, "recovery": 1.3},
	"hound": {"max_hp": 46, "damage": 14, "reach": 1.3, "windup": 0.6, "recovery": 0.95},
	"skeleton_sword": {"max_hp": 96, "damage": 30, "reach": 1.85, "windup": 0.72, "recovery": 0.8},
	"skeleton_axe": {"max_hp": 84, "damage": 35, "reach": 5.2, "windup": 1.05, "recovery": 1.55},
	"skeleton_pike": {"max_hp": 72, "damage": 26, "reach": 2.06, "windup": 0.9, "recovery": 1.35},
	"gnome": {"max_hp": 40, "damage": 13, "reach": 1.0, "windup": 0.55, "recovery": 0.95},
	"troll": {"max_hp": 135, "damage": 42, "reach": 2.5, "windup": 1.25, "recovery": 1.8},
	"vampire": {"max_hp": 75, "damage": 24, "reach": 4.5, "windup": 1.0, "recovery": 1.55},
	"stag": {"max_hp": 154, "damage": 32, "reach": 4.2, "windup": 1.08, "recovery": 1.64},
	"owl": {"max_hp": 168, "damage": 34, "reach": 4.8, "windup": 1.22, "recovery": 1.53},
	"moth": {"max_hp": 186, "damage": 31, "reach": 4.5, "windup": 1.12, "recovery": 1.64},
	"boss": {"max_hp": 210, "damage": 44, "reach": 2.5, "windup": 1.15, "recovery": 1.55},
}
const SPEED := {
	"warden": 2.6, "archer": 2.0, "lancer": 2.9, "mage": 1.9, "cantor": 1.7, "stalker": 3.3, "hound": 4.4,
	"skeleton_sword": 3.1, "skeleton_axe": 2.4, "skeleton_pike": 2.7,
	"gnome": 4.6, "troll": 1.9, "vampire": 3.5,
	"boss": 2.4, "stag": 3.2, "owl": 2.55, "moth": 2.9,
}
const STOMP := 2.18
const AFTERSHOCK_DELAY := 0.85
const AFTERSHOCK_DAMAGE := 9
const CHANT_REACH := 6.0
const DRAIN := 10
const PARRY_WINDOW := 0.50
const PERFECT_WINDOW := 0.12
const BOWS := ["archer", "skeleton_axe"]
const SPEARS := ["lancer", "skeleton_pike"]
const BLADES := ["skeleton_sword", "gnome"]

signal struck(attacker)
signal ground_breaks(attacker)

var kind: String
var fighter: Fighter
var cantor: Enemy
var pos: Vector2
var stagger := 0.0
var launched_from := Vector2.INF
var waiting := false
var from_corner := false
var stationary := false
var wall_wave := false
var cover := Vector2.INF
var emergence := 0.0
var waypoint := Vector2.INF
var deceived := false
var echo_remaining := 0.0
var echo := Vector2.INF:
	set(value):
		echo = value
		if not echo.is_finite():
			echo_remaining = 0.0
		# Der Umweg um eine Säule gehört immer nur zum aktuellen Ziel.
		waypoint = Vector2.INF
var flank := 0
var circling := false
var leap := 0.0
var rushed := false
var volley := false
var aim: Vector2
var center: Vector2
var resonance := ""
var shock_center: Vector2:
	get: return aim if resonance == "step" else center
var shock_radius: float:
	get: return 1.3 if resonance == "step" else 3.0
var shock_inner: float:
	get: return 0.0 if resonance == "step" else 1.5
var aftershock := 0.0:
	get:
		if resonance.is_empty() or fighter.hp == 0:
			return 0.0
		# Beim Ausholen hängt die Vorschau am Hauptschlag. Eine Unterbrechung
		# löscht sie sofort. Erst der ausgeführte Schlag startet die eigene Frist.
		if fighter.phase == Fighter.Phase.WINDUP:
			return (1.0 - fighter.progress()) * fighter.windup + AFTERSHOCK_DELAY
		return aftershock
var end: Vector2
var radius: float
var inner := 0.0
var line := false
var parry_attempted := false
var _next_line := false
var _charging := false


func _init(type: String, spawn: Vector2, in_horde := false) -> void:
	kind = type
	fighter = Fighter.new(STATS[kind])
	if in_horde:
		# Am Eingang reicht auch gegen Speerwachen ein Treffer der Startklinge.
		fighter.max_hp = 15 if kind == "skeleton_pike" else 12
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
		"mage":
			radius = 1.48
		"stalker":
			radius = 1.65
		"vampire":
			radius = 1.35


func receive_chant(singer: Enemy, room: Room) -> void:
	cantor = singer
	fighter.protection = _in_chant.bind(room)


func _in_chant(room: Room) -> bool:
	return (fighter.hp > 0 and cantor.fighter.hp > 0 and not cantor.fighter.interrupted
		and pos.distance_to(cantor.pos) <= CHANT_REACH and room.clear(cantor.pos, pos)
		and not cantor.sheltered(pos))


static func chant_target(group: Array[Enemy]) -> Enemy:
	# In einer Schachtwelle kann der geschützte Gnom hinter den Klopfern stehen.
	for foe in group:
		if foe.fighter.is_protected():
			return foe
	return null


func can_follow_echo(distance: float) -> bool:
	var melee := kind in BLADES or kind in SPEARS or kind in ["hound", "troll"]
	return (melee and not stationary and not deceived and not waiting and emergence <= 0.0 and leap <= 0.0
		and fighter.hp > 0 and fighter.phase == Fighter.Phase.IDLE and distance > fighter.reach)


func movable() -> bool:
	return not stationary and kind not in ["troll", "boss", "stag", "owl", "moth", "warden"]


func stagger_for(duration: float) -> void:
	if not movable():
		return
	fighter.interrupt()
	stagger = maxf(stagger, duration)
	leap = 0.0
	waypoint = Vector2.INF


func begin_attack(target: Vector2, goal: Vector2, room: Room) -> void:
	if stagger > 0.0 or aftershock > 0.0 or not fighter.begin_attack():
		return
	# Die Warnung bleibt bis zum Treffer fest in der Welt.
	parry_attempted = false
	volley = false
	aim = target
	center = pos
	if kind == "boss":
		# Der zweite Schlag reicht über den Rückzugsort des ersten hinaus.
		line = _next_line
		_next_line = not line
		radius = 0.95 if line else fighter.reach
	elif kind == "stag":
		_charging = false
		line = not fighter.follow_up
		radius = 0.73 if line else STOMP
	elif kind == "owl":
		inner = 2.28 if fighter.follow_up else 0.0
		radius = fighter.reach if fighter.follow_up else 1.52
		center = pos if fighter.follow_up else target
	elif kind == "moth":
		# Die Augenflecken liegen erst quer, dann längs zur Blickachse.
		var axis := pos.direction_to(target) if target != pos else Vector2.RIGHT
		var offset := (axis if fighter.follow_up else axis.orthogonal()) * 1.12
		center = target - offset
		end = target + offset
		radius = 1.48
	if line:
		var length := 4.8 if kind == "boss" else fighter.reach
		if kind in ["skeleton_pike", "skeleton_axe", "stag"]:
			# Die runde Kappe endet genau an der Waffenreichweite.
			length -= radius
		if wall_wave:
			length = room.bounds.size.length()
		end = _line_end(room, length)
	elif kind == "stalker":
		center = target.move_toward(goal, 3.25)
		aim = center
	elif kind in ["mage", "vampire"]:
		center = target


func threatens(point: Vector2, room: Room) -> bool:
	return fighter.phase == Fighter.Phase.WINDUP and contains(point) and room.clear(pos, point) and not sheltered(point)


func sheltered(point: Vector2) -> bool:
	if not cover.is_finite() or pos == point:
		return false
	var nearest := Geometry2D.get_closest_point_to_segment(cover, pos, point)
	return nearest.distance_to(cover) < 0.95


func parryable() -> bool:
	return kind in BLADES or kind in SPEARS or kind in BOWS


func parry_open(window := PARRY_WINDOW) -> bool:
	var remaining := (1.0 - fighter.progress()) * fighter.windup
	return remaining <= window or is_equal_approx(remaining, window)


func advance_attack(delta: float, hero: Fighter, point: Vector2, room: Room, guarded := false) -> bool:
	var hits := threatens(point, room)
	var winding_up := fighter.phase == Fighter.Phase.WINDUP
	var pending := aftershock
	var before := hero.hp
	fighter.advance_attack(delta, hero, hits and not guarded)
	if winding_up and fighter.phase != Fighter.Phase.WINDUP:
		if kind == "stag":
			_charging = line
			fighter.reach = STOMP if line else STATS.stag.reach
		struck.emit(self)
	if kind == "vampire" and hero.hp < before:
		fighter.hp = mini(fighter.max_hp, fighter.hp + mini(DRAIN, before - hero.hp))
	var parried := guarded and hits and fighter.phase != Fighter.Phase.WINDUP
	if pending > 0.0 and not parried and fighter.phase != Fighter.Phase.WINDUP:
		aftershock = maxf(0.0, pending - delta)
		if is_zero_approx(aftershock):
			aftershock = 0.0
			var distance := point.distance_to(shock_center)
			if (distance >= shock_inner or is_equal_approx(distance, shock_inner)) and (
					distance <= shock_radius or is_equal_approx(distance, shock_radius)) and room.clear(shock_center, point):
				hero.take_damage(AFTERSHOCK_DAMAGE)
			ground_breaks.emit(self)
	return parried


func _line_end(room: Room, length: float) -> Vector2:
	var direction := pos.direction_to(aim) if aim != pos else Vector2.RIGHT
	var tip := pos + direction * length
	if cover.is_finite():
		var distance := (cover - pos).dot(direction)
		if distance > 0.0 and absf(direction.cross(cover - pos)) <= 0.95:
			length = minf(length, maxf(0.01, distance - radius))
			tip = pos + direction * length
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


func recovery_step(target: Vector2, delta: float) -> Vector2:
	# Nach dem Geweihstoß trägt der Schwung den Hirsch bis kurz vor sein
	# ursprüngliches Ziel. Ein unterbrochener Stoß löst keinen Satz aus.
	if _charging:
		var progress := fighter.progress() + delta / fighter.recovery
		var distance := maxf(center.distance_to(aim) - 0.95, 0.0)
		return center.move_toward(aim, distance * smoothstep(0.0, 0.21, progress))
	# Zuerst bleibt Zeit zum Kontern. Nur im letzten Teil der Erholung
	# verlagert die Wache ihren Stand, mit weichem Antritt und Abbremsen.
	var t := fighter.progress()
	var weight := smoothstep(0.54, 0.96, t + delta / fighter.recovery) - smoothstep(0.54, 0.96, t)
	if weight <= 0.0:
		return pos
	var offset := pos - target
	var distance := offset.length()
	if kind == "moth":
		# Nach einem kurzen Gegenangriffsfenster schwenkt der Falter
		# seitlich um die Figur. Die Wegsuche prüft jeden Teilschritt.
		return target + offset.rotated(weight * (0.86 if fighter.follow_up else -0.86))
	if kind in BLADES and distance <= fighter.reach + 0.5:
		var angle := 0.78 if kind == "gnome" else 0.54
		return target + offset.rotated(weight * (-angle if fighter.follow_up else angle))
	if kind in BOWS or kind in SPEARS:
		var preferred := 3.2 if kind in BOWS else fighter.reach * 0.9
		var stride := 1.1 if kind in BOWS else 0.65
		return pos + offset.normalized() * clampf(preferred - distance, 0.0, stride * weight)
	return pos


func contains(point: Vector2) -> bool:
	if line:
		var nearest := Geometry2D.get_closest_point_to_segment(point, center, end)
		# Bei maximaler Reichweite können Rundungsfehler an der Kappe
		# den fest anvisierten Punkt um wenige Mikrometer verfehlen.
		var gap := nearest.distance_to(point)
		return gap <= radius or is_equal_approx(gap, radius)
	if kind == "moth" and end.distance_to(point) <= radius:
		return true
	var distance := center.distance_to(point)
	return distance >= inner and distance <= radius
