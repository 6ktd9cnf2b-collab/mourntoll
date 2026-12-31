extends RefCounted

const Channel = preload("res://game/channel.gd")
const Encounter = preload("res://game/encounter.gd")
const Enemy = preload("res://game/enemy.gd")
const Fighter = preload("res://game/fighter.gd")
const Hazard = preload("res://game/hazard.gd")
const Magic = preload("res://game/magic.gd")
const Room = preload("res://game/room.gd")
const Skills = preload("res://game/skills.gd")
const STEP := 1.0 / 60


func run(check: Callable) -> void:
	for kind in Enemy.STATS:
		_solo(kind, check)
	_vampire(check)
	_zones(check)
	_cover(check)
	_spawn(check)
	_pair(check)
	_roles(check)
	_aftershocks(check)
	_cancellations(check)
	_chant(check)
	_chant_strikes(check)
	_chant_magic(check)
	_chant_areas(check)


func _roles(check: Callable) -> void:
	var game := Encounter.new(Room.new(1))
	game.hero_pos = Vector2.ZERO
	game.setup(["skeleton_sword", "hound"], Vector2(6, 0))
	game.warden_pos = Vector2(-4, 0)
	var hound := game.enemies[1]
	hound.pos = Vector2(4, 0)
	for tick in 30:
		game.advance(STEP)
	check.call(absf(hound.pos.y) > 0.6 and hound.pos.x < 4, "Der Hetzer sucht seitlich eine freie Flanke")
	game.setup(["skeleton_sword", "lancer"], Vector2(6, 0))
	var guard := game.enemies[1]
	var start := guard.pos
	game.alert = true
	for tick in 60:
		game.advance(STEP)
	check.call(guard.pos.distance_to(start) < 1.0, "Der Gratspieß hält den Zugang, während die Wache vorgeht")
	game.warden.take_damage(999)
	start = guard.pos
	for tick in 40:
		game.advance(STEP)
	check.call(guard.pos.distance_to(start) > 1, "Die letzte Wache lässt sich aus dem Zugang locken")
	game.setup(["skeleton_sword", "lancer", "archer"], Vector2(6, 0))
	game.hero_pos = Vector2(1, 3)
	var bow := game.enemies[2]
	bow.pos = Vector2(5, 3)
	check.call(not game.room.clear(bow.pos, game.hero_pos), "Die Säule versperrt die direkte Schussbahn")
	game.advance(STEP)
	check.call(not is_equal_approx(bow.pos.y, 3.0) and bow.fighter.phase == Fighter.Phase.IDLE,
		"Der Ascheschütze weicht seitlich aus, statt in die Deckung zu schießen")
	for tick in 180:
		game.advance(STEP)
		if bow.fighter.phase == Fighter.Phase.WINDUP:
			break
	check.call(bow.threatens(game.hero_pos, game.room), "Der Pfeil folgt erst aus der freien Bahn")
	# Die Gruppe findet keinen Treffer durch die Trennwand der Vorkrypta.
	game = Encounter.new(Room.new())
	game.setup(["skeleton_sword", "lancer", "archer"], Vector2(6, 0))
	game.hero_pos = Vector2(4.5, -2)
	for i in [1, 2]:
		var foe := game.enemies[i]
		foe.pos = Vector2(2, -2)
		foe.begin_attack(game.hero_pos, game.hero_pos, game.room)
		foe.advance_attack(foe.fighter.windup, game.hero, game.hero_pos, game.room)
	check.call(game.hero.hp == game.hero.max_hp, "Die Wand schützt auch gegen Spieß und Pfeil zusammen")
	# Im engen Durchlass passt nur ein gerader Weg entlang der Stoßbahn.
	var narrow := Room.new(1)
	narrow.bounds = Rect2(-1.49, -2.08, 2.98, 3.61)
	var spear := game.enemies[1]
	spear.pos = Vector2(0, -1.62)
	bow = game.enemies[2]
	bow.pos = Vector2(1.04, -1.28)
	for foe in [spear, bow]:
		foe.fighter.advance_attack(2.0, game.hero, false)
	spear.begin_attack(Vector2.ZERO, Vector2.ZERO, narrow)
	game.squad.support(spear, game.enemies, Vector2.ZERO, narrow)
	check.call(spear.threatens(Vector2.ZERO, narrow) and bow.fighter.phase == Fighter.Phase.IDLE
		and narrow.clear(bow.pos, bow.aim) and not bow.contains(Vector2.ZERO),
		"Ohne ausreichenden Ausweg entfällt der zweite Angriff trotz freier Schussbahn")


