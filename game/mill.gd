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
var expanded: bool
var _seed: int


func _init(value: int, large := true) -> void:
	_seed = value
	expanded = large


func enemy() -> Vector2:
	return Vector2(-5.4, 1.5) if bank == WEST else Vector2(6.7, 0.4)


func entrance(doors: Array[Vector2i], stairs: Vector2) -> Room:
	var size := Vector2(40, 36) if expanded else Vector2(24, 20)
	var hall := Hall.new(size, stairs, 0, false, 0, ID)
	if expanded:
		hall.gaps = [Rect2(-3, -13, 6, 9), Rect2(6, 5, 14, 13), Rect2(7, -18, 13, 13)]
		for p in [Vector2(-13, -9), Vector2(-14, 9), Vector2(11, -3), Vector2(11, 3)]:
			hall._pier(p)
	else:
		hall.gaps = [Rect2(-2, -7, 4, 5), Rect2(4, 3, 8, 7), Rect2(5, -10, 7, 7)]
	return Room.new(0, doors, 0, hall)


func weir(doors: Array[Vector2i]) -> Room:
	var size := Vector2(36, 27) if expanded else Vector2(18, 18)
	var hall := Hall.new(size, Vector2.INF, 1, false, 0, ID)
	if expanded:
		hall.gaps = [Rect2(-18, -13.5, 12, 9.5), Rect2(6, -13.5, 12, 9.5), Rect2(-18, 7, 36, 6.5)]
	else:
		hall.gaps = [Rect2(-9, -9, 6, 6), Rect2(3, -9, 6, 6), Rect2(-9, 4, 18, 5)]
	hall.belfry = Rect2(-2.1, -1.55, 4.2, 3.1)
	return Room.new(1, doors, 0, hall)


func bridge(doors: Array[Vector2i]) -> Room:
	var size := Vector2(36, 24) if expanded else Vector2(18, 16)
	var hall := Hall.new(size, Vector2.INF, 3, false, 0, ID)
	var half := size * 0.5
	var edge := 3.0 if expanded else 2.0
	hall.gaps = [Rect2(-half, Vector2(size.x, half.y - edge)),
		Rect2(-half.x, -edge, half.x - edge, half.y + edge),
		Rect2(Vector2.ONE * edge, half - Vector2.ONE * edge)]
	return Room.new(3, doors, 0, hall)


func machine(doors: Array[Vector2i]) -> Room:
	var size := Vector2(44, 36) if expanded else BASIN
	var hall := Hall.new(size, Vector2.INF, 2, false, 0, ID)
	# Die westliche Galerie ist nur von der Radseite erreichbar. Ihr Südende bleibt geflutet.
	var half := size * 0.5
	var jetty := 13.0 if expanded else 10.0
	hall.gaps = [Rect2(-half.x, 2, half.x - 7, half.y - 2),
		Rect2(-jetty, -6, jetty - 7, 8), Rect2(-3, -6, 6, 12)]
	if bank != WEST:
		hall.gaps.append(Rect2(-7, -6, 4, 12))
	if bank != EAST:
		hall.gaps.append(Rect2(3, -6, half.x - 3, 12))
	hall.belfry = Rect2(-2.2, -10.7, 4.4, 2.5)
	var shift := (_seed % 3 - 1) * 0.45
	if expanded:
		for p in [Vector2(-13, -12), Vector2(13, -12), Vector2(13, 12), Vector2(-4, 12)]:
			hall._pier(p)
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
