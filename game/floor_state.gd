extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
const Loot = preload("res://game/loot.gd")

var plan: Dungeon
var visited: Array[int] = []
var items: Array[Dictionary] = []


func _init(seed_value: int, depth: int, generator := Dungeon.VERSION) -> void:
	# Die erste Karte und ihre Würfe bleiben auch für Spielstände vor Version 3 gleich.
	plan = Dungeon.new((seed_value + 104729 * depth) % (Dungeon.MAX_SEED + 1), depth, generator)
	for i in Dungeon.CHAMBER + 1:
		items.append({})
	var armor := Loot.roll(loot_seed(Dungeon.CACHE), Loot.ARMOR)
	items[Dungeon.CACHE][armor] = Dungeon.CACHE_LOOT


func loot_seed(index: int) -> int:
	# Feste Teilfolgen pro Raum, unabhängig von der Besuchsreihenfolge.
	return plan.seed_value * 31 + index + 101