func _duel(kind: String) -> Encounter:
	var game := Encounter.new(Room.new(1))
	game.hero_pos = Vector2(-7, 1)
	game.setup([kind], Vector2(0, 1))
	game.hero_pos = Vector2(-5, 1)
	return game


func _solo(kind: String, check: Callable) -> void:
	var game := _duel(kind)
	var enemy := game.enemies[0]
	for frame in 240:
		game.advance(STEP)
		if game.warden.phase == Fighter.Phase.WINDUP:
			break
	check.call(enemy.kind == kind and game.warden.phase == Fighter.Phase.WINDUP
		and enemy.contains(game.hero_pos), Enemy.NAMES[kind] + " kündigt den Angriff in Reichweite an")
	game.advance(game.warden.windup - STEP * 2)
	check.call(game.hero.hp == game.hero.max_hp, kind + " trifft erst am Ende des Ausholens")
	game.advance(STEP)
	game.advance(STEP)
	check.call(game.hero.hp == game.hero.max_hp - game.warden.damage
		and game.warden.phase == Fighter.Phase.RECOVERY, kind + " trifft genau einmal")


func _zones(check: Callable) -> void:
	var sword := Enemy.new("skeleton_sword", Vector2.ZERO)
	sword.begin_attack(Vector2.LEFT, Vector2.LEFT, Room.new(1))
	check.call(not sword.line and sword.contains(Vector2.LEFT * (sword.radius - 0.001))
		and not sword.contains(Vector2.LEFT * (sword.radius + 0.01)),
		"Der Zweihänder trifft nur im angezeigten Nahkampfkreis")
	for kind in ["archer", "lancer", "skeleton_pike", "skeleton_axe"]:
		var game := _duel(kind)
		game.hero_pos = Vector2(-2, 1)
		game.advance(STEP)
		var enemy := game.enemies[0]
		var aim := enemy.aim
		var tip := enemy.end
		if kind in ["skeleton_pike", "skeleton_axe"]:
			check.call(is_equal_approx(enemy.center.distance_to(tip) + enemy.radius, enemy.fighter.reach),
				kind + " warnt einschließlich der runden Kappe bis zur Angriffsreichweite")
		check.call(enemy.line and enemy.contains(tip + Vector2.LEFT * enemy.radius * 0.9)
			and not enemy.contains(tip + Vector2.LEFT * enemy.radius * 1.1),
			kind + " trifft bis zur runden Spitze der Warnlinie")
		game.move_to(Vector2(-2, 3))
		for frame in 90:
			game.advance(STEP)
		check.call(enemy.aim == aim and enemy.end == tip and game.hero.hp == game.hero.max_hp,
			kind + " zielt nach dem Seitenschritt nicht nach")

	var cantor := _duel("cantor")
	cantor.hero_pos = Vector2(-2.5, 1)
	cantor.advance(STEP)
	var ring := cantor.enemies[0]
	check.call(ring.inner > 0 and not ring.contains(ring.center) and ring.contains(cantor.hero_pos),
		"Der Kantor warnt vor einem Ring mit sicherer Mitte")
	cantor.move_to(Vector2(-1, 1))
	for frame in 90:
		cantor.advance(STEP)
	check.call(cantor.hero.hp == cantor.hero.max_hp, "In die Ringmitte zu laufen schützt")

	var stalker := _duel("stalker")
	stalker.hero_pos = Vector2(-2, 1)
	stalker.move_to(Vector2(-2, 5))
	stalker.advance(STEP)
	var trap := stalker.enemies[0].center
	stalker.move_to(Vector2(-4, 1))
	for frame in 75:
		stalker.advance(STEP)
	check.call(trap.y > 2 and stalker.enemies[0].center == trap and stalker.hero.hp == 100,
		"Der Wegschneider zielt voraus, ein Richtungswechsel entkommt der Falle")


