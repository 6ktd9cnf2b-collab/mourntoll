extends RefCounted

const Combat = preload("res://game/shaft_combat.gd")
const Battle = preload("res://art/shaft_battle.gd")
const Figure = preload("res://art/figure.gd")
const Encounter = preload("res://game/encounter.gd")
const Room = Encounter.Room


func run(check: Callable) -> void:
	_costumes(check)
	_rope(check)
	_hook(check)
	_cover(check)
	_play(check, 1)
	_scales(check)
	_play(check, 2)
	_cast(check)
	_play(check, 3)
	_wedges(check)
	_play(check, 4)
	_supports(check)
	_play(check, 5)
	_tiller(check)
	_play(check, 6)
	_coin(check)
	_play(check, 7)
	_thread(check)
	_play(check, 8)
	_tide(check)
	_play(check, 9)
	_handover(check)
	_play(check, 10)


func _room() -> Encounter:
	var hall := Room.Hall.new(Vector2(56, 54), Vector2.INF, 1, false, 0, "shaft")
	var game := Encounter.new(Room.new(1, [], 0, hall))
	game.hero_pos = Vector2(0, 3)
	return game


func _start(level: int, boss := true) -> Combat:
	var game := _room()
	var kind := Combat.boss_kind(level) if boss else Combat.elite_kind(level)
	game.setup([kind], Vector2.ZERO, [] if boss else [Vector2.ZERO])
	game.warden_pos = Vector2.ZERO
	var combat := Combat.new(level * 4, game)
	combat.setup([0 if boss else level], boss)
	return combat


func _rope(check: Callable) -> void:
	for evade in [true, false]:
		var combat := _start(1, false)
		var game := combat.game
		game.hero_pos = Vector2(0, 2)
		game.advance(game.warden.windup)
		var before := game.hero.hp
		var view := Battle.new()
		var figure := Figure.new(true, game.enemies[0].kind, true)
		view.display(combat, [figure])
		check.call(figure.has_meta(&"shaft_dressed") and view.visible, "Tau der Pfahlwache")
		figure.free()
		view.free()
		check.call(combat.reprisals.size() == 1 and game.extra_attack, "Pfahlwache zieht ihre Spitze zurück")
		check.call(combat.reprisals[0].end == Vector2.ZERO, "Rückweg endet am Einstich")
		if evade:
			game.hero_pos.x = 1.2
		combat.advance(1.5)
		check.call((game.hero.hp == before) == evade and not game.extra_attack,
			"Nur auf der gekerbten Bahn trifft der Haken ein zweites Mal")


func _hook(check: Callable) -> void:
	var combat := _start(1)
	var game := combat.game
	var duel := combat.trial
	var view := Battle.new()
	check.call(game.warden.take_damage(999) == 0, "Schild schützt auch gegen Flächenschaden")
	combat.advance(0.1)
	view.display(combat, [])
	combat.advance(3.0)
	check.call(game.warden.take_damage(999) == 0 and duel.anchors.size() == 3,
		"Ein Fehlgriff kostet Zeit und keinen Pfosten")
	combat.advance(1.0)
	game.hero_pos = duel.goal
	combat.advance(3.0)
	check.call(game.warden.take_damage(999) == game.warden.max_hp / 2, "Schild fällt bis zur zweiten Phase")
	combat.advance(0.1)
	check.call(duel.order.size() == 2, "Zwei getrennte Kerben ab halber Lebenskraft")
	view.display(combat, [])
	for i in 2:
		game.hero_pos = duel.goal
		combat.advance(3.0)
		check.call((game.warden.take_damage(999) > 0) == (i == 1), "Beide Haken sind nötig")
	view.display(null, [])
	view.free()


