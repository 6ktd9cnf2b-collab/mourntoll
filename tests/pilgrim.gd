extends RefCounted

const Descent = preload("res://game/descent.gd")
const Fighter = preload("res://game/fighter.gd")
const Enemy = preload("res://game/enemy.gd")
const STEP := 1.0 / 60


# Nur die zwei normalen Mausklick-Aktionen einsetzen. Keine Fähigkeiten oder Ausrüstung nötig.
static func fight(run: Descent, rear_first := false) -> bool:
	var game := run.game
	for tick in 60 * 120:
		run.advance(STEP)
		if not run.guarded() or run.finished():
			return not run.guarded() and game.hero.hp > 0
		if game.warden.hp == 0:
			continue
		if game.squad:
			var choice: Variant = group_action(run, rear_first)
			if choice is Vector2:
				run.move_to(choice)
			elif choice is int:
				run.attack(choice)
			continue
		var danger: Enemy
		for foe in game.enemies:
			if foe.fighter.phase == Fighter.Phase.WINDUP:
				danger = foe
		if danger and danger.fighter.progress() > 0.35 and danger.contains(game.hero_pos):
			if game.attacking or game.route.is_empty():
				_evade(run, danger)
		elif not danger and not game.attacking and game.route.is_empty():
			var best := INF
			var index := 0
			for i in game.enemies.size():
				var foe := game.enemies[i]
				var distance := foe.pos.distance_to(game.hero_pos)
				if foe.fighter.hp > 0 and distance < best:
					best = distance
					index = i
			run.attack(index)
	return false


static func group_action(run: Descent, rear_first: bool) -> Variant:
	var game := run.game
	var danger: Array[Enemy] = []
	var target := -1
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if foe.fighter.hp > 0 and (target < 0 or rear_first):
			target = i
		if foe.fighter.phase == Fighter.Phase.WINDUP:
			danger.append(foe)
	if target < 0 or (not game.attacking and not game.route.is_empty()):
		return null
	if danger.is_empty():
		return target if not game.attacking or game.target_index != target else null
	for foe in danger:
		if foe.fighter.progress() <= 0.3 or not foe.contains(game.hero_pos):
			continue
		# Aus beiden Bahnen heraus und möglichst nahe ans nächste Ziel.
		var axis := game.hero_pos.direction_to(game.enemies[target].pos)
		if axis == Vector2.ZERO:
			axis = Vector2.RIGHT
		for i in 16:
			var angle := ceili(i * 0.5) * TAU / 16 * (1 if i % 2 else -1)
			var point := game.hero_pos + axis.rotated(angle) * 1.8
			if game.room.can_step(game.hero_pos, point) and not danger.any(func(e): return e.contains(point)):
				return point
	return null


static func _evade(run: Descent, danger: Enemy) -> void:
	var game := run.game
	for i in 16:
		var point := game.hero_pos + Vector2.RIGHT.rotated(TAU * i / 16) * 1.75
		if not danger.contains(point) and game.room.clear(game.hero_pos, point) and run.move_to(point):
			return


static func visit(run: Descent, destination: int) -> bool:
	if not run.travel(destination):
		return false
	var previous := run.game
	# Nach einem langen Ausweichkampf kann der Weg quer durch beide
	# Seitenschiffe führen. Berechne die Frist aus dem geplanten Laufweg.
	var at := previous.hero_pos
	var length := 0.0
	for point in previous.route:
		length += at.distance_to(point)
		at = point
	var steps := ceili(length / (previous.HERO_SPEED * previous.hero.pace * STEP))
	for tick in maxi(600, steps + 60):
		run.advance(STEP)
		if run.game != previous or run.returned:
			return true
	return false
