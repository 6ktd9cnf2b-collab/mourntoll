extends "res://art/village_parts.gd"

const Ruins = preload("res://art/ruins.gd")
const Parts = preload("res://art/village_parts.gd")
const Trees = preload("res://art/blackthorn.gd")
const FORGE = preload("res://art/forge.glb")
const SQUARE = preload("res://art/square.glb")
const Paths = preload("res://game/village_paths.gd")
const TRACK_WIDTH := 1.37

# Beim erneuten Öffnen des Dorfs bleibt die Form des Wegs gleich.
static var _terrain: ArrayMesh
static var _opening: Vector2
static var _mill_path := _road(true)
static var _market_path := _road(false)
static var _west := _lane([Vector2(-4.4, 1.2), Vector2(-7.12, 1.91), Vector2(-10.2, 2.71),
	Vector2(-14.1, 0.21), Vector2(-18.34, 3.2), Vector2(-23.3, 1.82), Vector2(-24.4, -7.9)])
static var _east := _lane([Vector2(4.9, 1.51), Vector2(8.42, 2.22), Vector2(11.25, 2.01),
	Vector2(14.78, -0.91), Vector2(17.67, -0.55), Vector2(20.3, 2.76), Vector2(25.2, 2.26)])
static var _west_bend := _lane([Vector2(-11.1, 2.6), Vector2(-12.61, 6.18),
	Vector2(-15.27, 9.43), Vector2(-19.89, 8.8), Vector2(-23.98, 3.67), Vector2(-24.21, 0.1)])
static var _east_bend := _lane([Vector2(11.0, 2.12), Vector2(12.71, 5.94),
	Vector2(17.26, 10.77), Vector2(21.83, 9.91), Vector2(23.01, 5.7), Vector2(21.62, 2.78)])
static var _pools := [
	_basin(-2.01, 9.55, 0.53, 1.42, 0.58), _basin(1.59, 8.67, 0.45, 0.93, -0.44),
	_basin(-1.61, 6.09, 0.39, 0.92, 0.27), _basin(2.62, 5.51, 0.49, 1.32, 0.95),
	_basin(-1.84, 4.25, 0.46, 1.08, -0.99), _basin(-3.62, 2.86, 0.28, 0.82, -0.79),
	_basin(-3.81, 0.98, 0.27, 0.93, -0.28), _basin(-5.43, -1.53, 0.31, 0.77, -0.39),
	_basin(4.79, 3.96, 0.37, 0.98, 0.83), _basin(5.57, 0.09, 0.32, 0.89, 0.25),
	_basin(0.57, 1.95, 0.56, 0.38, -0.39), _basin(0.75, 4.07, 0.23, 0.52, -0.18)
]
static var _outer_pools := [
	_basin(9.3, 2.14, 0.29, 1.29, 1.41), _basin(13.71, 0.28, 0.49, 1.32, 0.77),
	_basin(14.73, 8.65, 0.74, 1.32, 0.81), _basin(17.69, 3.18, 0.51, 0.76, 0.39),
	_basin(20.26, 6.73, 0.79, 1.39, 0.69), _basin(22.6, 2.93, 0.41, 1.12, 0.12),
	_basin(24.21, 0.1, 0.53, 1.03, -0.34), _basin(18.14, -4.74, 1.62, 1.14, -0.62),
	_basin(18.38, 11.46, 0.49, 1.89, 1.4), _basin(25.62, -6.19, 0.57, 1.32, 0.16)
]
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
	huts.cottage(Vector2(-9.45, -0.57), 0.27, 4.12, 3.74, 0.54, true)
	huts.cottage(Vector2(10.11, -0.94), -0.31, 4.47, 3.58, 0.49)
	huts.cottage(Vector2(-8.31, -8.28), 0.14, 5.57, 4.1, 0.52)
	huts.cottage(Vector2(-3.75, -9.05), -0.33, 3.62, 3.84, 0.81)
	huts.cottage(Vector2(10.72, -6.03), -0.24, 4.5, 3.83, 0.68)
	huts.finish()
	add_child(huts)
	var walls := Ruins.new("Boundary")
	walls.outskirts()
	walls.finish()
	add_child(walls)
	for side: int in [-1, 1]:
		var row := Ruins.new("West" if side < 0 else "East")
		row.lane(side)
		row.finish()
		add_child(row)
	_gallows()
	_trades()
	_debris(entry)
	_finish()