func _cover(check: Callable) -> void:
	var view := Battle.new()
	for role in range(1, 8):
		var awake := _start(role, false)
		var foe := awake.game.enemies[0]
		foe.begin_attack(awake.game.hero_pos, awake.game.hero_pos, awake.game.room)
		view.display(awake, [])
		check.call(view._shown == 1 and view._areas[0].visible
			and is_equal_approx(view._areas[0]._material.get_shader_parameter("half_length"),
				foe.center.distance_to(foe.end) * 0.5), "Bodenbahn schon beim Ausholen von " + awake.name_of(0))
		foe.fighter.interrupt()
		view.display(awake, [])
		check.call(view._shown == 0, "Unterbrechung entfernt die erste Warnung")
	view.free()
	var game := _room()
	game.setup(["skeleton_axe"], Vector2.ZERO, [Vector2(-2, 0)])
	var combat := Combat.new(2, game)
	combat.side_used = true
	combat.setup([0], false)
	game.hero_pos = Vector2(-2, 3)
	game.advance(2.0)
	check.call(game.hero.hp == game.hero.max_hp, "Gedrehter Zuber fängt Hornpfeil ab")
	var direct := Combat.new(2, game)
	game.setup(["skeleton_axe"], Vector2.ZERO, [Vector2(2, 0)])
	direct.setup([0], false)
	game.hero_pos = Vector2(2, 3)
	game.advance(2.0)
	check.call(direct.cover.is_finite() and direct.cover != combat.cover and game.hero.hp == game.hero.max_hp,
		"Vor dem Seilzug deckt der Zuber die erste Schussbahn")
	for floor_no in [4, 9, 11, 13, 14, 15, 16, 23, 25, 28]:
		var kind := "mage" if floor_no == 11 else "skeleton_pike"
		game.setup([kind], Vector2.ZERO, [Vector2(-2, 1)])
		var walls := Combat.new(floor_no, game)
		walls.setup([0], false)
		game.hero_pos = Vector2(-2, 2.95)
		game.hero.hp = game.hero.max_hp
		var hp := game.hero.hp
		game.advance(2.0)
		check.call(walls.cover.is_finite() and game.hero.hp == hp, "Deckung auf Ebene %d" % floor_no)
	const Waves = preload("res://game/shaft_waves.gd")
	var first := Waves.new(20, 10).groups[0]
	check.call(first.elites.count(5) == 2 and 4 in first.elites, "Klopfer flankiert beide Lastträger")


func _play(check: Callable, level: int) -> void:
	# Normale Laufgeschwindigkeit der Eisenwacht, Startklinge und keine Zauber.
	var combat := _start(level)
	var game := combat.game
	game.hero.pace = 0.9
	var view := Battle.new()
	var last := Vector2.INF
	for step in 1800:
		if game.finished():
			break
		var goal := combat.trial.goal
		if goal.is_finite() and goal != last:
			check.call(game.move_to(goal), "Bodenzeichen für Level %d erreichbar" % level)
		elif not goal.is_finite() and not game.attacking:
			game.attack()
		if goal != last:
			view.display(combat, [])
		last = goal
		game.advance(0.05)
		combat.advance(0.05)
	check.call(game.warden.hp == 0 and game.hero.hp > 0, "Endkampf %d mit Laufwegen und Grundwaffe" % level)
	view.free()


func _scales(check: Callable) -> void:
	var combat := _start(2)
	var duel := combat.trial
	var view := Battle.new()
	combat.advance(0.1)
	var game := combat.game
	game.hero_pos = duel.center + Vector2.UP * 5.2
	combat.advance(3.0)
	check.call(game.hero.hp == game.hero.max_hp and game.warden.take_damage(100) == 0,
		"Außen bleibt ein sicherer Weg um den Zehntner")
	combat.advance(1.0)
	game.hero_pos = duel.goal
	combat.advance(3.0)
	check.call(game.warden.take_damage(60) == 60, "Die leere Schale hält den Stempel fest")
	combat.advance(0.1)
	check.call(duel.feint and duel.order[0] != duel.order[1] and duel.lanes.size() == 2,
		"Der zweite Abdruck bleibt trotz Finte markiert")
	view.display(combat, [])
	view.free()
	var guard := _start(2, false)
	guard.game.advance(1.1)
	check.call(guard.reprisals.size() == 1 and absf(guard.reprisals[0].start.y - 3.0) < 0.1,
		"Zweite Staubbahn verläuft quer zum Schaufelschlag")


