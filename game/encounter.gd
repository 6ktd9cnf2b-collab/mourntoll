extends RefCounted

const Fighter = preload("res://game/fighter.gd")
const Room = preload("res://game/room.gd")
const HERO_SPEED := 5.2
const WARDEN_SPEED := 2.6
const ALERT_DISTANCE := 5.8

var room: Room
var hero: Fighter
var warden := Fighter.new(Fighter.WARDEN)
var hero_pos := Vector2(-3.7, 2.4)
var warden_pos := Vector2(1.25, -3.4)
var alert := false
var attacking := false
var route := PackedVector2Array()


func _init(layout := Room.new(), player := Fighter.new(Fighter.HERO)) -> void:
	room = layout
	hero = player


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


func attack() -> void:
	if not finished():
		route.clear()
		attacking = true


func advance(delta: float) -> void:
	if hero.hp == 0:
		return
	if attacking:
		hero_pos = _engage(hero, hero_pos, warden_pos, HERO_SPEED * delta)
	elif not route.is_empty():
		hero_pos = _follow(hero_pos, route, HERO_SPEED * delta)

	if warden.hp == 0:
		hero.advance(delta, warden, INF, false)
		return

	# Der Hüter hört auch Schritte hinter der Säule.
	if hero_pos.distance_to(warden_pos) <= ALERT_DISTANCE:
		alert = true
	if alert:
		warden_pos = _engage(warden, warden_pos, hero_pos, WARDEN_SPEED * delta)

	var distance := hero_pos.distance_to(warden_pos)
	var clear := room.clear(hero_pos, warden_pos)
	hero.advance(delta, warden, distance, clear)
	warden.advance(delta, hero, distance, clear)
	if warden.hp == 0:
		attacking = false
		alert = false


func _engage(actor: Fighter, origin: Vector2, target: Vector2, step: float) -> Vector2:
	if actor.phase != Fighter.Phase.IDLE:
		return origin
	if origin.distance_to(target) <= actor.reach and room.clear(origin, target):
		actor.begin_attack()
		return origin
	return _follow(origin, room.path(origin, target), step)


func _follow(origin: Vector2, path: PackedVector2Array, remaining: float) -> Vector2:
	while remaining > 0.0 and not path.is_empty():
		var length := origin.distance_to(path[0])
		origin = origin.move_toward(path[0], remaining)
		remaining -= length
		if origin == path[0]:
			path.remove_at(0)
	return origin