func _vampire(check: Callable) -> void:
	var game := _duel("vampire")
	game.warden.hp = 30
	game.hero_pos = Vector2(-3, 1)
	game.advance(STEP)
	var curse := game.enemies[0]
	check.call(curse.center == game.hero_pos and not curse.contains(curse.pos),
		"Der Vampir markiert den Standort des Pilgers")
	game.move_to(Vector2(-3, 3))
	game.advance(game.warden.windup)
	check.call(game.hero.hp == 100 and game.warden.hp == 30, "Kein Blutentzug nach Ausweichen")
	game.advance(game.warden.recovery)
	game.hero_pos = Vector2(-3, 1)
	game.advance(STEP)
	game.advance(game.warden.windup)
	check.call(game.hero.hp == 100 - game.warden.damage and game.warden.hp == 40,
		"Der Vampir heilt sich einmal pro Treffer")
	game.advance(game.warden.recovery)
	game.warden.hp = game.warden.max_hp - 2
	game.advance(STEP)
	game.advance(game.warden.windup)
	check.call(game.warden.hp == game.warden.max_hp, "Blutentzug hält das Lebensmaximum ein")
	game.advance(game.warden.recovery)
	game.warden.hp = 30
	game.hero.hp = 4
	game.advance(STEP)
	game.warden.interrupt()
	game.advance(game.warden.recovery)
	check.call(game.hero.hp == 4 and game.warden.hp == 30, "Kein Blutentzug nach einer Unterbrechung")
	game.advance(STEP)
	game.advance(game.warden.windup)
	check.call(game.hero.hp == 0 and game.warden.hp == 34, "Nur tatsächlich verlorenes Leben heilt")


func _cover(check: Callable) -> void:
	var game := Encounter.new()
	game.setup(["archer"], Vector2(1, -2))
	game.hero_pos = Vector2(2.5, -2)
	game.advance(STEP)
	var enemy := game.enemies[0]
	check.call(enemy.contains(game.hero_pos) and not enemy.contains(Vector2(4.5, -2)),
		"Die Schussbahn endet vor der Wand")
	var origin := enemy.pos
	for tick in 154:
		game.advance(STEP)
	check.call(enemy.pos.x < origin.x and game.room.walkable(enemy.pos),
		"Der Schütze sucht nach dem Schuss wieder Abstand")
	game = Encounter.new()
	game.setup(["cantor"], Vector2(1.5, -0.5))
	game.hero_pos = Vector2(2.5, -0.5)
	game.advance(STEP)
	game.move_to(Vector2(4.5, -0.5))
	for tick in 80:
		game.advance(STEP)
	check.call(game.enemies[0].contains(game.hero_pos) and game.hero.hp == game.hero.max_hp,
		"Die Wand bietet auch innerhalb des Rings Deckung")


func _spawn(check: Callable) -> void:
	for layout in Room.PILLAR_CENTERS.size():
		var game := Encounter.new(Room.new(layout))
		game.hero_pos = Vector2(-6, 0)
		game.setup(["archer", "hound"], game.hero_pos)
		game.advance(2.0)
		var safe := game.enemies.size() == 2 and not game.alert and game.hero.hp == 100
		for enemy in game.enemies:
			safe = safe and game.room.walkable(enemy.pos) and not game.room.path(
				game.hero_pos, enemy.pos).is_empty()
		check.call(safe and game.enemies[0].pos.distance_to(game.enemies[1].pos) > 1,
			"Beide Gegner starten getrennt und in sicherer Entfernung im Raum %d" % layout)