func _cast(check: Callable) -> void:
	var combat := _start(3)
	var game := combat.game
	var duel := combat.trial
	combat.advance(0.1)
	check.call(duel.order == [0, 1], "Former schlägt zuerst links ein")
	for i in 2:
		game.hero_pos = duel.goal
		combat.advance(3.0)
	check.call(game.warden.take_damage(60) == 60, "Auch ohne Hahn bleibt Zeit zum Gegenschlag")
	combat.advance(0.1)
	check.call(duel.order == [1, 0], "Ziffern des zweiten Gusses sind umgekehrt")
	game.hero_pos = duel.tap
	combat.advance(3.0)
	check.call(game.hero.hp == game.hero.max_hp and game.warden.take_damage(60) == 60,
		"Wasserhahn wäscht den ersten Abdruck fort und gibt den Zapfen sofort frei")
	var guard := _start(3, false)
	guard.game.hero_pos = Vector2(0, 0.8)
	guard.game.advance(1.1)
	var view2 := Battle.new()
	view2.display(guard, [])
	view2.free()
	var lane := guard.reprisals[0]
	check.call(lane.start == guard.game.enemies[0].center and lane.end == guard.game.enemies[0].end,
		"Abdruck des Formknechts bleibt am selben Ort")


func _hammer_rooms(check: Callable) -> void:
	const Descent = preload("res://game/descent.gd")
	var run := Descent.new(1873, Descent.Inventory.new(), Descent.Skills.new(), Descent.Dungeon.VERSION, "", null, 4)
	run.depth = 1
	run.shaft_story.use(14, 7, 0)
	for room in [6, 8, 10]:
		run._enter(room, Descent.Dungeon.START, run.game.hero)
		check.call(run.shaft_combat.side_used == (room == 10), "Sandsack nur am Unterhammer")
	var guard := run.shaft_combat
	for i in 2:
		var foe := guard.roles.keys()[0] as Encounter.Enemy
		foe.center = foe.pos
		foe.end = foe.pos + Vector2.UP
		foe.struck.emit(foe)
		guard.advance(1.11)
		check.call(guard.muffled and guard.reprisals.size() == i, "Sandsack wirkt über alle Wellen genau einmal")
		if i == 0:
			run._wave += 1
			run.shaft_waves.mark(run._wave, run.game.room, run.game.hero_pos)
			run._setup_wave()
	var game := _room()
	game.setup(["lancer", "cantor", "gnome"], Vector2.ZERO, [Vector2.LEFT, Vector2.ZERO, Vector2.RIGHT])
	var choir := Combat.new(15, game)
	choir.setup([4, 0, 0], false)
	check.call(game.chant_target() == game.enemies[2], "Kantor schützt den Gnom in der Gruppe")
	game.enemies[1].fighter.hp = 0
	check.call(game.chant_target() == null, "Ohne Sänger erlischt der Schutz")


func _wedges(check: Callable) -> void:
	_hammer_rooms(check)
	var combat := _start(4)
	var duel := combat.trial
	combat.advance(0.1)
	combat.game.hero_pos = duel.post.move_toward(duel.center, -1.2)
	combat.advance(3.0)
	check.call(duel.secured == 1, "Auch hinter dem Pfeiler verstummt der Hammer")
	combat.game.hero_pos = duel.goal
	combat.advance(3.0)
	check.call(duel.secured == 2 and duel.lanes.size() == 2, "Gesang in zwei Richtungen")
	combat.game.hero_pos = duel.goal
	combat.advance(3.0)
	check.call(duel.secured == 3 and duel.lanes.is_empty(), "Letzter Keil bleibt im Ring frei")
	for first in 3:
		for direction: int in [1, -1]:
			var choice := _start(4)
			choice.advance(0.1)
			for i in 3:
				var chosen := posmod(first + direction * i, 3)
				choice.game.hero_pos = choice.trial.anchors[chosen]
				choice.advance(0.1)
				choice.advance(3.0)
				check.call(choice.trial.silent[i] == chosen, "Köpfe in jeder Reihenfolge sichern")
	for damped in [true, false]:
		var game := _room()
		var guard := Combat.new(14, game)
		guard.side_used = damped
		game.setup(["lancer"], Vector2.ZERO, [Vector2.ZERO])
		guard.setup([4], false)
		game.advance(1.1)
		check.call(guard.reprisals.size() == 2 and guard.reprisals[0].end == guard.reprisals[1].start,
			"Zweite Welle läuft von der Wand zurück")
		guard.advance(1.5)
		check.call(guard.reprisals.is_empty() == damped, "Sandsack dämpft genau einen Rücklauf")


