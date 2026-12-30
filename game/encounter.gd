extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const HERO_SPEED := 5.2
const ALERT_DISTANCE := 5.8
const SPAWN_SPACING := 2.4
const HORDE_SPACING := 1.1
const COUNTER_TIME := 0.65
const DETOURS := [PI / 6, -PI / 6, PI / 3, -PI / 3]

var room: Room
var hero: Fighter
var enemies: Array[Enemy] = []
var target_index := 0
var horde := false
var warden: Fighter:
	get:
		return enemies[target_index].fighter
var warden_pos: Vector2:
	get:
		return enemies[target_index].pos
	set(value):
		enemies[target_index].pos = value
var hero_pos := Vector2(-3.7, 2.4)
var alert := false
var attacking := false
var route := PackedVector2Array()
var _next_attacker := 0


func _init(layout := Room.new(), player := Fighter.new(Fighter.HERO)) -> void:
	room = layout
	hero = player
	_add_enemy("warden", Vector2(1.25, -3.4))


func setup(kinds: Array, spawn: Vector2, formation: Array = []) -> void:
	horde = not formation.is_empty()
	assert(kinds.size() == formation.size() if horde else kinds.size() in [1, 2])
	_next_attacker = 0
	enemies.clear()
	target_index = 0
	attacking = false
	alert = false
	hero.cancel_attack()
	for i in kinds.size():
		_add_enemy(kinds[i], formation[i] if horde else _spawn_position(spawn))


func _add_enemy(kind: String, spawn: Vector2) -> void:
	var enemy := Enemy.new(kind, spawn, horde)
	enemy.fighter.died.connect(_enemy_defeated)
	enemies.append(enemy)


func _spawn_position(spawn: Vector2) -> Vector2:
	# Zuerst quer zur Blickrichtung suchen, damit beide Ziele anklickbar bleiben.
	var side := hero_pos.direction_to(spawn).orthogonal() if spawn != hero_pos else Vector2.RIGHT
	for ring in ceili(room.bounds.size.length() / SPAWN_SPACING):
		for i in (1 if ring == 0 else 12):
			var point := spawn + side.rotated(i * TAU / 12) * (ring * SPAWN_SPACING)
			if hero_pos.distance_to(point) <= ALERT_DISTANCE or not room.walkable(point):
				continue
			if not enemies.is_empty() and enemies[0].pos.distance_to(point) < 2:
				continue
			if not room.path(hero_pos, point).is_empty():
				return point
	push_error("Kein erreichbarer Startpunkt für Gegner gefunden.")
	return spawn


func _enemy_defeated() -> void:
	hero.cancel_attack()
	attacking = false
	alert = false
	var nearest := INF
	for i in enemies.size():
		var distance := enemies[i].pos.distance_squared_to(hero_pos)
		if enemies[i].fighter.hp > 0 and distance < nearest:
			nearest = distance
			target_index = i
			alert = true


func finished() -> bool:
	return hero.hp == 0 or warden.hp == 0


func move_to(goal: Vector2) -> bool:
	if hero.hp == 0:
		return false
	var path := room.path(hero_pos, goal)
	if path.is_empty():
		return false
	hero.cancel_attack()
	attacking = false
	route = path
	return true


func attack(index := -1) -> void:
	if finished():
		return
	if index != -1 and index != target_index:
		if index < 0 or index >= enemies.size() or enemies[index].fighter.hp == 0:
			return
		hero.cancel_attack()
		target_index = index
	route.clear()
	attacking = true


func advance(delta: float) -> void:
	if hero.hp == 0:
		return
	if attacking:
		_approach_target(HERO_SPEED * delta)
	elif not route.is_empty():
		hero_pos = _follow(hero_pos, route, HERO_SPEED * delta)

	if warden.hp == 0:
		hero.advance(delta, warden, INF, false)
		return

	_prepare_enemies(delta)
	hero.advance(delta, warden, hero_pos.distance_to(warden_pos), room.clear(hero_pos, warden_pos))
	for enemy in enemies:
		enemy.advance_attack(delta, hero, hero_pos, room)


func _approach_target(step: float) -> void:
	if hero.phase != Fighter.Phase.IDLE:
		return
	if hero_pos.distance_to(warden_pos) <= hero.reach and room.clear(hero_pos, warden_pos):
		hero.begin_attack()
	else:
		hero_pos = _follow(hero_pos, room.path(hero_pos, warden_pos), step)


func _prepare_enemies(delta: float) -> void:
	# Die Gruppe hört Schritte hinter Säulen, kündigt aber nur einen Angriff zugleich an.
	var can_attack := true
	for enemy in enemies:
		if enemy.fighter.hp > 0 and hero_pos.distance_to(enemy.pos) <= ALERT_DISTANCE:
			alert = true
		if enemy.fighter.phase == Fighter.Phase.WINDUP:
			can_attack = false
		# Zwischen zwei Angriffen der Horde bleibt Zeit für einen Konter.
		if horde and enemy.fighter.phase == Fighter.Phase.RECOVERY:
			if enemy.fighter.progress() * enemy.fighter.recovery < COUNTER_TIME:
				can_attack = false
	if not alert:
		return
	var first := _next_attacker
	for offset in enemies.size():
		var index := (first + offset) % enemies.size()
		var enemy := enemies[index]
		if enemy.fighter.phase == Fighter.Phase.RECOVERY:
			enemy.retreat(hero_pos, room, delta)
		if enemy.fighter.hp == 0 or enemy.fighter.phase != Fighter.Phase.IDLE:
			continue
		if enemy.pos.distance_to(hero_pos) > enemy.fighter.reach or not room.clear(enemy.pos, hero_pos):
			enemy.pos = _pursue(enemy, delta)
		elif can_attack:
			var goal := hero_pos if route.is_empty() else route[0]
			if attacking and hero.phase == Fighter.Phase.IDLE and room.clear(hero_pos, warden_pos):
				goal = warden_pos
			enemy.begin_attack(hero_pos, goal, room)
			can_attack = false
			if horde:
				_next_attacker = (index + 1) % enemies.size()


func _pursue(enemy: Enemy, delta: float) -> Vector2:
	var speed: float = Enemy.SPEED[enemy.kind]
	var point := _follow(enemy.pos, room.path(enemy.pos, hero_pos), speed * delta)
	if not horde or _spaced(enemy, point):
		return point
	# Nur schräg nach vorn ausweichen. Reine Seitenschritte führen im
	# Gedränge zu einem ständigen Richtungswechsel auf der Stelle.
	var step := point - enemy.pos
	for angle in DETOURS:
		var next := enemy.pos + step.rotated(angle)
		if _spaced(enemy, next) and room.walkable(next) and room.clear(enemy.pos, next):
			return next
	return enemy.pos


func _spaced(enemy: Enemy, point: Vector2) -> bool:
	for other in enemies:
		if other == enemy or other.fighter.hp == 0:
			continue
		if point.distance_squared_to(other.pos) < HORDE_SPACING * HORDE_SPACING:
			return false
	return true


func _follow(origin: Vector2, path: PackedVector2Array, remaining: float) -> Vector2:
	while remaining > 0.0 and not path.is_empty():
		var length := origin.distance_to(path[0])
		origin = origin.move_toward(path[0], remaining)
		remaining -= length
		if origin == path[0]:
			path.remove_at(0)
	return origin
