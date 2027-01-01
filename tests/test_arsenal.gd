extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Journey = preload("res://game/journey.gd")
const Descent = Journey.Descent
const Dungeon = Descent.Dungeon
const Loot = Descent.Loot
const Figure = preload("res://art/figure.gd")

const FIRST := ["blacksword", "diamondaxe", "firewhip"]


func run(check: Callable) -> void:
	_crossroads(check)
	_shaft(check)
	_combat(check)


func _crossroads(check: Callable) -> void:
	for seed_value in [13, 42, 1873, 1874, 2828]:
		var run := Descent.new(seed_value)
		for depth in 3:
			run.depth = depth
			var room := run.plan.room(Dungeon.HUB)
			var spawn := room.arrival(run.plan.cell(Dungeon.ENTRY) - run.plan.cell(Dungeon.HUB))
			run._enter(Dungeon.HUB, spawn, run.game.hero)
			var drops := run.ground()
			check.call(drops.size() == 1, "Ein fester Fund an Wegscheide %d" % depth)
			if drops.size() != 1:
				continue
			var item: Loot = drops.keys()[0]
			check.call(item.id == FIRST[depth] and room.walkable(drops[item])
				and not room.path(spawn, drops[item]).is_empty(), "Erreichbarer Fund · " + item.title)
			run.collect(item)
			for tick in 600:
				run.advance(1.0 / 60)
				if item in run.inventory.bag:
					break
			run._enter(Dungeon.HUB, spawn, run.game.hero)
			check.call(item in run.inventory.bag and drops.is_empty(), "Einmalige Aufnahme · " + item.title)


func _shaft(check: Callable) -> void:
	var found := []
	for level in range(1, 11):
		var trip := Journey.new(1873)
		trip.completed = true
		trip.returned = true
		trip.shaft_cleared = level - 1
		trip.enter_shaft()
		var run := trip.run
		for depth in 4:
			run.depth = depth
			if depth:
				run._enter(0, Dungeon.START, run.game.hero)
			var number := run.shaft_floor()
			check.call(run.ground().is_empty(), "Noch keine Beute vor der Wache %d" % number)
			run._wave = run._waves.size() - 1
			run._finish_wave()
			check.call(run.ground().size() == number % 2, "Sagenwaffe an jedem zweiten Eingang · %d" % number)
			if run.ground().is_empty():
				continue
			var item: Loot = run.ground().keys()[0]
			check.call(item.id not in found and item.rare and item.slot == Loot.WEAPON
				and run.game.room.walkable(run.ground()[item]), "Eigener erreichbarer Fund · " + item.title)
			found.append(item.id)
			check.call(run.floors[depth].shaft_drops() == 0, "Sagenwaffe belegt keinen Ablageplatz")
			if depth == 0:
				for foe in run.game.enemies:
					foe.fighter.hp = 0
				var loaded := Checkpoint.decode(Checkpoint.encode(trip))
				check.call(loaded and loaded.run.ground().size() == 1
					and loaded.run.ground().keys()[0].id == item.id, "Sagenwaffe bleibt beim Laden liegen")
	check.call(found.size() == 20, "Zwanzig Waffen auf vierzig Ebenen")


func _combat(check: Callable) -> void:
	check.call(Loot.STRIKES.size() == 35, "Zwölf alte und 23 neue Waffen")
	var figure := Figure.new(false)
	for id: String in [""] + Loot.STRIKES.keys():
		figure.equip(id, "tower")
		var poses := []
		for step in [1, 2, 4]:
			figure.combo = step
			figure.follow_up = step != 1
			figure.pose(0.0, false, 0.5, -1.0, false)
			var grip := figure._chest.transform * figure._weapon.transform
			var point := grip * Vector3.FORWARD
			for previous: Vector3 in poses:
				check.call(point.distance_to(previous) > 0.12, "Drei verschiedene Schlagbahnen · " + id)
			poses.append(point)
		if id == "firewhip":
			var whip := figure._weapon
			check.call(whip.get_blend_shape_count() >= 4, "Die Feuerpeitsche hat bewegliche Windungen")
			figure.pose(0.0, false, 1.0, -1.0, false)
			for i in whip.get_blend_shape_count():
				check.call(is_zero_approx(whip.get_blend_shape_value(i)), "Volle Peitschenlänge beim Treffer")
	figure.free()