func _supports(check: Callable) -> void:
	var combat := _start(5)
	var game := combat.game
	var view := Battle.new()
	var shadow := Figure.new(true, Combat.boss_kind(5), true)
	combat.advance(0.1)
	view.display(combat, [shadow])
	check.call(not shadow._hips.visible and game.enemies.size() == 1 and combat.name_of(0) == "Armabdruck",
		"Nur der Bodenschatten ist ein Gegner")
	for i in 2:
		game.hero_pos = combat.trial.goal
		combat.advance(3.0)
		game.hero_pos = combat.trial.goal
		combat.advance(3.0)
	check.call(combat.trial.secured == 2 and game.warden.take_damage(999) == 0,
		"Zwei Stützen reichen noch nicht")
	view.display(combat, [shadow])
	check.call(view._marks.slice(0, view._count).any(func(part: MeshInstance3D):
		return part.material_override.albedo_color.a < 1.0),
		"Die neue Stütze lässt die Figur auf ihrem Sockel sichtbar")
	shadow.free()
	view.free()
	var lane := combat.trial.lanes[0]
	game.hero_pos = combat.trial.goal
	combat.advance(3.0)
	var other := combat.trial.lanes[0]
	check.call(is_zero_approx(lane.start.direction_to(lane.end).dot(other.start.direction_to(other.end))),
		"Zweite Hand greift quer an")
	var restart := _start(5)
	check.call(restart.trial.secured == 0, "Neuer Kampf beginnt ohne gesetzte Stütze")
	var charge := _start(5, false)
	charge.game.advance(1.1)
	var before := charge.game.hero_pos
	charge.advance(1.3)
	check.call(charge.game.hero_pos != before and charge.game.room.walkable(charge.game.hero_pos),
		"Lastträger schiebt die zweite Reihe auf begehbaren Boden")


func _tiller(check: Callable) -> void:
	var combat := _start(6)
	var game := combat.game
	combat.advance(0.1)
	for link in 3:
		var duel := combat.trial
		check.call(duel.secured == link and duel.goal.x > duel.center.x, "Freie Lücke gegenüber Backbord")
		for i in 3:
			if duel.beat >= 3:
				break
			game.hero_pos = duel.goal
			combat.advance(3.0)
			if duel.beat == 2:
				check.call(link == 2 and duel.lanes[0].start.x == duel.lanes[0].end.x,
					"Gerader Stoß erst nach dem zweiten Glied")
		game.hero_pos = duel.goal
		combat.advance(3.0)
	check.call(game.warden.hp == 0 and combat.trial.secured == 3, "Drittes Glied sichert den Kiel")
	var guard := _start(6, false)
	guard.game.advance(1.1)
	var lane := guard.reprisals[0]
	check.call(lane.end.x > 0.9 and lane.start.y > lane.end.y and not lane.contains(Vector2.ZERO),
		"Dollenwache streicht nur über die äußere Planke zurück")


func _costumes(check: Callable) -> void:
	var view := Battle.new()
	for i in Combat.TYPES.size():
		var combat := _start(i + 1, false)
		var figure := Figure.new(true, Combat.elite_kind(i + 1), true)
		view.display(combat, [figure])
		check.call(view.visible and figure.has_meta(&"shaft_dressed"), combat.name_of(0) + " trägt sein Zeichen")
		figure.free()
	view.display(null, [])
	check.call(not view.visible, "Kein Kampfschmuck im Dorf")
	view.free()


func _coin(check: Callable) -> void:
	var group := _room()
	group.setup(["cantor", "skeleton_sword", "skeleton_sword"], Vector2.ZERO,
		[Vector2(-2, 0), Vector2(-2, 3.8), Vector2(1, 0)])
	var press := Combat.new(26, group)
	press.setup([0, 7, 7], false)
	check.call(not group.enemies[1].fighter.is_protected(), "Der Falzbock unterbricht den Gesang")
	group.enemies[1].pos = Vector2(-4, 0)
	check.call(group.chant_target() == group.enemies[1] and not group.enemies[2].fighter.is_protected(),
		"Ein Kantor schützt nur den einen Schaber im freien Spalt")
	var combat := _start(7)
	var game := combat.game
	var duel := combat.trial
	combat.advance(0.1)
	var previous := Vector2.ZERO
	for i in 4:
		check.call(duel.steps().size() == 3, "Loch und beide Deckungen sind anklickbar")
		check.call(is_zero_approx(previous.dot(duel.axis)) and duel.lanes[0].inner > 0.94,
			"Loch hält frei und Boot dreht sich um ein Viertel")
		previous = duel.axis
		game.hero_pos = duel.post.move_toward(duel.center, -1.2) if i % 2 else duel.goal
		combat.advance(3.0)
		game.hero_pos = duel.goal
		combat.advance(3.0)
		check.call(duel.secured == i + 1 and game.hero.hp == game.hero.max_hp,
			"Sockel und Loch schützen vor dem Abdruck")
	check.call(game.warden.take_damage(15) == 15, "Vierter Bogen gibt den Zöllner frei")
	var guard := _start(7, false)
	guard.game.advance(1.1)
	var lane := guard.reprisals[0]
	check.call(lane.start == guard.game.enemies[0].end and lane.start.y == lane.end.y,
		"Schaber dreht die Klinge am Ende der Kreidelinie")


