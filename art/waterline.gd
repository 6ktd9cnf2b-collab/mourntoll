extends RefCounted

const Architecture = preload("res://art/architecture.gd")
const Room = preload("res://game/room.gd")
static var _ice: ArrayMesh


static func scatter(water: MeshInstance3D, room: Room, frost: bool, value: int) -> void:
	var parts := layout(room, value)
	if frost and not _ice:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_floe(surface)
		_ice = surface.commit()
	var mesh: Mesh = _ice if frost else preload("res://art/models.gd").mesh(preload("res://art/flora.glb"), "Lily")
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


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		top: Color, base: Color) -> void:
	surface.set_color(top.srgb_to_linear())
	surface.add_vertex(a)
	surface.set_color(base.srgb_to_linear())
	surface.add_vertex(b)
	surface.add_vertex(c)


static func _floe(surface: SurfaceTool) -> void:
	# Dunkle Bruchkante, heller schräger Rand und eine unebene Schneedecke.
	var edge := [Vector3(-0.47, 0.10, 0.24), Vector3(-0.29, 0.14, 0.41),
		Vector3(0.32, 0.08, 0.29), Vector3(0.46, 0.09, 0.05),
		Vector3(0.31, 0.14, -0.37), Vector3(-0.15, 0.11, -0.26), Vector3(-0.34, 0.1, -0.16)]
	for i in edge.size():
		var a: Vector3 = edge[i]
		var b: Vector3 = edge[(i + 1) % edge.size()]
		var p := a * 1.07 + Vector3.DOWN * 0.21
		var q := b * 1.07 + Vector3.DOWN * 0.21
		var snow := Color("9ab7eb").darkened((i % 3) * 0.07)
		_triangle(surface, Vector3.UP * 0.125, a, b, Color("50719c"), snow)
		_triangle(surface, p, a, b, Color("102452"), Color("529abb"))
		_triangle(surface, b, q, p, Color("529abb"), Color("102452"))