func _pair(check: Callable) -> void:
	var game := Encounter.new(Room.new(1))
	game.setup(["warden", "hound"], Vector2(4, 0))
	game.hero_pos = Vector2.ZERO
	game.enemies[0].pos = Vector2.LEFT
	game.enemies[1].pos = Vector2.RIGHT
	var seen := [false, false]
	var overlap := false
	for frame in 120:
		game.advance(STEP)
		var count := 0
		for index in 2:
			if game.enemies[index].fighter.phase == Fighter.Phase.WINDUP:
				seen[index] = true
				count += 1
		overlap = overlap or count > 1
	check.call(not overlap and seen == [true, true], "Ein Gegner nach dem anderen holt aus")
	game.attack(0)
	game.advance(0.15)
	game.attack(1)
	game.advance(0.1)
	check.call(game.warden == game.enemies[1].fighter and game.warden_pos == Vector2.RIGHT
		and game.warden.hp == game.warden.max_hp, "Zielwechsel bricht den alten Schlag ab")
	game.warden.hp = 1
	var skills := Skills.new()
	check.call(skills.use(game).is_empty() and not game.finished() and game.target_index == 0
		and game.alert and not game.attacking and game.hero.phase == Fighter.Phase.IDLE,
		"Ein Sieg per Fähigkeit lässt den Kampf offen und beendet den Autoangriff")
	game.attack(1)
	check.call(not game.attacking, "Ein besiegtes Ziel lässt sich nicht erneut angreifen")
	game.warden.hp = 1
	game.attack()
	game.advance(game.hero.windup)
	check.call(game.finished() and not game.alert and not game.attacking,
		"Erst der letzte besiegte Gegner beendet den Kampf")
	game.move_to(Vector2.UP)
	game.setup(["lancer", "cantor"], Vector2(5, 0))
	game.advance(STEP)
	check.call(game.hero_pos.y < 0 and not game.attacking, "Laufen bleibt beim Wellenwechsel möglich")


func _duet() -> Encounter:
	var game := Encounter.new()
	game.setup(["cantor", "gnome"], Vector2(4, 1))
	game.hero_pos = Vector2(0, 1)
	game.enemies[0].pos = Vector2(1, 1)
	game.enemies[1].pos = Vector2(1, 2)
	return game


func _chant(check: Callable) -> void:
	for amount: int in [1, 5, 20]:
		var game := _duet()
		var gnome := game.enemies[1].fighter
		game.enemies[1].receive_chant(game.enemies[0], game.room)
		gnome.take_damage(amount)
		check.call(gnome.hp == 12 - ceili(amount * 0.5), "Einfacher Schutz bei %d Schaden" % amount)
	var game := _duet()
	var cantor := game.enemies[0]
	var gnome := game.enemies[1]
	gnome.pos = cantor.pos + Vector2.LEFT * 6
	gnome.fighter.take_damage(2)
	check.call(gnome.fighter.hp == 11, "Bis einschließlich sechs Meter gilt der Schutz")
	gnome.pos.x -= 0.001
	gnome.fighter.take_damage(2)
	check.call(gnome.fighter.hp == 9, "Hinter sechs Metern fällt der Schutz sofort weg")
	cantor.pos = Vector2(-3, -1)
	gnome.pos = Vector2(1, -1)
	gnome.fighter.take_damage(2)
	check.call(gnome.fighter.hp == 7, "Der Pfeiler unterbricht den Gesang")
	cantor.pos = Vector2(1, 1)
	gnome.fighter.take_damage(2)
	check.call(gnome.fighter.hp == 6, "Bei neuer Sicht schützt der Kantor sofort")
	cantor.fighter.take_damage(68)
	gnome.fighter.take_damage(5)
	check.call(game.warden.hp == 1 and game.target_index == 1, "Nach dem Tod des Kantors voller Schaden")
	game = _duet()
	game.enemies[1].fighter.take_damage(23)
	game.advance(2.0)
	check.call(game.warden.hp == 68 and game.enemies[1].fighter.hp == 0,
		"Auch unter Schutz kann der Gnom zuerst sterben und bleibt tot")
	game = _duet()
	cantor = game.enemies[0]
	gnome = game.enemies[1]
	gnome.pos = game.hero_pos + Vector2.LEFT
	var overlap := false
	for tick in 240:
		game.advance(STEP)
		if cantor.fighter.phase == Fighter.Phase.WINDUP and gnome.fighter.phase == Fighter.Phase.WINDUP:
			overlap = true
	check.call(not overlap, "Im Duett holt höchstens einer aus")


