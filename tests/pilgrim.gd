extends RefCounted

const Descent = preload("res://game/descent.gd")
const Fighter = preload("res://game/fighter.gd")
const Enemy = preload("res://game/enemy.gd")
const STEP := 1.0 / 60


# Nur die zwei normalen Mausklick-Aktionen einsetzen. Keine Fähigkeiten oder Ausrüstung nötig.
static func fight(run: Descent) -> bool:
	var game := run.game
	for tick in 60 * 120:
		run.advance(STEP)
		if not run.guarded() or run.finished():
			return not run.guarded() and game.hero.hp > 0
		if game.warden.hp == 0:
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
	for tick in 420:
		run.advance(STEP)
		if run.game != previous or run.returned:
			return true
	return false
