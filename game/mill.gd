extends RefCounted

const Hall = preload("res://game/hall.gd")
const Room = preload("res://game/room.gd")
const ID := "mill"
const GENERATOR := 4
const WEST := "west"
const EAST := "east"
const BANKS := [WEST, EAST]
const WEIR := Vector2(0, 2.4)
const WHEEL := Vector2(0, -7.25)
const REWARD := Vector2(2, -7.5)
const BASIN := Vector2(24, 22)
const CELLS: Array[Vector2i] = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i(1, -1), Vector2i.UP]

var bank := ""
var released := false
var fallback := false
var _seed: int


func _init(value: int) -> void:
	_seed = value


func enemy() -> Vector2:
	return Vector2(-5.4, 1.5) if bank == WEST else Vector2(6.7, 0.4)


func entrance(doors: Array[Vector2i], stairs: Vector2) -> Room:
	var hall := Hall.new(Vector2(24, 20), stairs, 0, false, 0, ID)
	hall.gaps = [Rect2(-2, -7, 4, 5), Rect2(4, 3, 8, 7), Rect2(5, -10, 7, 7)]
	return Room.new(0, doors, 0, hall)


func weir(doors: Array[Vector2i]) -> Room:
	var hall := Hall.new(Vector2(18, 18), Vector2.INF, 1, false, 0, ID)
	hall.gaps = [Rect2(-9, -9, 6, 6), Rect2(3, -9, 6, 6), Rect2(-9, 4, 18, 5)]
	hall.belfry = Rect2(-2.1, -1.55, 4.2, 3.1)
	return Room.new(1, doors, 0, hall)


func bridge(doors: Array[Vector2i]) -> Room:
	var hall := Hall.new(Vector2(18, 16), Vector2.INF, 3, false, 0, ID)
	hall.gaps = [Rect2(-9, -8, 18, 6), Rect2(-9, -2, 7, 10), Rect2(2, 2, 7, 6)]
	return Room.new(3, doors, 0, hall)


func machine(doors: Array[Vector2i]) -> Room:
	var hall := Hall.new(BASIN, Vector2.INF, 2, false, 0, ID)
	# Die westliche Galerie ist nur von der Radseite erreichbar. Ihr Südende bleibt geflutet.
	hall.gaps = [Rect2(-12, 2, 5, 9), Rect2(-10, -6, 3, 8), Rect2(-3, -6, 6, 12)]
	if bank != WEST:
		hall.gaps.append(Rect2(-7, -6, 4, 12))
	if bank != EAST:
		hall.gaps.append(Rect2(3, -6, 9, 12))
	hall.belfry = Rect2(-2.2, -10.7, 4.4, 2.5)
	var shift := (_seed % 3 - 1) * 0.45
	if bank == WEST:
		for p in [Vector2(-4, 4 + shift), Vector2(-6, -1 + shift), Vector2(-4, -4)]:
			hall._pier(p)
	elif bank == EAST:
		for p in [Vector2(4.5, 3.2 + shift), Vector2(8.7, 4.4), Vector2(8.7, -2.7 + shift), Vector2(4.6, -4)]:
			hall._pier(p)
	return _validate(Room.new(2, doors, 0, hall))


func _validate(room: Room) -> Room:
	if not bank:
		return room
	var start := room.arrival(Vector2i.DOWN)
	var end := room.door_point(Vector2i.LEFT)
	if not (room.path(start, enemy()).is_empty() or room.path(enemy(), WHEEL).is_empty()
			or room.path(WHEEL, REWARD).is_empty() or room.path(REWARD, end).is_empty()):
		return room
	# Nur die variable Deckung entfernen. Die Wahl am Wehr und die Beute bleiben erhalten.
	fallback = true
	room.hall.piers.clear()
	return Room.new(room.variant, room.doors, 0, room.hall)