# Beide Wagen fahren auf derselben Spur ins Dorf. Auch in den Kurven
# bleibt der Abstand zwischen den Rädern senkrecht zur Fahrtrichtung gleich.
static func _road(mill: bool) -> Curve2D:
	var path := Curve2D.new()
	path.bake_interval = 0.24
	path.add_point(Vector2(-2.81, 16), Vector2.ZERO, Vector2(-0.15, -4.5))
	path.add_point(Vector2(0.01, 7.24), Vector2(-0.47, 2.91), Vector2(0.23, -1.35))
	if mill:
		path.add_point(Vector2(-2.17, 3.12), Vector2(1.46, 1.08), Vector2(-1.78, -1.31))
		path.add_point(Vector2(-4.35, -0.18), Vector2(0.21, 1.51), Vector2(-0.24, -1.74))
		path.add_point(Vector2(-6.67, -4.63), Vector2(0.31, 1.59))
	else:
		path.add_point(Vector2(3.21, 3.82), Vector2(-1.51, 0.96), Vector2(1.93, -1.23))
		path.add_point(Vector2(5.65, -0.54), Vector2(-0.66, 1.64), Vector2(0.54, -1.33))
		path.add_point(Vector2(7.81, -6.73), Vector2(0.36, 2.0))
	return path


static func _basin(x: float, z: float, width: float, length: float, angle: float) -> Transform2D:
	return Transform2D(angle, Vector2(width, length), 0, Vector2(x, z)).affine_inverse()


static func _lane(points: Array[Vector2]) -> Curve2D:
	var lane := Curve2D.new()
	lane.bake_interval = 0.31
	for i in points.size():
		var handle := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6
		lane.add_point(points[i], -handle, handle)
	return lane


static func _rut(path: Curve2D, point: Vector2) -> float:
	return absf(point.distance_to(path.get_closest_point(point)) - TRACK_WIDTH * 0.5)


static func _tracks(point: Vector2) -> Vector2:
	var x := absf(point.x)
	if x > 30 or point.y < -11 or point.y > 16:
		return Vector2(2.0, 2.0)
	var rut := 2.0
	if x < 10:
		rut = minf(_rut(_mill_path, point), _rut(_market_path, point))
	if x > 2.5:
		rut = minf(rut, _rut(_west if point.x < 0 else _east, point))
	if x > 8:
		rut = minf(rut, _rut(_west_bend if point.x < 0 else _east_bend, point))
	var hollow := 4.0
	var sample := point if x < 7.5 else Vector2(x, point.y)
	for pool: Transform2D in (_pools if x < 7.5 else _outer_pools):
		hollow = minf(hollow, (pool * sample).length_squared())
	return Vector2(rut, sqrt(hollow))


static func _height(point: Vector2, tracks: Vector2) -> float:
	var groove := 1.0 - smoothstep(0.02, 0.23, tracks.x)
	var ridge := 1.0 - smoothstep(0.0, 0.16, absf(tracks.x - 0.24))
	var lump := sin(point.x * 6.2 + point.y) * cos(point.y * 5.8)
	var mud := -0.009 - 0.075 * groove + 0.023 * ridge + 0.011 * lump
	return lerpf(-0.039, mud, smoothstep(0.93, 1.41, tracks.y))


