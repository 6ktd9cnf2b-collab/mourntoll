extends SceneTree

const Pilgrim = preload("res://tests/pilgrim.gd")
const Journey = preload("res://game/journey.gd")
const Descent = Journey.Descent
const Checkpoint = preload("res://game/checkpoint.gd")
const Book = Descent.ShaftBook
const STEP := 1.0 / 60.0

var trip: Journey
var run: Descent:
	get: return trip.run
var battles := 0
var guards := 0
var loaded := 0
var failure := ""
var side_path := false
var armament := false
var finds := 0


func _initialize() -> void:
	_play.call_deferred()


func _play() -> void:
	var args := OS.get_cmdline_user_args()
	var last := Book.TITLES.size()
	armament = args == PackedStringArray(["waffen"])
	if args.size() == 2 and args[0] == "matrix" and args[1] in ["1873", "1874", "2828"]:
		# Für den Planvergleich beginnt jede Schicht mit demselben Seed.
		for chapter in range(1, last + 1):
			if not _route(chapter, chapter, int(args[1])):
				quit(1)
				return
	else:
		var first := 1
		if not args.is_empty() and not armament:
			first = int(args[0])
			if first < 1 or first > last:
				printerr("Erwartet waffen, eine Schicht oder matrix mit Seed 1873, 1874 oder 2828.")
				quit(1)
				return
			last = first
		if not _route(first, last):
			quit(1)
			return
	if armament:
		print("%d Sagenwaffen geborgen und angelegt" % finds)
	print("SCHACHT OK · %d Kämpfe · %d feste Gegner · %d Ladevorgänge" % [battles, guards, loaded])
	quit()


func _route(first: int, last: int, fixed := 0) -> bool:
	for calling: String in Journey.Calling.PROFILES:
		for alternate in [false, true]:
			side_path = alternate
			var value: int = fixed if fixed else [1873, 1874, 2828][Journey.Calling.PROFILES.keys().find(calling)]
			trip = Journey.new(value)
			trip.choose_calling(calling)
			trip.completed = true
			trip.returned = true
			trip.shaft_cleared = first - 1
			for level in range(first, last + 1):
				if not _chapter(level, value == 2828):
					var here := "%d/%d" % [run.shaft_floor(), run.current] if run else "Dorf"
					printerr("Abbruch %d %s %s bei %s · %s" % [level, calling, alternate, here, failure])
					return false
			print("Heimkehr %d–%d · %s · %s" % [first, last, calling, "Seitenweg" if alternate else "direkt"])
	return true


func _reload() -> bool:
	var copy := Checkpoint.decode(JSON.parse_string(JSON.stringify(Checkpoint.encode(trip), "", true, true)))
	if not copy:
		failure = "Laden"
		return false
	trip = copy
	loaded += 1
	return true


func _chapter(level: int, fallback: bool) -> bool:
	var purse := trip.inventory.gold
	if not trip.enter_shaft(fallback):
		return false
	for depth in 4:
		if run.depth != depth or run.current != 0:
			return false
		for base in [0, 4, 8]:
			if base != 0 and not _walk(base):
				return false
			if not _fight():
				return false
			if armament and base == 0 and not _arm():
				return false
			if side_path and base + 3 == run.plan.shaft.bypass:
				if not _walk(base + 3) or not _operate():
					return false
			else:
				if not _walk(base + 1):
					return false
				if side_path and (not _walk(base + 3) or not _operate() or not _walk(base + 1)):
					return false
			if not _walk(base + 2) or not _fight() or not _operate():
				return false
			if not _reload():
				return false
		if level == 8 and run.shaft_story.released() != 10 * (depth + 1):
			failure = "Falsche Zahl abgelegter Riemen nach dem Laden"
			return false
		if not run.shaft_story.complete(run.shaft_floor()) or trip.shaft_cleared != level - 1:
			return false
		if depth < 3 and not _walk(Descent.DOWN):
			return false
	if level == 6 and run.shaft_story.tied() != 40:
		failure = "Unvollständige Messleine nach dem Laden"
		return false
	if trip.portal() or not _reload() or trip.shaft_cleared != level - 1 or trip.portal():
		failure = "Torbesuch"
		return false
	if not _walk(Descent.HOME):
		return false
	trip.return_home()
	var gold := trip.inventory.gold
	if gold != purse + 24 * Descent.ROOM_GOLD or not trip.completed:
		failure = "Reguläres Raumgold und ursprüngliche Namenstafel erwartet"
		return false
	trip.return_home()
	return not run and trip.shaft_cleared == level and trip.inventory.gold == gold and _reload()


