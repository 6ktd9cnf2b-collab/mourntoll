extends RefCounted

static var _mesh: ArrayMesh


# Drei gegeneinander versetzte Bruchkanten bilden ein geschlossenes,
# asymmetrisches Netz. Alle Vorkommen teilen sich seine Geometrie.
static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var previous := PackedVector3Array()
	for band in 3:
		var ring := PackedVector3Array()
		for i in 9:
			var angle := (i + 0.3 * band + rng.randf_range(-0.2, 0.2)) * TAU / 9
			var radius := rng.randf_range(0.415, 0.5) if band == 1 else rng.randf_range(0.24, 0.44)
			var y := (band - 1) * 0.367 + rng.randf_range(-0.108, 0.108)
			ring.append(Vector3(cos(angle) * radius, y, sin(angle) * radius))
		for i in 9:
			var j := (i + 1) % 9
			if band != 1:
				_face(surface, ring[i], ring[j], Vector3.UP * ((band - 1) * 0.5))
			if band != 0:
				_face(surface, previous[i], previous[j], ring[i])
				_face(surface, ring[i], previous[j], ring[j])
		previous = ring
	surface.generate_normals()
	_mesh = surface.commit()
	return _mesh


static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var clockwise := (c - a).cross(b - a).dot(a) > 0
	surface.add_vertex(a)
	surface.add_vertex(b if clockwise else c)
	surface.add_vertex(c if clockwise else b)


static func cut(rng: RandomNumberGenerator, span: Vector3) -> Basis:
	# Auch schräg liegende Brocken bleiben innerhalb der vorgegebenen Maße.
	var turn := Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25),
		rng.randf_range(-PI, PI), rng.randf_range(-0.27, 0.27)))
	var extent := turn.x.abs() + turn.y.abs() + turn.z.abs()
	return Basis.from_scale(span / extent) * turn
