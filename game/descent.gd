extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Inventory = preload("res://game/inventory.gd")
const Loot = preload("res://game/loot.gd")
const Room = preload("res://game/room.gd")
const Skills = preload("res://game/skills.gd")
const HOME := 4
const NONE := -1
const DROP_SPACING := 1.125

signal entered
signal ground_changed
signal picked_up(item: Loot)
signal bag_full
signal ended
signal victory(gold: int, xp: int, explanation: String)

var plan: Dungeon
var game: Encounter
var inventory: Inventory
var skills: Skills
var current := Dungeon.ENTRY
var returned := false
var visited: Array[int] = []
var _items: Array[Dictionary] = []
var _destination := NONE
var _target: Loot


func _init(value: int, carried := Inventory.new(), learned := Skills.new()) -> void:
	plan = Dungeon.new(value)
	skills = learned
	inventory = carried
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
		skills.reset()
		# Vor jedem neuen Kampf einmal erholen, auch mit frisch angelegter Rüstung.
		hero.hp = hero.max_hp
	else:
		game.warden.hp = 0
	if index not in visited:
		visited.append(index)
	entered.emit()


func restore(index: int, known: Array[int], guarded_room: bool, hp: int) -> void:
	visited = known.duplicate()
	if guarded_room:
		visited.erase(index)
	var spawn := Dungeon.START
	if index != Dungeon.ENTRY:
		var previous := Dungeon.ENTRY if index == Dungeon.HUB else Dungeon.HUB
		spawn = Room.arrival(plan.cells[previous] - plan.cells[index])
	_enter(index, spawn, Fighter.new(Fighter.HERO))
	game.hero.hp = hp


func room_items(index: int) -> Dictionary:
	return _items[index]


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
	_place(item, game.hero_pos)


func _place(item: Loot, origin: Vector2) -> void:
	ground()[item] = _drop_point(origin)
	ground_changed.emit()


func _drop_point(origin: Vector2) -> Vector2:
	var occupied := ground().values()
	occupied.append(game.hero_pos)
	if _has_space(origin, occupied):
		return origin
	# In Ringen nach außen suchen, auch wenn am Rand mehrere Richtungen ausfallen.
	var alternative := Vector2.INF
	for radius in range(1, ceili(Room.BOUNDS.size.length() / DROP_SPACING)):
		for offset in range(1 - radius, radius + 1):
			for axis: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
				var step := axis * radius + axis.orthogonal() * offset
				var point := origin + step * DROP_SPACING
				if not _has_space(point, occupied):
					continue
				if game.room.path(origin, point).is_empty():
					continue
				if game.room.clear(origin, point):
					return point
				if not alternative.is_finite():
					alternative = point
	# Ist die Sichtfläche voll, darf der Weg auch um eine Ecke führen.
	return alternative if alternative.is_finite() else origin


func _has_space(point: Vector2, occupied: Array) -> bool:
	return game.room.walkable(point) and occupied.all(func(p: Vector2): return p.distance_to(point) >= 1.0)


func advance(delta: float) -> void:
	if finished():
		return
	skills.advance(delta)
	var fighting := guarded()
	game.advance(delta)
	if game.hero.hp == 0:
		ended.emit()
	elif fighting and not guarded():
		_reward()
	elif game.route.is_empty():
		_arrive()


func cast() -> String:
	var failure := skills.use(game)
	if failure.is_empty() and not guarded():
		_reward()
	return failure


func _reward() -> void:
	var guarantee := Loot.WEAPON if current == Dungeon.ENTRY else ""
	var item := Loot.roll(_loot_seed(current), guarantee)
	if item != null:
		_place(item, game.warden_pos)
	var coins := mini(8, Inventory.MAX_GOLD - inventory.gold)
	inventory.gold += coins
	var xp := mini(Skills.XP_STEP, Skills.MAX_XP - skills.xp)
	var explanation := skills.gain(xp)
	victory.emit(coins, xp, explanation)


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
