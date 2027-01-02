extends Node3D

const Hunt = preload("res://game/hunt.gd")
const Figure = preload("res://art/figure.gd")

var sentries: Dictionary[int, Figure] = {}


func build(hunt: Hunt) -> void:
	for i in hunt.packs.size():
		var pack := hunt.packs[i]
		if pack.role != "line" or not hunt.asleep(i):
			continue
		var sentry := Figure.new(true, pack.kinds[0], true)
		add_child(sentry)
		sentry.position = Vector3(pack.at.x, hunt.room.hall.floor_height(pack.at), pack.at.y)
		sentry.rotation.y = (hunt.room.reach.seed_value + i) * 0.53
		sentries[i] = sentry


func sync(run, _delta: float) -> void:
	for i in sentries:
		sentries[i].visible = run.hunt.asleep(i)


func select(scene, cursor: Vector2) -> bool:
	var hunt: Hunt = scene.descent.hunt
	for i in sentries:
		var sentry := sentries[i]
		if not sentry.visible:
			continue
		var feet: Vector2 = scene.camera.unproject_position(sentry.position)
		var head: Vector2 = scene.camera.unproject_position(sentry.position + Vector3.UP * sentry.height)
		if cursor.distance_to(Geometry2D.get_closest_point_to_segment(cursor, head, feet)) > maxf(8, feet.distance_to(head) * 0.35):
			continue
		var p: Vector2 = hunt.packs[i].at
		if scene.game.hero_pos.distance_to(p) <= 21 and hunt.room.clear(scene.game.hero_pos, p):
			hunt.wake(i)
			hunt.advance(scene.descent, 0)
			for k in scene.game.enemies.size():
				if scene.game.enemies[k].pack == i and scene.game.enemies[k].fighter.hp:
					scene.descent.attack(k)
					return true
		return scene.descent.move_to(p)
	return false
