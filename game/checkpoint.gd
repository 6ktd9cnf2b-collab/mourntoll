extends RefCounted

const Dungeon = preload("res://game/dungeon.gd")
const Inventory = preload("res://game/inventory.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Skills = preload("res://game/skills.gd")
const VERSION := 2
const ROOMS := ["entry", "junction", "shaft", "tomb"]


static func encode(trip: Journey) -> Dictionary:
	var bag := trip.inventory
	var items := []
	for slot in bag.equipped:
		items.append(_item(bag.equipped[slot], slot))
	for item in bag.bag:
		items.append(_item(item, "bag", Vector2(bag.bag[item])))
	var result := {
		"version": VERSION, "hero": "pilgrim", "quest": "find_bell",
		"returned": trip.returned, "spoke": trip.spoke, "seed": trip.seed_value,
		"xp": trip.skills.xp, "active": trip.skills.active, "gold": bag.gold,
		"items": items, "level": null,
	}
	var run := trip.run
	if run:
		var visited := []
		for index in run.visited:
			visited.append(ROOMS[index])
		var floor_items := []
		for index in ROOMS.size():
			var floor := run.room_items(index)
			for item in floor:
				floor_items.append(_item(item, ROOMS[index], floor[item]))
		result.level = {
			"generator": Dungeon.VERSION, "room": ROOMS[run.current], "visited": visited,
			"guarded": run.guarded(), "hp": run.game.hero.hp, "ground": floor_items,
		}
	return result


static func _item(item: Loot, place: String, point := Vector2.ZERO) -> Dictionary:
	return {"id": item.id, "affix": item.affix, "bonus": item.bonus,
		"place": place, "x": point.x, "y": point.y}


static func decode(source: Variant) -> Journey:
	if not source is Dictionary or not _int_in(source.get("version"), 1, VERSION):
		return null
	var data: Dictionary = source.duplicate()
	if data.version == 1:
		data.active = "smash"
		data.spoke = false
	if not data.get("hero") is String or not data.get("quest") is String:
		return null
	if data.hero != "pilgrim" or data.quest != "find_bell" or not data.has("level"):
		return null
	if not data.get("returned") is bool or not data.get("spoke") is bool:
		return null
	if not _int_in(data.get("seed"), 0, Dungeon.MAX_SEED) or not _int_in(data.get("gold"), 0, Inventory.MAX_GOLD):
		return null
	if not _int_in(data.get("xp"), 0, Skills.MAX_XP) or not data.get("active") is String:
		return null
	if not Skills.valid_selection(int(data.xp), data.active):
		return null
	var trip := Journey.new(int(data.seed))
	trip.returned = data.returned
	trip.spoke = data.spoke
	trip.inventory.gold = int(data.gold)
	trip.skills.xp = int(data.xp)
	trip.skills.active = data.active
	if not _unpack(trip.inventory, data.get("items")):
		return null
	if data.level != null and not _restore_level(trip, data.level):
		return null
	return trip


static func _unpack(pack: Inventory, items: Variant) -> bool:
	if not items is Array or items.size() > Inventory.GRID.x * Inventory.GRID.y + 2:
		return false
	for row in items:
		var item := _read_item(row)
		if not item:
			return false
		if row.place == "bag":
			if not _int_in(row.x, 0, Inventory.GRID.x - 1) or not _int_in(row.y, 0, Inventory.GRID.y - 1):
				return false
			# Dieselben Platzregeln wie bei der Aufnahme und im Rucksack anwenden.
			if not pack.pickup(item) or not pack.move_item(item, Vector2i(int(row.x), int(row.y))):
				return false
		elif row.place in [Loot.WEAPON, Loot.ARMOR] and item.slot == row.place:
			if pack.equipped.has(item.slot):
				return false
			pack.equipped[item.slot] = item
		else:
			return false
	return true


static func _read_item(row: Variant) -> Loot:
	if not row is Dictionary or not row.get("place") is String:
		return null
	if not row.get("id") is String or not row.get("affix") is String or not _int_in(row.get("bonus"), 0, 100):
		return null
	if not _number(row.get("x")) or not _number(row.get("y")):
		return null
	return Loot.make(row.id, row.affix, int(row.bonus))


static func _restore_level(trip: Journey, level: Variant) -> bool:
	if not level is Dictionary or not _int_in(level.get("generator"), Dungeon.VERSION, Dungeon.VERSION):
		return false
	if not level.get("room") is String or not level.get("guarded") is bool:
		return false
	if not _int_in(level.get("hp"), 1, trip.inventory.max_hp()):
		return false
	if not level.get("visited") is Array or level.visited.size() > ROOMS.size():
		return false
	var known: Array[int] = []
	for room in level.visited:
		if not room is String or not room in ROOMS or ROOMS.find(room) in known:
			return false
		known.append(ROOMS.find(room))
	var index := ROOMS.find(level.room)
	if index not in known or Dungeon.ENTRY not in known or (known.size() > 1 and Dungeon.HUB not in known):
		return false
	if not level.get("ground") is Array or level.ground.size() > 32:
		return false
	trip.depart()
	var run := trip.run
	if level.guarded and (not run.plan.guarded(index) or (index == Dungeon.ENTRY and known.size() != 1)):
		return false
	for i in ROOMS.size():
		run.room_items(i).clear()
	for row in level.ground:
		var item := _read_item(row)
		if not item or not row.place in ROOMS:
			return false
		var point := Vector2(row.x, row.y)
		var room_index := ROOMS.find(row.place)
		if not point.is_finite() or not run.plan.room(room_index).walkable(point):
			return false
		run.room_items(room_index)[item] = point
	run.restore(index, known, level.guarded, int(level.hp))
	return true


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)


static func _int_in(value: Variant, low: int, high: int) -> bool:
	return _number(value) and value >= low and value <= high and int(value) == value
