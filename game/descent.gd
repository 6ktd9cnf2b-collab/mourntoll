extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Inventory = preload("res://game/inventory.gd")
const Loot = preload("res://game/loot.gd")
const Room = preload("res://game/room.gd")
const HOME := 4
const NONE := -1

signal entered
signal ground_changed
signal picked_up(item: Loot)
signal bag_full
signal ended

var plan: Dungeon
var game: Encounter
var inventory: Inventory
var current := Dungeon.ENTRY
var returned := false
var visited: Array[int] = []
var _initial: Inventory
var _items: Array[Dictionary] = []
var _destination := NONE
var _target: Loot


func _init(value: int, carried := Inventory.new()) -> void:
	plan = Dungeon.new(value)
	_initial = carried.copy()
	inventory = carried.copy()
	for i in plan.cells.size():
		_items.append({})
	var armor := Loot.roll(_loot_seed(Dungeon.CACHE), Loot.ARMOR)
	_items[Dungeon.CACHE][armor] = Dungeon.CACHE_LOOT
	_enter(Dungeon.ENTRY, Dungeon.START, Fighter.new(Fighter.HERO))


func _enter(index: int, spawn: Vector2, hero: Fighter) -> void:
	current = index
	game = Encounter.new(plan.room(index), hero)
	game.hero_pos = spawn
	apply_gear()
	if index not in visited and plan.guarded(index):
		game.warden_pos = plan.enemy(index)
		# Vor jedem neuen Kampf einmal erholen, auch mit frisch angelegter Rüstung.
		hero.hp = hero.max_hp
	else:
		game.warden.hp = 0
	if index not in visited:
		visited.append(index)
	entered.emit()


func retry() -> Descent:
	return Descent.new(plan.seed_value, _initial)


func next_descent() -> Descent:
	return Descent.new((plan.seed_value + 1) % (Dungeon.MAX_SEED + 1), inventory)


func finished() -> bool:
	return returned or game.hero.hp == 0


func guarded() -> bool:
	return game.warden.hp > 0


func ground() -> Dictionary:
	return _items[current]


func apply_gear() -> void:
	inventory.apply_to(game.hero)


func _loot_seed(index: int) -> int:
	# Feste Teilfolgen pro Raum, unabhängig von Raumplan und Besuchsreihenfolge.
	return plan.seed_value * 31 + index + 101


func forward() -> int:
	match current:
		Dungeon.HUB:
			return Dungeon.EXIT
		Dungeon.EXIT:
			return HOME
		_:
			return Dungeon.HUB


func connections() -> Array[int]:
	var neighbors: Array[int] = []
	for direction in game.room.doors:
		neighbors.append(plan.cells.find(plan.cells[current] + direction))
	if current == Dungeon.EXIT:
		neighbors.append(HOME)
	return neighbors


func threshold(index: int) -> Vector2:
	if index == HOME:
		return plan.stairs(current)
	return Room.door_point(plan.cells[index] - plan.cells[current])


func move_to(goal: Vector2) -> bool:
	if finished() or not game.move_to(goal):
		return false
	_destination = NONE
	_target = null
	return true


func attack() -> void:
	if guarded() and not finished():
		_destination = NONE
		_target = null
		game.attack()


func travel(index: int) -> bool:
	if guarded() or index not in connections() or not move_to(threshold(index)):
		return false
	_destination = index
	return true


func collect(item: Loot) -> void:
	if ground().has(item) and move_to(ground()[item]):
		_target = item


func drop(item: Loot) -> void:
	# Das Inventar übergibt den bereits entnommenen Gegenstand.
	var point := game.hero_pos
	for i in ground().size() + 1:
		if point not in ground().values():
			break
		var candidate := game.hero_pos + Vector2.RIGHT.rotated(i * 2.4) * (1.2 + i * 0.1)
		if game.room.walkable(candidate) and game.room.clear(game.hero_pos, candidate):
			point = candidate
	ground()[item] = point
	ground_changed.emit()


func advance(delta: float) -> void:
	if finished():
		return
	var fighting := guarded()
	game.advance(delta)
	if game.hero.hp == 0:
		ended.emit()
	elif fighting and not guarded():
		var guarantee := Loot.WEAPON if current == Dungeon.ENTRY else ""
		var item := Loot.roll(_loot_seed(current), guarantee)
		if item != null:
			ground()[item] = game.warden_pos
			ground_changed.emit()
	elif game.route.is_empty():
		_arrive()


func _arrive() -> void:
	if _target != null:
		var item := _target
		_target = null
		if inventory.pickup(item):
			ground().erase(item)
			ground_changed.emit()
			picked_up.emit(item)
		else:
			bag_full.emit()
	elif _destination == HOME:
		returned = true
		ended.emit()
	elif _destination != NONE:
		var index := _destination
		_destination = NONE
		var direction := plan.cells[current] - plan.cells[index]
		_enter(index, Room.arrival(direction), game.hero)
