extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
enum { BOW, GALLERY, LOOP }

var cells: Dictionary[int, Vector2i] = {}
var links: Dictionary[int, Array] = {}
var revealed := false
var fallback := false


func _init(base: Array[Vector2i], value: int, attempts: int) -> void:
	# Die alte Hauptachse samt Richtung des bewachten Tors bleibt erhalten.
	var axis := base[Dungeon.EXIT] - base[Dungeon.HUB]
	var side := Vector2i(axis.y, -axis.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = value * 73 + 19
	for attempt in attempts:
		var turn := side if rng.randi() % 2 else -side
		if _build(base, axis, turn, value % 3):
			return
	fallback = true
	if base[Dungeon.HUB] + side == base[Dungeon.ENTRY]:
		side = -side
	_build(base, axis, side, BOW)


func _build(base: Array[Vector2i], axis: Vector2i, side: Vector2i, layout: int) -> bool:
	var hub := base[Dungeon.HUB]
	var cache := hub + side
	if cache == base[Dungeon.ENTRY]:
		return false
	cells[Dungeon.ENTRY] = base[Dungeon.ENTRY]
	cells[Dungeon.HUB] = hub
	cells[Dungeon.EXIT] = hub + axis
	cells[Dungeon.CACHE] = cache
	cells[Dungeon.ARCH] = cache + axis
	cells[Dungeon.SECRET] = cache - axis
	_join(Dungeon.ENTRY, Dungeon.HUB)
	_join(Dungeon.HUB, Dungeon.EXIT)
	_join(Dungeon.HUB, Dungeon.CACHE)
	_join(Dungeon.ARCH, Dungeon.EXIT)
	_join(Dungeon.CACHE, Dungeon.SECRET)
	# Benachbarte Zellen können durch eine geschlossene Wand getrennt sein.
	if layout != GALLERY:
		_join(Dungeon.CACHE, Dungeon.ARCH)
	if layout != BOW:
		cells[Dungeon.GALLERY] = cache + side
		cells[Dungeon.BEND] = cache + side + axis
		_join(Dungeon.CACHE, Dungeon.GALLERY)
		_join(Dungeon.GALLERY, Dungeon.BEND)
		_join(Dungeon.BEND, Dungeon.ARCH)
	return true


func _join(a: int, b: int) -> void:
	links.get_or_add(a, []).append(b)
	links.get_or_add(b, []).append(a)


func neighbors(index: int) -> Array[int]:
	var result: Array[int] = []
	for neighbor: int in links[index]:
		if revealed or Dungeon.SECRET not in [index, neighbor]:
			result.append(neighbor)
	return result


func forward(index: int) -> int:
	match index:
		Dungeon.CACHE: return Dungeon.ARCH if Dungeon.ARCH in links[index] else Dungeon.GALLERY
		Dungeon.GALLERY: return Dungeon.BEND
		Dungeon.BEND: return Dungeon.ARCH
		Dungeon.SECRET: return Dungeon.CACHE
	return Dungeon.EXIT


func valid_visits(visited: Array[int]) -> bool:
	var seen: Array[int] = []
	for index in visited:
		if index == Dungeon.CHAMBER:
			if Dungeon.EXIT not in seen:
				return false
		elif index not in links or (index != Dungeon.ENTRY and not links[index].any(func(i): return i in seen)):
			return false
		seen.append(index)
	return true