static func elevation(x: float, z: float) -> float:
	var point := Vector2(x, z)
	return _height(point, _tracks(point))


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
	var corner := entry - Vector2(1.12, 1.89)
	var end := entry + Vector2(1.12, 1.34)
	var mesh := ArrayMesh.new()
	for area: Rect2 in [Rect2(-33, -14, 66, corner.y + 14), Rect2(-33, end.y, 66, 19 - end.y),
			Rect2(-33, corner.y, corner.x + 33, end.y - corner.y), Rect2(end.x, corner.y, 33 - end.x, end.y - corner.y)]:
		var piece := PlaneMesh.new()
		piece.size = area.size
		piece.subdivide_width = ceili(area.size.x * 10)
		piece.subdivide_depth = ceili(area.size.y * 10)
		var center := area.get_center()
		var arrays := piece.get_mesh_arrays()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for i in vertices.size():
			var v := vertices[i] + Vector3(center.x, 0, center.y)
			# Hinter den letzten Hütten reicht ein grobes Netz bis in den Nebel.
			v.x += 17.0 * (v.x - clampf(v.x, -30, 30))
			v.z += 13.0 * (v.z - clampf(v.z, -11, 16))
			var point := Vector2(v.x, v.z)
			uv[i] = _tracks(point)
			v.y = _height(point, uv[i])
			vertices[i] = v
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uv
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _trades() -> void:
	var stove := Vector3(-20.03, 0, -1.55)
	var turn := Basis(Vector3.UP, 0.13)
	Models.place(self, FORGE, "Hearth", stove, turn, _joinery)
	var coals := Models.place(self, FORGE, "Coals", stove, turn, _joinery)
	coals.set_instance_shader_parameter("coals", true)
	Models.place(self, FORGE, "Anvil", Vector3(-20.07, 0, 0.24), turn)
	Models.place(self, FORGE, "ToolRack", Vector3(-21.18, 0, -1.21), turn)
	_joinery.set_shader_parameter("worn", true)
	Models.place(self, SQUARE, "Market", Vector3(21.83, 0, -2.07), Basis(Vector3.UP, -0.06), _joinery)
	_contact(Vector3(-20.07, 0, 0.24), 1.8, 1.2)
	_contact(Vector3(21.6, 0, -0.4), 6.3, 3.75)
	_light(stove + Vector3(0.21, 0.97, 0.73), Color("ff9c58"), 1.5, 2.77)
	_halo(stove + Vector3(0.35, 0.82, 0.69), 1.47, Color("f48039"), 0.27)


func _gallows() -> void:
	var oak := Models.Sculpture.raiment()
	oak.set_shader_parameter("weathered", true)
	var scaffold := Models.place(self, SQUARE, "Gallows", Vector3(-24.51, 0, -10.97),
		Basis(Vector3.UP, 0.19), oak)
	for side: int in [-1, 1]:
		var id := "ShroudedWest" if side < 0 else "ShroudedEast"
		var at := Vector3(side * 0.778, 0.91 + 0.134 * side, 0.062)
		Models.place(scaffold, SQUARE, id, at, Basis(Vector3.UP, side * 0.42), oak)
	_contact(scaffold.position, 6.14, 3.51)


