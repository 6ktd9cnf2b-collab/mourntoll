extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
const Loot = preload("res://game/loot.gd")

var plan: Dungeon
var visited: Array[int] = []
var items: Array[Dictionary] = []
var _depth: int


func _init(seed_value: int, depth: int, generator := Dungeon.VERSION, region := "") -> void:
	_depth = depth
	# Die erste Karte und ihre Würfe bleiben auch für Spielstände vor Version 3 gleich.
	plan = Dungeon.new((seed_value + 104729 * depth) % (Dungeon.MAX_SEED + 1), depth, generator, region)
	for i in Dungeon.CHAMBER + 1:
		items.append({})
	if region.is_empty():
		var armor := reward(Dungeon.CACHE)
		items[Dungeon.CACHE][armor] = Dungeon.CACHE_LOOT


func reward(index: int) -> Loot:
	var slot := ""
	match index:
		Dungeon.ENTRY: slot = Loot.WEAPON
		Dungeon.CACHE: slot = Loot.ARMOR
	if plan.version >= 8 and plan.expedition.is_empty():
		return Loot.at_depth(loot_seed(index), _depth, slot)
	return Loot.roll(loot_seed(index), slot)


func loot_seed(index: int) -> int:
	# Feste Teilfolgen pro Raum, unabhängig von der Besuchsreihenfolge.
	var salt := 0
	match plan.expedition:
		Dungeon.Mill.ID: salt = 761
		Dungeon.Expedition.FEN: salt = 193
		Dungeon.Expedition.FROST: salt = 383
		Dungeon.Expedition.GROVE: salt = 587
	return plan.seed_value * 31 + index + 101 + salt
