extends "res://art/village_parts.gd"

const Ruins = preload("res://art/ruins.gd")
const Trees = preload("res://art/blackthorn.gd")
const FORGE = preload("res://art/forge.glb")
const SQUARE = preload("res://art/square.glb")

# Beim erneuten Öffnen des Dorfs bleibt die Form des Wegs gleich.
static var _terrain: ArrayMesh
static var _opening: Vector2
var soil := Ashlar.material(preload("res://art/november.gdshader"))


func build(stairs: Vector3) -> void:
	name = "November"
	rotation.y = PI / 4
	var entry := Vector2(stairs.x, stairs.z)
	_earth(entry)
	var church := Ruins.new("Church")
	church.church()
	church.finish()
	add_child(church)
	var shaft := Ruins.new("Stairwell")
	shaft.stairs(entry)
	shaft.finish()
	add_child(shaft)
	var huts := Ruins.new("Huts")
	huts.cottage(Vector2(-9.45, 0.6), 0.39, 4.12, 3.74, 0.37, true)
	huts.cottage(Vector2(10.49, -0.57), -0.46, 4.64, 3.74, 0.44)
	huts.cottage(Vector2(-9.1, -7.09), 0.14, 5.57, 4.1, 0.52)
	huts.cottage(Vector2(-4.91, -8.76), -0.33, 3.62, 3.84, 0.81)
	huts.cottage(Vector2(12.07, -6.03), -0.24, 4.5, 3.83, 0.68)
	huts.cottage(Vector2(-15.27, -2.72), 0.25, 4.9, 3.82, 0.59)
	huts.finish()
	add_child(huts)
	var walls := Ruins.new("Boundary")
	walls.outskirts()
	walls.finish()
	add_child(walls)
	_trades()
	_debris(entry)
	_finish()


# Die Spurbreite und die Einsenkung gelten für Gelände, Schuhe und Streugut.
static func _rut(x: float, z: float) -> float:
	var fork := 1.0 - smoothstep(-2.7, 4.0, z)
	var center := 0.35 + sin(z * 0.81 - 1.4) * 0.53
	return absf(absf(absf(x - center) - 5.55 * fork) - 0.68)


static func elevation(x: float, z: float) -> float:
	var depression := 1.0 - smoothstep(0.0, 0.32, _rut(x, z))
	return -0.006 - 0.052 * depression + 0.008 * sin(x * 3.1 + z) * cos(z * 2.4)


func _earth(entry: Vector2) -> void:
	if not _terrain or entry != _opening:
		_terrain = _soil_mesh(entry)
		_opening = entry
	var field := MeshInstance3D.new()
	field.name = "Mud"
	field.mesh = _terrain
	field.material_override = soil
	add_child(field)


static func _soil_mesh(entry: Vector2) -> ArrayMesh:
	# Vier unterteilte Bodenstücke lassen die Treppe bis unter den Dorfgrund offen.
	var corner := entry - Vector2(0.82, 1.77)
	var end := entry + Vector2(0.82, 1.34)
	var mesh := ArrayMesh.new()
	for area: Rect2 in [Rect2(-26, -28, 52, corner.y + 28), Rect2(-26, end.y, 52, 16 - end.y),
			Rect2(-26, corner.y, corner.x + 26, end.y - corner.y), Rect2(end.x, corner.y, 26 - end.x, end.y - corner.y)]:
		var piece := PlaneMesh.new()
		piece.size = area.size
		piece.subdivide_width = ceili(area.size.x * 7)
		piece.subdivide_depth = ceili(area.size.y * 7)
		var center := area.get_center()
		var arrays := piece.get_mesh_arrays()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for i in vertices.size():
			var v := vertices[i] + Vector3(center.x, 0, center.y)
			v.y = elevation(v.x, v.z)
			vertices[i] = v
			uv[i].x = _rut(v.x, v.z)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uv
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _trades() -> void:
	var stove := Vector3(-9.17, 0, -0.04)
	var turn := Basis(Vector3.UP, 0.41)
	Models.place(self, FORGE, "Hearth", stove, turn, _joinery)
	var coals := Models.place(self, FORGE, "Coals", stove, turn, _joinery)
	coals.set_instance_shader_parameter("coals", true)
	Models.place(self, FORGE, "Anvil", Vector3(-7.31, 0, 1.68), turn)
	Models.place(self, FORGE, "ToolRack", Vector3(-10.68, 0, 1.92), turn)
	_joinery.set_shader_parameter("worn", true)
	Models.place(self, SQUARE, "Market", Vector3(10.07, 0, -0.18), Basis(Vector3.UP, -0.46), _joinery)
	_contact(Vector3(-7.31, 0, 1.68), 1.8, 1.2)
	_contact(Vector3(9.54, 0, 1.35), 6.3, 3.75)
	_light(stove + Vector3(0.21, 0.97, 0.73), Color("ff9c58"), 1.5, 2.77)
	_halo(stove + Vector3(0.35, 0.82, 0.69), 1.47, Color("f48039"), 0.27)


func _debris(entry: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	for i in 18:
		var x := rng.randf_range(-18, 18)
		var z := rng.randf_range(-21, -12)
		Trees.plant(self, Vector3(x, 0, z), rng.randf_range(4.1, 7.7), x)
	for side: int in [-1, 1]:
		for i in 5:
			var at := Vector3(side * rng.randf_range(12.7, 15.8), 0, -9.1 + 4.17 * i)
			Trees.plant(self, at, rng.randf_range(5.1, 8.86), at.z)
	for i in 1980:
		var at := Vector3(rng.randf_range(-15, 15), 0, rng.randf_range(-12, 12))
		at.y = elevation(at.x, at.z)
		var turn := Basis(Vector3.UP, rng.randf_range(0, TAU))
		var road := absf(at.x) < 6.71 and at.z > -3.64 and at.z < 8.4
		if absf(at.x - entry.x) < 1.42 and absf(at.z - entry.y) < 2.13:
			continue
		if not road and i % 4 == 0:
			_contact(at, 1.14, 0.86)
		var size := rng.randf_range(0.075, 0.45) * (0.32 if road else 1.0)
		_scatter(COAST, "Rock", at, turn.scaled(Vector3(size, size * 0.57, size * 0.86)), Color("827669"))
		if road and i % 8 == 0:
			var slab := Vector3(size * 3.8, 0.077, size * 3.3)
			_scatter(SQUARE, "Cobble", at, turn * Basis.from_scale(slab), Color("aea28e"))
		if i % 2 == 0 or road:
			_scatter(FLORA, "FallenLeaf", at + Vector3(0.22, 0.017, 0), turn.scaled(Vector3.ONE * 1.08), Color("937453"))
		if not road:
			for j in 3:
				var pos := at + turn.x * (0.31 + j * 0.14)
				_scatter(FLORA, "Grass", pos, turn.scaled(Vector3.ONE * rng.randf_range(0.24, 0.59)), Color("af916b"))
