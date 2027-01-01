extends RefCounted

const ShaftBook = preload("res://game/shaft_book.gd")
const ContainerLoot = preload("res://game/container_loot.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Loot = preload("res://game/loot.gd")
const ALL_CORNERS := 0b1111
const MAX_GROUND := 64
const STOCK_POINT := Vector2(4.5, 2)
const SHAFT_STOCK := 4  # Drei Vorräte und höchstens eine Sagenwaffe am Eingang.

var plan: Dungeon
var visited: Array[int] = []
var broken: Dictionary[int, int] = {}
var corners: Dictionary[int, int] = {}
var items: Array[Dictionary] = []
var _depth: int


func _init(seed_value: int, depth: int, generator := Dungeon.VERSION, region := "",
		number := 0, force_fallback := false) -> void:
	_depth = depth
	if number:
		plan = Dungeon.new(seed_value, depth, generator, "", number, force_fallback)
		for index in Dungeon.ShaftPlan.IDS.size():
			items.append({})
		return
	# Die erste Karte und ihre Würfe bleiben auch für Spielstände vor Version 3 gleich.
	plan = Dungeon.new((seed_value + 104729 * depth) % (Dungeon.MAX_SEED + 1), depth, generator, region)
	for i in Dungeon.ROOM_COUNT:
		items.append({})
	if region.is_empty():
		var armor := reward(Dungeon.CACHE)
		items[Dungeon.CACHE][armor] = Dungeon.CACHE_LOOT


func saga() -> String:
	var number := plan.shaft_floor
	if number % 2 == 0:
		return ""
	return Loot.SAGAS[floori(number / 2.0)]


func stock(index: int) -> void:
	# Beim ersten Betreten anlegen. Besucht und leer heißt bereits mitgenommen.
	var supply := _supply(index)
	if supply:
		items[index][Loot.make(supply)] = STOCK_POINT


func _supply(index: int) -> String:
	if index % 4 != 3:
		return ""
	var number := plan.shaft_floor
	var supply: String = ShaftBook.supply(number) if index == ShaftBook.side_room(number) else ""
	if not supply and index != plan.shaft.bypass:
		supply = "tonic" if (index + number) % 3 else "mana"
	return supply


# Noch nicht eingesammelte Vorräte brauchen auch bei voller Ebene ihren
# eigenen Platz. Eine zweite Flasche am selben Ort zählt als abgelegt.
func shaft_drops() -> int:
	var count := 0
	var reserved := saga()
	for index in visited:
		count += items[index].size()
		if index == Dungeon.ENTRY and reserved:
			# Der Fund liegt beim letzten Schlag. Nur ein Exemplar ist reserviert.
			for item: Loot in items[index]:
				if item.id == reserved:
					count -= 1
					break
		var supply := _supply(index)
		if supply:
			for item: Loot in items[index]:
				if item.id == supply and items[index][item] == STOCK_POINT:
					count -= 1
					break
	return count


func container_slots(index: int) -> int:
	if plan.shaft:
		return 0
	if plan.mill or plan.expedition == Dungeon.Expedition.FROST:
		return 0
	if index == Dungeon.CHAMBER and plan.version >= Dungeon.FINAL_ARENA:
		return 0
	return ContainerLoot.SALT_SLOTS if _depth == 1 else ContainerLoot.SLOTS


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