# Nur mit -- waffen die letzte Waffe ablegen und den aktuellen Fund übernehmen.
func _arm() -> bool:
	var number := run.shaft_floor()
	if number % 2 == 0:
		return run.ground().is_empty()
	var expected: String = Descent.Loot.SAGAS[floori(number / 2.0)]
	if run.ground().size() != 1 or run.ground().keys()[0].id != expected:
		failure = "Fund erwartet · " + expected
		return false
	var item: Descent.Loot = run.ground().keys()[0]
	run.collect(item)
	for step in 600:
		run.advance(STEP)
		if item in trip.inventory.bag:
			break
	var old: Descent.Loot = trip.inventory.equipped.get(Descent.Loot.WEAPON)
	if not trip.inventory.equip(item):
		failure = "Aufheben oder Anlegen · " + expected
		return false
	run.apply_gear()
	if old:
		if not trip.inventory.drop(old):
			failure = "Ablegen · " + old.title
			return false
		run.drop(old)
	if not _reload() or run.game.hero.weapon == null or run.game.hero.weapon.id != expected:
		failure = "Waffenwechsel nach dem Laden · " + expected
		return false
	finds += 1
	return true


func _operate() -> bool:
	for attempt in 24:
		var slot := run.shaft_story.next_slot(run.shaft_floor(), run.current)
		if slot < 0 and run.current % 4 == 3:
			for i in run.shaft_controls().size():
				if run.shaft_controls()[i].active:
					slot = i
					break
		if slot < 0:
			return true
		if run.shaft_story.waiting() > 0.0:
			run.advance(run.shaft_story.waiting())
		if not run.use_device(slot):
			failure = "Gerät %d" % slot
			return false
		for i in 900:
			run.advance(STEP)
			if run.game.route.is_empty():
				break
		if not _reload():
			return false
	failure = "Aufgabe wiederholt sich"
	return false


func _walk(target: int) -> bool:
	var before := run.game
	if run.travel(target):
		for step in 2400:
			run.advance(STEP)
			if run.finale:
				battles += 1
				guards += run.finale.total
				if not _reload() or not run.finale or not Pilgrim.breakthrough(run):
					failure = "Finale am Tor %d" % target
					return false
				return _reload()
			if run.returned or run.game != before:
				return true
	failure = "Weg zu %d" % target
	return false


func _fight() -> bool:
	battles += 1
	var wave := -1
	var goal := Vector2.INF
	var game := run.game
	for step in 16200:
		if not run.guarded():
			return true
		if run.finished():
			break
		if game.toll:
			failure = "Glockenschlag im Schacht"
			return false
		if wave != run._wave:
			for source in run.shaft_combat.threads:
				if source not in game.enemies or run.shaft_combat.threads[source] not in game.enemies:
					failure = "Faden außerhalb der Wache"
					return false
			guards += game.enemies.size()
			wave = run._wave
		var trial := run.shaft_combat.trial
		var next := trial.goal if trial else Vector2.INF
		if next.is_finite() and goal != next:
			game.release()
			run.move_to(next)
		elif not next.is_finite() and game.warden.hp > 0 and not game.attacking:
			var nearest := INF
			var winner := -1
			for i in game.enemies.size():
				var foe := game.enemies[i]
				var dist := game.hero_pos.distance_to(foe.pos)
				if foe.fighter.hp > 0 and dist < nearest:
					winner = i
					nearest = dist
			run.attack(winner)
			game.hold(game.warden_pos - game.hero_pos)
		var incoming := game.parry_target()
		if incoming >= 0 and game.enemies[incoming].parry_open(0.16):
			run.parry()
		# Nur die anfängliche Klassenfähigkeit einsetzen, sobald sie bereit ist.
		if not trial and game.warden.hp > 0 and trip.skills.cooldown <= 0.0 and step % 12 == 0:
			run.cast()
		goal = next
		run.advance(STEP)
	failure = "Welle %d, Leben %d, Ziel %s" % [wave, game.hero.hp, goal]
	return false