func _debris(entry: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	for i in 34:
		var x := rng.randf_range(-37, 37)
		var z := rng.randf_range(-24, -14)
		Trees.plant(self, Vector3(x, 0, z), rng.randf_range(4.1, 7.7), x)
	for side: int in [-1, 1]:
		for i in 9:
			var at := Vector3(side * rng.randf_range(32.7, 36.8), 0, -12.1 + 4.17 * i)
			Trees.plant(self, at, rng.randf_range(5.1, 8.86), at.z)
	for pos in [Vector3(-12.4, 0, -5.7), Vector3(13.1, 0, -6.2), Vector3(-28.4, 0, -9.92),
			Vector3(-21.2, 0, -11.9), Vector3(26.04, 0, -4.9), Vector3(13.2, 0, 14.91)]:
		Trees.plant(self, pos, 6.81, pos.x)
	# Jede Gasse bekommt eigene Instanzen. Verdeckte Außenwege kosten
	# am Kirchplatz keine vollständige zweite Landschaft.
	for x in [-24, -12, 0, 12, 24]:
		var lot := Parts.new()
		add_child(lot)
		_roadside(lot, rng, x, entry)
		lot._finish()
	_paving(rng)
	_ridges(rng)


func _roadside(lot: Parts, rng: RandomNumberGenerator, x: int, entry: Vector2) -> void:
	const LEAVES := [Color("ad603c"), Color("d98c56"), Color("916340"), Color("d29768")]
	for i in 1260:
		var point := Vector2(x + rng.randf_range(-6, 6), rng.randf_range(-14, 21))
		if absf(point.x - entry.x) < 1.73 and absf(point.y - entry.y) < 2.19:
			continue
		var tracks := _tracks(point)
		if tracks.y < 0.9:
			continue
		var at := Vector3(point.x, _height(point, tracks), point.y)
		var turn := Basis(Vector3.UP, rng.randf_range(0, TAU))
		var road := tracks.x < 0.63 or Paths.zone(Paths.EAST * point.x + Paths.FRONT * point.y) == 0
		var size := rng.randf_range(0.095, 0.51) * (0.33 if road else 1.0)
		var pebble := Vector3(size, size * 0.54, size * 0.76)
		lot._scatter(COAST, "Rock", at, turn * Basis.from_scale(pebble), Color("84756a"))
		if tracks.x > 0.12 and (road or i % 2 == 0):
			for j in rng.randi_range(1, 4):
				var frame := Basis(Vector3.UP, rng.randf_range(0, TAU))
				var leaf := at + frame.x * j * 0.092
				leaf.y = elevation(leaf.x, leaf.z) + 0.014
				var tint: Color = LEAVES[rng.randi_range(0, 3)]
				lot._scatter(FLORA, "FallenLeaf", leaf, frame * Basis.from_scale(Vector3(0.84, 0.6, 1.68)), tint)
		if not road and i % 2 == 0:
			lot._contact(at, 1.2, 0.92)
			for j in 3:
				var pos := at + turn.x * (0.1 + j * 0.083)
				var tuft := Vector3(1.11, rng.randf_range(0.22, 0.59), 1.11)
				lot._scatter(FLORA, "Grass", pos, turn * Basis.from_scale(tuft), Color("ccab89"))
			if i % 4 == 0:
				lot._scatter(FLORA, "Bedding", at, turn.scaled(Vector3.ONE * 0.49), Color("ac8c68"))


func _paving(rng: RandomNumberGenerator) -> void:
	# Halb versunkene Reste des alten Pflasters liegen in zusammenhängenden Gruppen.
	for origin in [Vector2(-5.45, 1.11), Vector2(-4.29, 3.43), Vector2(-3.43, 5.84),
			Vector2(-1.26, 0.05), Vector2(1.84, 1.39), Vector2(5.41, 5.42),
			Vector2(6.48, 0.08), Vector2(-10.92, 0.78), Vector2(-12.4, 4.93),
			Vector2(-18.98, 1.29), Vector2(-23.56, -4.1), Vector2(-17.82, 6.73),
			Vector2(-21.11, 10.1), Vector2(9.61, 0.45), Vector2(15.36, 1.58),
			Vector2(17.92, -5.3), Vector2(21.54, 1.28), Vector2(18.9, 8.19), Vector2(23.1, 10.73)]:
		var angle := rng.randf_range(-0.74, 0.74)
		for i in 9:
			var offset := Vector2((i % 3 - 1) * 0.55, (i / 3 - 1) * 0.41).rotated(-angle)
			var pos: Vector2 = origin + offset
			var tracks := _tracks(pos)
			if tracks.x < 0.24 or tracks.y < 1.04 or rng.randf() < 0.23:
				continue
			var at := Vector3(pos.x, _height(pos, tracks) - 0.027, pos.y)
			var turn := Basis(Vector3.UP, angle + rng.randf_range(-0.18, 0.18))
			var slab := Vector3(rng.randf_range(0.39, 0.56), 0.123, rng.randf_range(0.29, 0.43))
			_scatter(SQUARE, "Cobble", at, turn * Basis.from_scale(slab), Color(0.88, 0.83, 0.75))
			_contact(at + Vector3.UP * 0.032, 1.14, 0.82, turn)


func _ridges(rng: RandomNumberGenerator) -> void:
	# Auf beiden Seiten der Radspur klebt der Lehm in länglichen Schollen.
	for lane: Curve2D in [_mill_path, _market_path, _west, _east, _west_bend, _east_bend]:
		for i in int(lane.get_baked_length() * 12):
			var t := rng.randf_range(0, lane.get_baked_length())
			var sample := lane.sample_baked_with_rotation(t)
			var shoulder := TRACK_WIDTH * 0.5 + rng.randf_range(0.13, 0.29) * (-1 if i % 2 else 1)
			var pos := sample.origin + sample.y * shoulder * (-1 if i % 3 else 1)
			var tracks := _tracks(pos)
			if tracks.y < 0.98 or tracks.x < 0.09:
				continue
			var at := Vector3(pos.x, _height(pos, tracks), pos.y)
			var turn := Basis(Vector3.UP, -sample.get_rotation() + rng.randf_range(-0.56, 0.56))
			var clod := Vector3(rng.randf_range(0.12, 0.36), rng.randf_range(0.06, 0.14), 0.116)
			_scatter(COAST, "Rock", at, turn * Basis.from_scale(clod), Color("725b51"))
