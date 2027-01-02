extends RefCounted

const Journey = preload("res://game/journey.gd")
const Checkpoint = preload("res://game/checkpoint.gd")
const D = Journey.Descent
const Dungeon = D.Dungeon
const Loot = D.Loot


func run(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	trip.run.restore(1, [0], false, 100)
	var room := trip.run.game.room
	var secrets = room.reach.get("secrets")
	check.call(secrets != null, "Freiwillige verborgene Kampfgebiete")
	if secrets == null:
		return
	for value in [1873, 1874, 2828]:
		for n in range(1, 41):
			_plan(check, Dungeon.new(value, 0, Dungeon.VERSION, "", n, value == 2828))
		for depth in 3:
			_plan(check, Dungeon.new(value, depth))
		for region in ["fen", "frost", "grove", "mill"]:
			_plan(check, Dungeon.new(value, 0, Dungeon.VERSION, region))
	_chance(check, secrets[0])
	_crypt(check, trip, secrets[0])


func _plan(check: Callable, plan: Dungeon) -> void:
	var room := plan.room(plan.reach_index())
	var road := room.reach
	var secrets = road.get("secrets")
	check.call(secrets.size() in [2,3,4], "Zwei bis vier Zugänge")
	for secret in secrets:
		var home := road.centers[road.zone(secret.grip)]
		check.call(not room.path(home, secret.grip).is_empty() and not room.walkable(secret.chest),
			"Zugang erreichbar und dahinter verborgen bei %d / %d" % [plan.seed_value, plan.shaft_floor])
		secret.state = 1
		room.rebuild()
		check.call(not room.path(home, secret.chest).is_empty() and not room.path(secret.chest, home).is_empty(),
			"Hin- und Rückweg bei %d / %d" % [plan.seed_value, plan.shaft_floor])


func _chance(check: Callable, secret) -> void:
	for depth in 3:
		var total := 0
		for roll in 100:
			var blade: Loot = secret.prize(17, depth, roll)
			check.call(blade and blade.slot == Loot.WEAPON and blade.id not in Loot.HEIRLOOMS, "Reguläre Ausrüstung")
			if blade.affix in ["echo", "bloodcast"]:
				total += 1
				check.call(depth >= 1 and (depth == 2 or blade.affix != "bloodcast"), "Freischaltung")
		check.call(total == depth * 10, "Doppelte Chance bei Tiefe %d" % depth)


func _crypt(check: Callable, trip: Journey, secret) -> void:
	var run := trip.run
	var game := run.game
	var road := game.room.reach
	var gold := run.inventory.gold
	game.hero_pos = secret.grip
	game.container_hit.emit(secret.grip)
	check.call(secret.state == 1 and not secret.claim(run), "Durchbruch und verriegelte Truhe")
	var opened := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(opened and opened.run.game.room.walkable(secret.chest), "Entdeckter Zugang bleibt offen")
	run.advance(0.1)
	var ids := {}
	var revived := 0
	for tick in 160:
		for foe in game.enemies:
			if not foe.fighter.hp:
				continue
			if foe.revived:
				revived += 1
			elif foe.pack == secret.slot:
				ids[foe.serial] = true
			if tick < 3 and foe.chief:
				if tick == 1:
					foe.chief.prepare(game, foe)
					foe.chief.advance(game, foe, 1.6)
				continue
			foe.fighter.take_damage(999)
		run.advance(0.4)
		if secret.state == 2:
			break
	check.call(ids.size() == 81 and revived == 1, "80 Untote, Nekromant und ein begrenzter Totenruf")
	check.call(secret.state == 2 and run.inventory.gold == gold, "Freigabe ohne Gebietsprämie")
	var won := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(won and won.run.game.room.reach.get("secrets")[0].state == 2, "Ungeöffnete Truhe bleibt erhalten")
	while run.inventory.pickup(Loot.make("tonic")):
		pass
	game.hero_pos = secret.chest
	check.call(secret.claim(run) and not secret.claim(run) and run.ground().size() == 1,
		"Ein erreichbarer Fund bei voller Tasche")
	check.call(trip.portal().is_empty(), "Torreise mit gefundener Truhe")
	var loaded := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(loaded and loaded.portal().is_empty() and loaded.run.game.room.reach.get("secrets")[0].state == 3
		and loaded.run.ground().size() == 1, "Keine zweite Auszahlung nach Tor und Laden")
