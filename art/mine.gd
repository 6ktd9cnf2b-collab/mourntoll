extends RefCounted

const MINING = preload("res://art/mining.glb")
const Outcrop = preload("res://art/outcrop.gd")


# Am Gleisbett liegt grober Bruch, darunter Splitter an den Abbaukanten.
static func rubble(parts, rng: RandomNumberGenerator, rect: Rect2) -> void:
	var columns := ceili(rect.size.x / 0.38)
	var rows := ceili(rect.size.y / 0.38)
	for x in columns:
		for z in rows:
			var p := rect.position + rect.size * Vector2((x + 0.5) / columns, (z + 0.5) / rows)
			var size := Vector3(0.87, rng.randf_range(0.29, 0.49), 0.87)
			var at := Vector3(p.x, 0.183, p.y)
			var color := Color("72634f").darkened(rng.randf_range(0.05, 0.44))
			parts.add(Transform3D(Outcrop.cut(rng, size), at), color)
			if x > 0 and z > 0 and x < columns - 1 and z < rows - 1:
				continue
			for i in 5:
				var r := rng.randf_range(0.082, 0.37)
				var delta := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.15, 0.38)
				var offset := Vector3(delta.x, -0.14, delta.y)
				var chip := Outcrop.cut(rng, Vector3(r, r * 0.82, r))
				parts.add(Transform3D(chip, at + offset), color.lightened(rng.randf() * 0.23))


# Die Lore steht mit den Schwellen auf dem 34 cm hohen Hindernissockel.
static func cart(f, base: Vector3, size: Vector2) -> void:
	f._model(MINING, "Cart", base)
	f._model(MINING, "Pickaxe", base)
	var lamp := Basis.from_scale(Vector3(1.5 / size.x, 1, 1.5 / size.y))
	f._model(MINING, "PitLamp", base + Vector3(0.407, 1.21, 0.553), lamp)
	# Die Gruppe streckt Wagen und Radstand, die Räder behalten ihren Durchmesser.
	var round_wheel := Basis.from_scale(Vector3(1.5 / size.x, 1, 1))
	for side: int in [-1, 1]:
		var outward := Basis(Vector3.UP, PI if side < 0 else 0.0)
		for axle: int in [-1, 1]:
			var center := base + Vector3(axle * 0.354, 0.73, side * 0.5)
			f._model(MINING, "Wheel", center, round_wheel * outward)
