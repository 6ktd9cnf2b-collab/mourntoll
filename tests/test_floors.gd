extends RefCounted

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Loot = preload("res://game/loot.gd")
const Pilgrim = preload("res://tests/pilgrim.gd")


func run(check: Callable) -> void:
	_detour(check)
	var variants := [{}, {}, {}]
	check.call(Descent.DEPTHS == 3, "Drei Ebenen führen zur Quelle")
	# Jede Ausgangsvariante aus jeder der vier Richtungen betreten.
	for value: int in [0, 1, 7, 8, 9, 13, 19, 25, 26, 36, 42, 44, 53, 124, 1873, 1874]:
		var trial := Descent.new(value)
		var gold := trial.inventory.gold
		# Beim kurzen Weg bleiben selbst die optionalen Kammern unberührt.
		var backtrack := value != 42
		for depth in 3:
			var layout := trial.plan.variants[Dungeon.EXIT]
			var entry := trial.plan.doors(Dungeon.EXIT)[0]
			variants[depth][[layout, entry]] = true
			var success := _floor(trial, depth, backtrack)
			check.call(success, "Seed %d · Ebene %d mit Startwerten und sicheren Ankünften" % [value, depth + 1])
			if not success:
				break
		check.call(trial.inventory.gold == gold + 2 * (8 + 12 + 16),
			"Seed %d · sechs Raumprämien, je Ebene vier Münzen mehr pro Sieg" % value)
		if backtrack:
			check.call(_return_path(trial), "Seed %d · freie Rückwege und keine doppelten Funde" % value)
		else:
			check.call(Pilgrim.visit(trial, Dungeon.CHAMBER) and Pilgrim.fight(trial) and trial.completed,
				"Seed %d · ohne Funde bis zum Sieg in der Glockenkammer" % value)
		check.call(Pilgrim.visit(trial, Descent.HOME) and trial.returned,
			"Seed %d · über die richtige Treppe zurück ins Dorf" % value)
	for depth in 3:
		check.call(variants[depth].size() == 12, "Alle Ausgangsvarianten und Zugänge auf Ebene %d gespielt" % (depth + 1))


func _detour(check: Callable) -> void:
	for depth in [1, 2]:
		for value in [12, 13, 14]:
			var trial := Descent.new(value)
			trial.depth = depth
			trial.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB], false, 100)
			var turns := 0
			while trial.current != Dungeon.EXIT and turns < 5 and trial.forward() != Dungeon.HUB:
				if not Pilgrim.visit(trial, trial.forward()):
					break
				turns += 1
			var onward := Descent.DOWN if depth == 1 else Dungeon.CHAMBER
			check.call(turns >= 2 and trial.current == Dungeon.EXIT and trial.arrived_from == Dungeon.ARCH
				and _safe(trial, onward), "Der Umweg erreicht das bewachte Tor von der Seite · %d" % value)
			check.call(Pilgrim.fight(trial), "Die Wache ist auch vom zweiten Eingang aus besiegbar")
			var prize := trial.inventory.gold
			var dropped := trial.ground().keys()
			# Beim Rückweg soll auch ein Trank an derselben Stelle liegen bleiben.
			trial.auto_supplies = false
			check.call(Pilgrim.visit(trial, Dungeon.HUB) and Pilgrim.visit(trial, Dungeon.EXIT)
				and not trial.guarded() and trial.inventory.gold == prize and trial.ground().keys() == dropped,
				"Beide Wege teilen sich dieselbe Wache und dieselbe Beute")


func _floor(trial: Descent, depth: int, backtrack: bool) -> bool:
	if trial.depth != depth or trial.current != Dungeon.ENTRY or trial.visited != [Dungeon.ENTRY]:
		return false
	var up := Descent.HOME if depth == 0 else Descent.UP
	if not _safe(trial, up) or not Pilgrim.fight(trial) or not Pilgrim.visit(trial, Dungeon.HUB):
		return false
	if backtrack and not _collect_armor(trial):
		return false
	if not Pilgrim.visit(trial, Dungeon.EXIT):
		return false
	var down := Descent.DOWN if depth < 2 else Dungeon.CHAMBER
	if not _safe(trial, down) or not Pilgrim.fight(trial):
		return false
	return depth == 2 or Pilgrim.visit(trial, Descent.DOWN)


func _collect_armor(trial: Descent) -> bool:
	if not Pilgrim.visit(trial, Dungeon.CACHE) or trial.ground().size() != 1:
		return false
	var armor: Loot = trial.ground().keys()[0]
	trial.collect(armor)
	for tick in 420:
		trial.advance(Pilgrim.STEP)
		if trial.game.route.is_empty():
			break
	return (armor.slot == Loot.ARMOR and trial.inventory.bag.has(armor)
		and trial.ground().is_empty() and Pilgrim.visit(trial, Dungeon.HUB))


func _safe(trial: Descent, stairs: int) -> bool:
	var game := trial.game
	var spawn := game.hero_pos
	var paths := trial.connections()
	var side := trial.plan.passages != null and trial.current == Dungeon.EXIT
	if (Dungeon.ARCH in paths) != side or paths.size() != 2 + int(side) or Dungeon.HUB not in paths or stairs not in paths:
		return false
	for destination in paths:
		if game.room.path(spawn, trial.threshold(destination)).is_empty() or trial.travel(destination):
			return false
	for enemy in game.enemies:
		if enemy.pos.distance_to(spawn) <= Encounter.ALERT_DISTANCE or game.room.path(spawn, enemy.pos).is_empty():
			return false
	trial.advance(1.0)
	return (not game.alert and game.hero_pos == spawn and game.hero.hp == Fighter.HERO.max_hp
		and game.hero.damage == Fighter.HERO.damage)


func _return_path(trial: Descent) -> bool:
	var gold := trial.inventory.gold
	for depth in range(2, -1, -1):
		if trial.depth != depth or trial.current != Dungeon.EXIT or trial.guarded():
			return false
		if not trial.game.room.walkable(trial.game.hero_pos) or trial.game.alert:
			return false
		for room in [Dungeon.HUB, Dungeon.CACHE, Dungeon.HUB, Dungeon.ENTRY]:
			if not Pilgrim.visit(trial, room) or trial.current != room or trial.guarded():
				return false
			if room == Dungeon.CACHE and not trial.ground().is_empty():
				return false
		var weapons := trial.ground().keys().filter(func(item): return item.slot == Loot.WEAPON)
		var learned: bool = depth > 0 and Descent.BOOKS[depth][Dungeon.ENTRY] in trial.skills.spells
		var expected := 2 if depth > 0 and not learned else 1
		if trial.visited.size() != 4 or weapons.size() != 1 or trial.ground().size() != expected:
			return false
		if depth > 0 and not Pilgrim.visit(trial, Descent.UP):
			return false
	var armor := trial.inventory.bag.keys().filter(func(item): return item.slot == Loot.ARMOR)
	var potions := trial.inventory.bag.keys().filter(func(item): return item.slot == Loot.CONSUMABLE)
	return trial.inventory.gold == gold and armor.size() == 3 and (
		trial.inventory.bag.size() == armor.size() + potions.size())