func _thread(check: Callable) -> void:
	var team := _room()
	team.setup(["vampire", "lancer", "skeleton_pike"], Vector2.ZERO, [Vector2.LEFT, Vector2.UP, Vector2.RIGHT])
	var pair := Combat.new(29, team)
	pair.setup([8, 0, 0], false)
	check.call(pair.threads[team.enemies[0]] == team.enemies[2], "Speerwache zuerst an der Richterstiege")
	team.setup(["vampire", "vampire", "skeleton_pike", "lancer", "stalker"], Vector2.ZERO,
		[Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.ONE])
	var line := Combat.new(31, team)
	line.setup([8, 8, 0, 0, 0], false)
	team.enemies[2].fighter.take_damage(999)
	line.advance(0.1)
	check.call(line.threads.get(team.enemies[0]) == team.enemies[4], "Zwei Bürgen reichen die Bindung weiter")
	team.hero_pos = line.pin(team.enemies[0])
	line.advance(0.1)
	check.call(not line.threads.has(team.enemies[0]), "Absichtlich getrennter Faden bleibt durchtrennt")
	for first in 2:
		var combat := _start(8)
		var game := combat.game
		var duel := combat.trial
		combat.advance(0.1)
		check.call(duel.steps().size() == 2, "Beide freien Türflügel lassen sich anwählen")
		game.hero_pos = duel.anchors[first]
		combat.advance(3.0)
		check.call(duel.goal == duel.anchors[1 - first] and duel.lanes.size() == 2,
			"Zweiter Faden führt zur anderen Tür")
		game.hero_pos = duel.center
		combat.advance(2.4)
		check.call(duel.lanes.size() == 1 and game.hero.hp == game.hero.max_hp,
			"Versetzte Kreise lassen die Mitte frei")
		game.hero_pos = duel.goal
		combat.advance(1.0)
		check.call(duel.secured == 2 and game.warden.take_damage(15) == 15,
			"Erst ohne fremden Puls ist der Käufer angreifbar")
	var game := _room()
	game.setup(["vampire", "skeleton_pike"], Vector2.ZERO, [Vector2(-2, -2), Vector2(2, -2)])
	var combat := Combat.new(29, game)
	combat.setup([8, 0], false)
	var before := game.warden.hp
	game.enemies[1].fighter.take_damage(1)
	check.call(game.warden.hp > before and combat.threads.size() == 1, "Verbündeter nährt den Bürgen")
	game.hero_pos = combat.pin(game.enemies[0])
	combat.advance(0.1)
	check.call(combat.threads.is_empty(), "Pfosten trennt die Bindung")
	game.setup(["vampire", "vampire", "skeleton_pike", "lancer"], Vector2.ZERO,
		[Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN])
	combat.setup([8, 8, 0, 0], false)
	check.call(combat.threads.size() == 2 and combat.threads[game.enemies[0]] != combat.threads[game.enemies[1]],
		"Zwei Bürgen greifen nach verschiedenen Wachen")
	game.enemies[2].fighter.take_damage(1)
	game.enemies[3].fighter.take_damage(1)
	check.call(game.warden.hp == before + 6 and game.enemies[1].fighter.hp == before + 6,
		"Jede Wache nährt nur ihren eigenen Bürgen")
	game.setup(["vampire", "skeleton_pike"], Vector2.ZERO, [Vector2(-2, -2), Vector2(2, -2)])
	combat.setup([8, 0], false)
	game.warden.take_damage(1)
	check.call(combat.threads.is_empty(), "Direkter Treffer löst den Griff")


