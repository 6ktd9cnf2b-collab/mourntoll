extends RefCounted

const Room = preload("res://game/room.gd")
const Hall = preload("res://game/hall.gd")
const Expedition = preload("res://game/expedition.gd")
const Mill = preload("res://game/mill.gd")
const TombStory = preload("res://game/tomb_story.gd")
const VERSION := 7
const EXPEDITION_VERSION := 3
const MAX_SEED := 999999999
const ATTEMPTS := 16
const START := Vector2(-3.7, 2.4)
const CACHE_LOOT := Vector2(-1, 1)
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]
enum { ENTRY, HUB, EXIT, CACHE, CHAMBER }
const SIZES := [Vector2(32, 28), Vector2(28, 24), Vector2(36, 28), Vector2(24, 20), Vector2(36, 32)]

var seed_value: int
var version: int
var expedition: String
var mill: Mill
var story: TombStory
var _depth: int
var cells: Array[Vector2i]
var variants: Array[int]
var fallback := false
var _rooms: Dictionary[int, Room] = {}


func _init(value: int, depth := 0, generator := VERSION, region := "") -> void:
	expedition = region
	seed_value = value
	version = generator if region.is_empty() else EXPEDITION_VERSION
	_depth = depth
	if region == Mill.ID:
		mill = Mill.new(value)
		version = Mill.GENERATOR
		cells = Mill.CELLS.duplicate()
		return
	if version >= 6 and depth == 0 and expedition.is_empty():
		story = TombStory.new(value)
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	# Jede Zelle fasst genau einen Raum. Die drei Nachbarn der Wegscheide
	# müssen verschieden sein. Der nächste Abstieg dreht den ersten Gang.
	var forward: Vector2i = DIRECTIONS[value % DIRECTIONS.size()]
	if not expedition.is_empty():
		# Im Bruch knickt der Hauptweg ab. Im Frostchor liegen Eingang und
		# Ausgang auf einer Achse. Die Richtung der Abzweigung wechselt.
		var turn := Vector2i(forward.y, -forward.x) * (1 if rng.randi() % 2 else -1)
		var exit := forward if expedition == Expedition.FROST else turn
		var shrine := forward if expedition == Expedition.FEN else turn
		if expedition == Expedition.GROVE:
			# Die beiden Äste des Waldpfads liegen einander gegenüber.
			shrine = -turn
		cells = [Vector2i.ZERO, forward, forward + exit, forward + shrine]
		variants = [ENTRY, HUB, EXIT, CACHE]
		return
	for i in ATTEMPTS:
		var last: Vector2i = DIRECTIONS[rng.randi_range(0, 3)]
		var side: Vector2i = DIRECTIONS[rng.randi_range(0, 3)]
		if last == -forward or side == -forward or last == side:
			continue
		cells = [Vector2i.ZERO, forward, forward + last, forward + side]
		var first := rng.randi_range(0, 2)
		variants = [0, first + 1, (first + 1) % 3 + 1, (first + 2) % 3 + 1]
		return
	fallback = true
	push_warning("Kein gültiger Raumplan für Seed %d. Nutze Ersatzplan." % value)
	cells = [Vector2i.ZERO, forward, forward * 2, forward + Vector2i(-forward.y, forward.x)]
	variants = [0, 1, 2, 3]


static func parse_seed(text: String) -> int:
	if text.is_empty() or text.length() > 9:
		return -1
	for digit in text:
		if digit < "0" or digit > "9":
			return -1
	return text.to_int()


func doors(index: int) -> Array[Vector2i]:
	if index == CHAMBER:
		return [Vector2i.DOWN]
	var result: Array[Vector2i] = []
	for cell in cells:
		var step := cell - cells[index]
		if step.length_squared() == 1:
			result.append(step)
	return result


func room(index: int) -> Room:
	if _rooms.has(index):
		return _rooms[index]
	if mill:
		match index:
			ENTRY: _rooms[index] = mill.entrance(doors(index), stairs(index))
			HUB: _rooms[index] = mill.weir(doors(index))
			EXIT:
				_rooms[index] = mill.machine(doors(index))
				fallback = mill.fallback
			CACHE: _rooms[index] = mill.bridge(doors(index))
		return _rooms[index]
	var chamber := index == CHAMBER
	var layout := 1 if chamber else variants[index]
	# Generator 1 verwendete auf allen Ebenen die Grundrisse der Vorkrypta.
	var depth := 0 if version == 1 or chamber else _depth
	var hall: Hall
	if not expedition.is_empty():
		var mirror := index in [HUB, CACHE] and seed_value % 2 == 1
		hall = Hall.new(Expedition.SIZES[expedition][index], stairs(index), layout, false,
			0, expedition, mirror)
	elif version >= 3:
		# Keine weiteren Zufallswürfe für die Raumfolge oder Beute verbrauchen.
		var offset := (seed_value + index) % 3 - 1 if version >= 4 and not chamber else 0
		var size: Vector2 = Vector2(40, 32) if index == HUB and version < 5 else SIZES[index]
		hall = Hall.new(size, stairs(index), layout, chamber, offset)
		if index == CACHE and story:
			hall.fittings = story.blocks()
	_rooms[index] = Room.new(layout, doors(index), depth, hall)
	return _rooms[index]


func set_bank(side: String) -> bool:
	if not mill or mill.bank or side not in Mill.BANKS:
		return false
	mill.bank = side
	_rooms.erase(EXIT)
	return true


func guarded(index: int) -> bool:
	if mill:
		return index == EXIT
	return index in [ENTRY, EXIT, CHAMBER] or (index == CACHE and not expedition.is_empty())


func enemy(index: int) -> Vector2:
	if mill:
		return mill.enemy()
	if index in [ENTRY, CHAMBER]:
		return Vector2(1.25, -3.4)
	if not expedition.is_empty():
		return Vector2(cells[HUB] - cells[index]) * 2.45
	if version >= 3:
		# Vom Eingang der Ausgangshalle aus bleiben die Wachen in Sichtweite.
		return Vector2(cells[HUB] - cells[EXIT]) * Vector2(6.5, 5.9)
	return Vector2(cells[EXIT] - cells[HUB]) * 2.85


func stairs(index: int) -> Vector2:
	if mill and index != ENTRY:
		return Vector2.INF
	if version >= 3:
		match index:
			ENTRY: return Vector2(-8, 5.5)
			EXIT: return Vector2(8, -8.5)
			CHAMBER: return Vector2(-11, 10)
		return Vector2.INF
	match index:
		ENTRY, CHAMBER:
			return Vector2(-5.8, 3.8)
		EXIT:
			return Vector2(4.8, -3.8)
	return Vector2.INF
