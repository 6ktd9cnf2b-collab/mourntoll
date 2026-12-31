extends RefCounted

const Architecture = preload("res://art/architecture.gd")
const Room = preload("res://game/room.gd")
const Models = preload("res://art/models.gd")


static func scatter(water: MeshInstance3D, room: Room, frost: bool, value: int) -> void:
	var parts := layout(room, value)
	var mesh := (Models.mesh(preload("res://art/coast.glb"), "Floe") if frost
		else Models.mesh(preload("res://art/flora.glb"), "Lily"))
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/waterline.gdshader")
	var group := parts.build(water, mesh, material)
	group.name = "Floes" if frost else "Lilies"
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func layout(room: Room, value: int) -> Architecture.Parts:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	var parts := Architecture.Parts.new()
	for gap in room.hall.gaps:
		# Abstand zur Böschung auch in den schmalen Rinnen halten.
		var pool := gap.grow(-0.49)
		for i in ceili(gap.get_area() * 0.18):
			var at := pool.position + pool.size * Vector2(rng.randf(), rng.randf())
			_add(parts, rng, at, rng.randf_range(0.39, 0.79), 1.0)
	var half := room.bounds.end
	for axis in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var side: Vector2 = axis.orthogonal()
		for i in 26:
			var along: float = half.dot(side.abs()) * rng.randf_range(-1.3, 1.3)
			if absf(along) < 2.8 and Vector2i(axis) in room.doors:
				continue
			var distance := rng.randf_range(1.65, 8.7)
			var pos: Vector2 = axis * (half + Vector2.ONE * distance) + side * along
			var size := rng.randf_range(0.53, 1.54)
			_add(parts, rng, pos, size, 1.0 - 0.67 * smoothstep(1.0, 9.0, distance))
	return parts


static func _add(parts: Architecture.Parts, rng: RandomNumberGenerator, point: Vector2,
		size: float, light: float) -> void:
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var stretch := Vector3(size, 0.72 + size * 0.28, size * rng.randf_range(0.69, 1.17))
	var tint := Color.WHITE.lerp(Color("92c4b8"), rng.randf()) * light
	parts.add(Transform3D(turn * Basis.from_scale(stretch), Vector3(point.x, 0.0, point.y)), tint)