func _chant_strikes(check: Callable) -> void:
	var game := _duet()
	var cantor := game.warden
	var gnome := game.enemies[1].fighter
	var skills := Skills.new()
	skills.gain(500)
	skills.select("banish")
	cantor.begin_attack()
	check.call(skills.use(game).is_empty() and cantor.phase == Fighter.Phase.RECOVERY,
		"Der Bannschlag unterbricht den Kantor")
	cantor.advance_attack(cantor.recovery - STEP, game.hero, false)
	gnome.take_damage(2)
	check.call(gnome.hp == 10, "Bis zum Ende der Erholung bleibt der Schutz aus")
	cantor.advance_attack(STEP, game.hero, false)
	gnome.take_damage(2)
	check.call(gnome.hp == 9, "Der Gesang setzt nach der Erholung wieder ein")
	cantor.begin_attack()
	cantor.advance_attack(cantor.windup, game.hero, false)
	gnome.take_damage(2)
	check.call(gnome.hp == 8, "Normale Erholung unterbricht den Gesang nicht")
	for primary in [0, 1]:
		game = _duet()
		game.warden.hp = 1
		game.attack(primary)
		game.hero.begin_attack()
		game._advance_strike(game.hero.windup)
		check.call(game.enemies[0].fighter.hp == 0 and game.enemies[1].fighter.hp == 4,
			"Der gesamte Hieb zählt vor dem Tod des Kantors, Hauptziel %d" % primary)
	game = _duet()
	game.hero.hp = 40
	game.warden.hp = 2
	skills.reset()
	skills.select("drain")
	check.call(skills.use(game).is_empty() and game.enemies[1].fighter.hp == 1 and game.hero.hp == 53,
		"Entzug heilt nur die zwei verlorenen Leben des Kantors und elf des geschützten Gnoms")
	game = _duet()
	game.hero.hp = 40
	skills.reset()
	check.call(skills.use(game).is_empty() and game.hero.hp == 61, "Auch mit Schutz bleibt Entzug gedeckelt")
	game = _duet()
	skills = Skills.new()
	skills.calling = "sentinel"
	skills.select("bastion")
	game.warden.begin_attack()
	check.call(skills.use(game).is_empty() and game.enemies[1].fighter.hp == 2,
		"Der Eisenchor trifft beide vor der Unterbrechung")
	game.enemies[1].fighter.take_damage(2)
	check.call(game.enemies[1].fighter.hp == 0, "Beim nächsten Treffer ist der Schutz weg")


func _chant_magic(check: Callable) -> void:
	for id in ["ring", "wall", "fireball", "frost", "wrath"]:
		var game := _duet()
		var gnome := game.enemies[1]
		game.warden.hp = 1
		# Für große Treffer den Lebensvorrat erhöhen, damit die Halbierung messbar ist.
		gnome.fighter.max_hp = 100
		gnome.fighter.hp = gnome.fighter.max_hp
		if id == "wrath":
			game.wrath.charge = game.wrath.REQUIRED
			game.ring()
			game.advance(0.2)
		else:
			var skills := Skills.new()
			skills.learn(id)
			var magic := Magic.new(51)
			check.call(magic.cast(id, game, skills).is_empty(), "Zauber gegen das Paar · " + id)
			if id == "frost":
				var path := PackedVector2Array([game.hero_pos, game.hero_pos + Vector2.RIGHT * 0.4])
				magic.active[0].paths = [path]
				gnome.pos = game.hero_pos + Vector2.RIGHT * 0.5
			magic.advance(0.08, game)
			if id == "ring":
				magic.advance(0.5, game)
		var damage: int = {"ring": 5 + 9, "wall": 6, "fireball": 17, "frost": 16, "wrath": 30}[id]
		check.call(game.enemies[0].fighter.hp == 0 and gnome.fighter.hp == 100 - damage,
			"Schutz vor dem ersten Flächentreffer zählt, danach voller Schaden · " + id)