func _gestures(check: Callable) -> void:
	for level in [8, 9]:
		var combat := _start(level)
		combat.advance(0.1)
		combat.advance(combat.trial.duration * 0.5)
		var actor := Figure.new(true, Combat.boss_kind(level))
		actor.pose(0.0, false, -1.0, -1.0, false)
		var battle := Battle.new()
		battle.display(combat, [actor])
		var torso := actor.transform * actor._hips.transform * actor._chest.transform
		if level == 8:
			var face := torso * actor._head.transform * Vector3(0, 0.152, -0.104)
			check.call(face.distance_to(Vector3(0, 0.69, 0.91)) < 0.1, "Käufer taucht das Gesicht in den Trog")
		else:
			var spear := torso * actor._weapon_arm.transform * actor._weapon.transform
			var gauge := Vector3(0, 1.43 if combat.trial.flood else 0.37, -1.27)
			var point := Geometry3D.get_closest_point_to_segment(gauge, spear.origin, spear * (Vector3.FORWARD * 2.2))
			check.call(point.distance_to(gauge) < 0.05, "Lanze berührt den Pegelring")
		battle.free()
		actor.free()


func _tide(check: Callable) -> void:
	_gestures(check)
	var post := _room()
	post.setup(["lancer", "lancer"], Vector2.ZERO, [Vector2(-2, 0), Vector2(4, 3)])
	post.hero_pos = Vector2(-2, 3)
	var crossing := Combat.new(34, post)
	crossing.setup([4, 9], false)
	post.advance(1.1)
	crossing.advance(1.15)
	crossing.advance(1.15)
	check.call(crossing.cover.is_finite() and post.hero.hp == post.hero.max_hp,
		"Kalksockel hält Klopfer und dessen Rücklauf auf")
	const Waves = preload("res://game/shaft_waves.gd")
	var group := Waves.new(35, 10).groups[0]
	check.call(6 in group.elites and 7 in group.elites and 9 in group.elites,
		"Schaber markiert den Tritt neben der Dollenwache")
	var combat := _start(9)
	var game := combat.game
	var duel := combat.trial
	combat.advance(0.1)
	for i in 2:
		check.call(duel.flood and duel.goal == duel.anchors[0], "Flut treibt auf die erste Insel")
		game.hero_pos = duel.goal
		combat.advance(3.0)
		if i == 1:
			check.call(duel.flood and duel.goal == duel.anchors[1] and duel.lanes[0].contains(game.hero_pos),
				"Zweite Pike zwingt zum Wechsel")
			game.hero_pos = duel.goal
			combat.advance(3.0)
		check.call(not duel.flood and duel.goal == duel.anchors[3 - i], "Ebbe gibt gegenüberliegenden Riegel frei")
		game.hero_pos = duel.goal
		combat.advance(3.0)
	check.call(duel.secured == 2 and game.warden.take_damage(30) == 30, "Zwei Riegel fangen den Rückstrom ab")
	var guard := _start(9, false)
	guard.game.advance(1.1)
	var lane := guard.reprisals[0]
	check.call(lane.start.x != 0 and lane.start.y > lane.end.y and lane.contains(guard.stone),
		"Rückstrom seitlich zum ersten Stoß")
	guard.game.hero_pos = guard.stone
	var before := guard.game.hero.hp
	guard.advance(1.5)
	check.call(guard.game.hero.hp == before, "Stein hält die zweite Bahn ab")


