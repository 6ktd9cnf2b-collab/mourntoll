extends RefCounted

const Room = preload("res://game/room.gd")
const VERSION := 2
const MAX_SEED := 999999999
const ATTEMPTS := 16
const START := Vector2(-3.7, 2.4)
const CACHE_LOOT := Vector2(-1, 1)
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]
enum { ENTRY, HUB, EXIT, CACHE, CHAMBER }

var seed_value: int
var version: int
var _depth: int
var cells: Array[Vector2i]
var variants: Array[int]
var fallback := false


func _init(value: int, depth := 0, generator := VERSION) -> void:
	seed_value = value
	version = generator
	_depth = depth
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	# Jede Zelle fasst genau einen Raum. Die drei Nachbarn der Wegscheide
	# müssen verschieden sein. Der nächste Abstieg dreht den ersten Gang.
	var forward: Vector2i = DIRECTIONS[value % DIRECTIONS.size()]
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
	var result: Array[Vector2i] = []
	for cell in cells:
		var step := cell - cells[index]
		if step.length_squared() == 1:
			result.append(step)
	return result


func room(index: int) -> Room:
	if index == CHAMBER:
		return Room.new(1, [Vector2i.DOWN])
	# Generator 1 verwendete auf allen Ebenen die Grundrisse der Vorkrypta.
	return Room.new(variants[index], doors(index), 0 if version == 1 else _depth)


func guarded(index: int) -> bool:
	return index in [ENTRY, EXIT, CHAMBER]


func enemy(index: int) -> Vector2:
	if index in [ENTRY, CHAMBER]:
		return Vector2(1.25, -3.4)
	return Vector2(cells[EXIT] - cells[HUB]) * 2.85


func stairs(index: int) -> Vector2:
	match index:
		ENTRY, CHAMBER:
			return Vector2(-5.8, 3.8)
		EXIT:
			return Vector2(4.8, -3.8)
	return Vector2.INF
