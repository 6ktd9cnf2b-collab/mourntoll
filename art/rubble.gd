extends RefCounted

const Room = preload("res://game/room.gd")
const STONE := [Color("98846a"), Color("94a9a7"), Color("884931")]


# Fächer aus abgeplatzten Scherben statt gleichmäßig verteilter Kiesel.
# Die hohen Stücke liegen in der Mauer, auf dem Weg bleibt nur flacher Bruch.
static func scatter(f, room: Room, rng: RandomNumberGenerator) -> void:
	for block in room.obstacles():
		var count := 4 if block in room.pillars or block in room.walls else 1
		for i in count:
			var normal := Vector2.from_angle(rng.randf() * TAU)
			var edge := normal / maxf(absf(normal.x), absf(normal.y))
			var at := block.get_center() + edge * block.size * 0.5
			_fan(f, at, normal, rng)
	for i in ceili(room.bounds.get_area() / 49.0):
		var point := room.bounds.position + room.bounds.size * Vector2(rng.randf(), rng.randf())
		_fan(f, point, Vector2.from_angle(rng.randf() * TAU), rng)
	for wall in 2:
		var across := Vector2.RIGHT if wall == 0 else Vector2.DOWN
		var inward := Vector2.DOWN if wall == 0 else Vector2.RIGHT
		var start := room.bounds.position
		var length := across.dot(room.bounds.size)
		var count := floori(length / 1.65)
		for i in count:
			var x := (i + rng.randf_range(0.27, 0.73)) * length / count
			if absf(x - length * 0.5) > 1.65:
				_fan(f, start + across * x, inward, rng)


static func _fan(f, origin: Vector2, axis: Vector2, rng: RandomNumberGenerator) -> void:
	var base: Color = STONE[f._depth]
	var size := rng.randf_range(0.21, 0.46)
	for i in rng.randi_range(14, 33):
		var reach := rng.randf()
		var p := origin + axis.rotated(rng.randf_range(-1.25, 1.25)) * (0.35 + reach * reach * 1.81)
		var width := size * (1.0 - 0.65 * reach) * rng.randf_range(0.23, 1.32)
		if not f._area.grow(-width * 0.57).has_point(p) or f.floor_height(p) > 0.0:
			continue
		var frame := Basis(Vector3.UP, rng.randf() * TAU)
		var color := base.lerp(Color("efdfc3"), rng.randf_range(0.0, 0.75)).darkened(rng.randf() * 0.39)
		var scale := Vector3(width, 0.021, width * rng.randf_range(0.42, 1.4))
		var at := Vector3(p.x, 0.008, p.y)
		if f._depth == f.SALT and i % 6 == 0:
			f._model(f.Mine.MINING, "Splinter", at, frame * Basis.from_scale(Vector3(width * 3, 1, 1)))
		else:
			f._model(f.HALLS, "Rubble", at, frame * Basis.from_scale(scale), color.linear_to_srgb())
