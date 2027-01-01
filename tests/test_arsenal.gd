extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Journey = preload("res://game/journey.gd")
const Descent = Journey.Descent
const Dungeon = Descent.Dungeon
const Loot = Descent.Loot
const Shop = preload("res://game/shop.gd")
const Fighter = Descent.Fighter
const Figure = preload("res://art/figure.gd")

const FIRST := ["blacksword", "diamondaxe", "firewhip"]


func run(check: Callable) -> void:
	_crossroads(check)
	_shaft(check)
	_progression(check)
	_trade(check)
	_combat(check)
	_whip(check)


func _crossroads(check: Callable) -> void:
	for seed_value in [13, 42, 1873, 1874, 2828]:
		var trip := Journey.new(seed_value)
		trip.depart()
		var run := trip.run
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
			if depth == 0:
				var copy := Checkpoint.decode(Checkpoint.encode(trip))
				check.call(copy and copy.run.ground().size() == 1
					and copy.run.ground().keys()[0].id == item.id, "Beim Laden bleibt genau ein Schwert liegen")
			run.collect(item)
			for tick in 600:
				run.advance(1.0 / 60)
				if item in run.inventory.bag:
					break
			run._enter(Dungeon.HUB, spawn, run.game.hero)
			check.call(item in run.inventory.bag and drops.is_empty(), "Einmalige Aufnahme · " + item.title)
			if depth == 0:
				var restored := Checkpoint.decode(Checkpoint.encode(trip))
				check.call(restored and restored.run.ground().is_empty(), "Aufgehobener Fund bleibt beim Laden fort")
	for region: String in Dungeon.Expedition.IDS + [Dungeon.Mill.ID]:
		var run := Descent.new(1873, Descent.Inventory.new(), Descent.Skills.new(), Dungeon.VERSION, region)
		run._enter(Dungeon.HUB, Dungeon.START, run.game.hero)
		check.call(run.ground().is_empty(), "Kein zweiter Fund auf einem Nebenpfad · " + region)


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


func _progression(check: Callable) -> void:
	var previous := 0.0
	for i in range(0, Loot.SAGAS.size(), 2):
		var average := 0.0
		for id: String in Loot.SAGAS.slice(i, i + 2):
			var item := Loot.make(id)
			average += (Fighter.HERO.damage + item.damage) / item.attack_time() / 2.0
		check.call(average > previous, "Der mittlere Schaden pro Sekunde steigt in Schicht %d" % (i / 2 + 1))
		previous = average
	check.call(not Loot.roll(42, Loot.WEAPON, Loot.HEIRLOOMS), "Feste Waffen sind vom Zufallswurf getrennt")
	for id: String in Loot.HEIRLOOMS:
		var item := Loot.make(id)
		check.call(not item.fit_grip("long") and not Loot.make(id, "sharp", 3)
			and not Loot.make(id, "resolve"), "Keine zusätzlichen Boni oder Griffwechsel · " + id)
		for calling: String in Journey.Calling.PROFILES:
			var pack := Descent.Inventory.new()
			pack.calling = calling
			var hero := Fighter.new(Fighter.HERO)
			var target := Fighter.new(Fighter.WARDEN)
			pack.pickup(item)
			pack.equip(item)
			pack.apply_to(hero)
			hero.begin_attack()
			hero.advance(hero.windup, target, item.reach(), true)
			check.call(target.max_hp - target.hp == Journey.Calling.PROFILES[calling].damage + item.damage,
				"Schaden am Reichweitenrand · " + id + " · " + calling)


func _trade(check: Callable) -> void:
	for layers in 11:
		var stock := Shop.new(Shop.SMITH, true, true, layers).stock
		var ids := stock.map(func(item: Loot): return item.id)
		check.call(ids == Shop.STOCK[Shop.SMITH] + FIRST + Loot.SAGAS.slice(0, 2 * layers),
			"Raban verkauft nur bereits erreichbare Fundstücke · Schicht %d" % layers)
	for merchant in [Shop.SMITH, Shop.GROCER]:
		check.call(Shop.new(merchant, true).stock.size() == Shop.STOCK[merchant].size(),
			"Unverändertes Angebot vor dem Endkampf")
	var trip := Journey.new(42)
	trip.returned = true
	trip.completed = true
	trip.shaft_cleared = 10
	var shop := Shop.new(Shop.SMITH, true, true, 10)
	var sword := shop.stock.back() as Loot
	var pack := trip.inventory
	pack.gold = sword.price
	check.call(shop.buy(pack, sword) and pack.gold == 0 and pack.equip(sword)
		and pack.assign_quick(3, sword), "Nachkauf und Schnellzugriff im abgeschlossenen Spiel")
	var saved := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(saved)
	check.call(restored and restored.inventory.weapon_id() == "excalibur"
		and restored.inventory.shortcuts[3].id == "excalibur", "Angelegte Sagenwaffe behält Schnellzugriff")
	saved.items[0].grip = "short"
	check.call(not Checkpoint.decode(saved), "Falscher Griff einer Sagenwaffe wird beim Laden abgewiesen")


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


func _whip(check: Callable) -> void:
	var hero := Figure.new(false)
	Engine.get_main_loop().root.add_child(hero)
	hero.equip("firewhip", "")
	hero.rare_weapon = true
	var actor := Fighter.new(Fighter.HERO)
	actor.set_attack(27, Loot.STRIKES.firewhip)
	actor.begin_attack()
	var mesh := hero._weapon.mesh
	var base: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var shapes := mesh.surface_get_blend_shape_arrays(0)
	var end := 0
	for i in base.size():
		if base[i].z < base[end].z:
			end = i
	var dt := 1.0 / 60
	var error := 0.0
	var samples := 0
	for frame in 64:
		actor.advance_attack(dt, null, false)
		var winding := actor.phase == Fighter.Phase.WINDUP
		var returning := actor.phase == Fighter.Phase.RECOVERY
		hero.pose(dt, false, actor.progress() if winding else -1.0, actor.progress() if returning else -1.0, false)
		hero.trace(dt, actor, false)
		if hero.trail._points.is_empty() or hero.trail._points.back().age > dt + 0.001:
			continue
		var point := base[end]
		for i in shapes.size():
			var offset: Vector3 = shapes[i][Mesh.ARRAY_VERTEX][end] - base[end]
			point += offset * hero._weapon.get_blend_shape_value(i)
		error = maxf(error, hero._weapon.to_global(point).distance_to(hero.trail._points.back().tip))
		samples += 1
	check.call(samples > 10 and error < 0.001 and hero.trail.element == "fire",
		"Feuerspur folgt der tatsächlichen Peitschenspitze beim Entrollen und Zurückholen")
	check.call(is_equal_approx(hero._weapon.get_blend_shape_value(8), 1.0)
		and not hero.trail.visible, "In Ruhe rollt sich die Schnur vollständig ein und die Spur erlischt")
	hero.free()