func _vanguard(check: Callable) -> void:
	const Descent = preload("res://game/descent.gd")
	const Waves = Descent.ShaftWaves
	for room in [0, 2, 4, 6, 8, 10]:
		for floor_no in range(37, 41):
			var group := Waves.new(floor_no, room).groups[0]
			var roles: Array = group.elites
			check.call(10 in roles, "Immer ein Nachgänger in der ersten Welle")
			match floor_no:
				37: check.call(roles[0] == 1, "Pfahlwache eröffnet den Haken")
				38:
					var bound := _room()
					var waves := Waves.new(38, room)
					waves.mark(0, bound.room, bound.hero_pos)
					bound.setup(group.kinds, Vector2.ZERO, waves.arrivals)
					var thread := Combat.new(38, bound)
					thread.setup(roles, false)
					var partner := thread.threads.get(bound.enemies[roles.find(8)]) as Encounter.Enemy
					check.call(partner != null and thread.roles.get(partner) == 10, "Faden führt zum Nachgänger")
				39: check.call(4 in roles and 9 in roles, "Klopfer und Sielwache in derselben Welle")
				40:
					var section := floori(room / 4.0)
					var pair := [8, 1, 9]
					check.call(pair[section] in roles and pair[(section + 1) % 3] in roles,
						"Faden, Haken, Rückstrom in wechselnden Paaren")
	var run := Descent.new(1873, Descent.Inventory.new(), Descent.Skills.new(), Descent.Dungeon.VERSION, "", null, 10)
	var game := run.game
	var combat := run.shaft_combat
	game.hero_pos = Vector2(0, 3)
	game.setup(["skeleton_sword", "lancer"], Vector2.ZERO, [Vector2(3, -1), Vector2.ZERO])
	combat.setup([10, 0], false)
	run._combat_step(0.85)
	check.call(combat.echo != null and is_equal_approx(combat.remaining, 1.0),
		"Die Doppelkontur erhält eine volle Sekunde ab dem Treffer")
	for role in [1, 4, 9]:
		game.setup(["skeleton_sword", Combat.elite_kind(role)], Vector2.ZERO, [Vector2(3, -1), Vector2.ZERO])
		game.hero_pos = Vector2(0, 3)
		game.hero.hp = game.hero.max_hp
		combat.setup([10, role], false)
		run._combat_step(1.1)
		check.call(not combat.reprisals.is_empty() and not combat.echo, "Keine Kopie vor dem Rücklauf")
		if combat.reprisals.is_empty():
			continue
		var last := combat.reprisals.back() as Combat.Lane
		for i in combat.reprisals.size():
			run._combat_step(1.35)
		check.call(combat.echo == last, "Nur der letzte Rücklauf wird kopiert")
		if role == 9:
			game.hero_pos = combat.stone
			var hp := game.hero.hp
			run._combat_step(1.0)
			check.call(game.hero.hp == hp, "Der Hochstein schützt auch vor dem kopierten Rückstrom")


func _handover(check: Callable) -> void:
	_vanguard(check)
	var game := _room()
	game.setup(["skeleton_sword", "lancer"], Vector2.ZERO, [Vector2(3, -1), Vector2.ZERO])
	var combat := Combat.new(37, game)
	combat.setup([10, 0], false)
	game.advance(1.0)
	check.call(combat.echo != null and combat.echo.end == game.enemies[1].end,
		"Nachgänger übernimmt nur die letzte gezeigte Angriffsbahn")
	var before := game.hero.hp
	game.enemies[1].pos = Vector2(-1, -3)
	combat.advance(0.99)
	check.call(game.hero.hp == before and combat.echo.start == Vector2.ZERO, "Doppellinie bleibt eine Sekunde stehen")
	combat.advance(0.01)
	check.call(game.hero.hp < before and combat.echo == null, "Nachgänger trifft am alten Ort")
	game.setup(["skeleton_sword", "lancer"], Vector2.ZERO, [Vector2(3, -1), Vector2.ZERO])
	combat.setup([10, 0], false)
	game.advance(1.0)
	game.warden.take_damage(1)
	check.call(combat.echo == null and not game.extra_attack, "Treffer unterbricht Nachgänger")
	var final := _start(10)
	var duel := final.trial
	final.advance(0.1)
	var view := Battle.new()
	view.display(final, [])
	for i in duel.anchors.size():
		var shadow := view._workers[i]
		var torso := shadow.transform * shadow._hips.transform * shadow._chest.transform
		for fist in shadow._fists:
			var hand := torso * fist.position
			check.call(Vector2(hand.x, hand.z).distance_to(duel.anchors[i]) <= 0.26 and absf(hand.y - 0.88) < 0.31,
				"Beide Hände des Schattens liegen am Griff %d" % (i + 1))
	view.free()
	for handle in 4:
		final.game.hero_pos = duel.goal
		final.advance(3.2)
		if handle == 3:
			for previous in [2, 3]:
				check.call(duel.pattern() == previous and duel.beat > 1, "Wiederholung folgt dem letzten Paar")
				final.game.hero_pos = duel.goal
				final.advance(3.2)
		check.call(duel.goal == duel.anchors[handle], "Genau ein Griff ist geöffnet")
		final.game.hero_pos = duel.center
		final.advance(6.0)
		check.call(duel.goal == duel.anchors[handle], "Früher Schritt lässt den Griff erreichbar")
		final.game.hero_pos = duel.goal
		final.advance(0.1)
	final.advance(10.0)
	check.call(duel.secured == 4 and final.game.warden.hp == 0, "Kein fünfter Griff")