func _chant_areas(check: Callable) -> void:
	# Die beiden Umweltgefahren gibt es in anderen Räumen. Ihre gemeinsame
	# Trefferregel lässt sich am Paar unabhängig von der Raumfolge prüfen.
	for reverse in [false, true]:
		for source in ["channel", "hazard", "wrath"]:
			var game := _duet()
			var singer := game.enemies[0]
			var gnome := game.enemies[1]
			singer.fighter.hp = 1
			if reverse:
				game.enemies.reverse()
			var remaining := 2
			match source:
				"channel":
					var channel := Channel.new()
					channel.pull()
					channel.advance(2.0, game)
				"hazard":
					var hazard := Hazard.new("fen")
					game.alert = true
					hazard.advance(2.0, game, false)
					hazard.advance(2.0, game, false)
				"wrath":
					gnome.fighter.max_hp = 60
					gnome.fighter.hp = 60
					remaining = 30
					game.wrath.charge = game.wrath.REQUIRED
					game.ring()
					game.wrath.advance(0.2, game.enemies)
			check.call(singer.fighter.hp == 0 and gnome.fighter.hp == remaining,
				"Der Schutz gilt unabhängig von der Reihenfolge · %s, umgekehrt %s" % [source, reverse])


func _gate_pair(kind: String, resonance: String) -> Encounter:
	var game := _duel(kind)
	game.hero_pos = Vector2(-1.7, 1)
	game.enemies[0].resonance = resonance
	game._add_enemy("gnome", game.hero_pos + Vector2.UP)
	return game


func _aftershocks(check: Callable) -> void:
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		for form in ["step", "hollow"]:
			var label: String = kind + " · " + form
			var game := _gate_pair(kind, form)
			var guard := game.enemies[0]
			var origin := game.hero_pos if form == "step" else guard.pos
			game.advance(game.warden.windup + 0.4)
			var remaining := game.hero.max_hp - game.warden.damage
			check.call(game.hero.hp == remaining, "Zunächst nur der normale Treffer · " + label)
			game.advance(0.449)
			game.advance(0.0005)
			check.call(game.hero.hp == remaining and game.enemies.all(func(foe):
				return foe.fighter.phase != Fighter.Phase.WINDUP),
				"Bis zum Nachschlag wartet auch der Gnom · " + label)
			game.advance(0.0005)
			game.advance(STEP)
			check.call(game.hero.hp == remaining - 9 and game.enemies[1].fighter.phase == Fighter.Phase.WINDUP,
				"Nach 0,85 s genau neun Schaden, dann darf der Gnom angreifen · " + label)
			var edges := [1.299, 1.3, 1.301] if form == "step" else [1.499, 1.5, 3.0, 3.001]
			for radius: float in edges:
				game = _gate_pair(kind, form)
				guard = game.enemies[0]
				guard.begin_attack(game.hero_pos, game.hero_pos, game.room)
				guard.advance_attack(game.warden.windup, game.hero, Vector2(0, -2), game.room)
				guard.pos += Vector2.DOWN
				var point := origin + Vector2.UP * radius
				guard.advance_attack(1.0, game.hero, point, game.room)
				guard.advance_attack(1.0, game.hero, point, game.room)
				var hit := radius <= 1.3 if form == "step" else (radius >= 1.5 and radius <= 3.0)
				check.call(game.hero.hp == (91 if hit else 100),
					"Ortsfester Nachschlag nach verfehltem Angriff bei %.3f m · %s" % [radius, label])
			game = _gate_pair(kind, form)
			game.advance(game.warden.windup + 1.0)
			check.call(game.hero.hp == remaining - 9, "Beide Treffer im selben langen Schritt · " + label)


func _cancellations(check: Callable) -> void:
	for kind in ["skeleton_sword", "skeleton_pike", "skeleton_axe"]:
		for action in ["parry", "interrupt", "kill"]:
			var game := _gate_pair(kind, "step")
			var guard := game.enemies[0]
			game.advance(game.warden.windup - 0.2)
			if action == "parry":
				check.call(game.parry(), "Die Parade bleibt verfügbar · " + kind)
				game.advance(0.2)
				game.stop_actions()
			elif action == "interrupt":
				guard.fighter.interrupt()
			else:
				game.advance(0.2)
				guard.fighter.take_damage(100)
			var hp := game.hero.hp
			guard.advance_attack(2.0, game.hero, game.hero_pos, game.room)
			check.call(game.hero.hp == hp and guard.aftershock == 0.0,
				"Warnung und Nachschlag entfallen · %s · %s" % [kind, action])
