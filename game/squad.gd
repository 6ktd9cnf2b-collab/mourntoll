extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const ESCORTS := [["hound"], ["lancer"], ["lancer", "archer"]]

var _post: Vector2
var _flank := 0


static func roster(seed_value: int, leader: String) -> Array[String]:
	# Die erste Stelle zur Basis drei bestimmt die Waffe. Mit der nächsten
	# variiert auch bei derselben Waffe die Begleitung, ohne einen Beutewurf.
	var index := posmod(seed_value - floori(seed_value / 3.0), ESCORTS.size())
	var group: Array[String] = [leader]
	group.append_array(ESCORTS[index])
	return group


static func matches(kinds: Array) -> bool:
	return kinds.size() in [2, 3] and kinds[0] in [
		"skeleton_sword", "skeleton_pike", "skeleton_axe"] and kinds.slice(1) in ESCORTS


func _init(post: Vector2) -> void:
	_post = post


func goal(foe: Enemy, group: Array[Enemy], hero: Vector2, room: Room) -> Vector2:
	match foe.kind:
		"hound":
			if group[0].fighter.hp > 0 and foe.pos.distance_to(hero) > 2.0:
				return _side(foe.pos, hero, group[0].pos, room)
		"lancer":
			# Der Spieß bewacht den Zugang. Wird die Wache umgangen, eilt er
			# einem bedrängten Gefährten zu Hilfe. Allein nimmt er die Verfolgung auf.
			var guarding := false
			for ally in group:
				if ally != foe and ally.fighter.hp > 0:
					if hero.distance_to(ally.pos) <= 2.3:
						return hero
					guarding = true
			if guarding and hero.distance_to(_post) > foe.fighter.reach:
				return _post
		"archer":
			if not room.clear(foe.pos, hero):
				return _lane(foe, hero, room)
	return hero


func _side(origin: Vector2, hero: Vector2, leader: Vector2, room: Room) -> Vector2:
	var axis := origin.direction_to(hero).orthogonal()
	if _flank == 0:
		_flank = -1 if axis.dot(leader - hero) > 0 else 1
	for sign_side: int in [_flank, -_flank]:
		var point := hero + axis * (1.85 * sign_side)
		if room.can_step(origin, point) and room.can_step(point, hero):
			_flank = sign_side
			return point
	return hero


func _lane(foe: Enemy, hero: Vector2, room: Room) -> Vector2:
	var axis := foe.pos.direction_to(hero).orthogonal()
	# Kurzer Seitenschritt zur nächsten Schussbahn. Bei breiter Deckung
	# übernimmt die normale Wegsuche den Weg bis zur nächsten Ecke.
	for i in range(1, 7):
		for side: int in [-1, 1]:
			var point := foe.pos + axis * (0.5 * i * side)
			if point.distance_to(hero) <= foe.fighter.reach and room.can_step(foe.pos, point) and room.clear(point, hero):
				return point
	return hero


func support(lead: Enemy, group: Array[Enemy], hero: Vector2, room: Room) -> void:
	if group.size() != 3 or lead == group[0]:
		return
	var other := group[2] if lead == group[1] else group[1]
	var distance := other.pos.distance_to(hero)
	if (other.fighter.hp == 0 or other.fighter.phase != Fighter.Phase.IDLE
			or other.echo.is_finite() or distance < 1.5 or distance > other.fighter.reach):
		return
	# Der zweite Angriff schneidet eine Seite ab. Niemand braucht zwei
	# Paraden am selben Ort. Eine freie Laufbahn muss für beide Schläge reichen.
	var side := other.pos.direction_to(hero).orthogonal()
	if side.dot(lead.pos - other.pos) > 0:
		side = -side
	var aim := hero + side * 1.3
	if not room.clear(other.pos, aim):
		return
	other.begin_attack(aim, aim, room)
	if other.contains(hero) or not escape(hero, lead, other, room).is_finite():
		other.fighter.cancel_attack()


static func escape(hero: Vector2, a: Enemy, b: Enemy, room: Room) -> Vector2:
	# 1,8 m in unter 0,39 s selbst mit der Eisenwacht. Der kürzere
	# der beiden Angriffe holt 0,85 s aus.
	for i in 16:
		var point := hero + Vector2.from_angle(i * TAU / 16) * 1.8
		if room.can_step(hero, point) and not a.contains(point) and not b.contains(point):
			return point
	return Vector2.INF
