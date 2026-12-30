extends Node3D

const Room = preload("res://game/room.gd")
const SLATE := Color("46515b")
const TRIM := Color("66707b")
const IRON := Color("232835")
const BRASS := Color("ad7942")
const EMBER := Color("ff802b")

var _rng := RandomNumberGenerator.new()
var _boxes: Array[Transform3D] = []
var _colors: Array[Color] = []
var _obstacles: Array[MultiMeshInstance3D] = []
var _bounds: Array[AABB] = []
var _fires: Array[OmniLight3D] = []
var _time := 0.0


func _ready() -> void:
	_rng.seed = 1873
	_floor()
	# Hohe Rückwände, niedriger Schnitt an den beiden kameranahen Seiten.
	var bounds := Room.BOUNDS
	_gallery(Vector3(bounds.position.x, 0, bounds.position.y), 0.0, int(bounds.size.x))
	_gallery(Vector3(bounds.position.x, 0, bounds.end.y), PI / 2, int(bounds.size.y))
	_wall_base(Rect2(bounds.position.x, bounds.end.y, bounds.size.x, 0.5))
	_wall_base(Rect2(bounds.end.x, bounds.position.y, 0.5, bounds.size.y))
	for rect: Rect2 in [Room.PILLAR] + Room.WALLS:
		_wall_base(rect)
		var height := 3.58 if rect == Room.PILLAR else 1.72
		var corner := Vector3(rect.position.x, 0, rect.position.y)
		_bounds.append(AABB(corner, Vector3(rect.size.x, height, rect.size.y)).grow(0.25))
	_batch()
	_pillar()
	_obstacles.append(_batch())
	for rect: Rect2 in Room.WALLS:
		_partition(rect)
		_obstacles.append(_batch())
	for point in [Vector3(-7.6, 1.65, 2), Vector3(-7.6, 1.65, -4),
			Vector3(-4, 1.65, -6.6), Vector3(2, 1.65, -6.6), Vector3(6, 1.65, -6.6),
			Vector3(3.5, 0.7, 2.45), Vector3(3.5, 0.7, -0.45)]:
		_brazier(point)
	_batch()


func reveal(points: Array[Vector3], camera_direction: Vector3) -> void:
	# Die Sockel bleiben sichtbar. Ein Aufbau weicht nur dann, wenn er eine
	# Figur oder deren Laufziel aus der Kameraperspektive verdeckt.
	for i in _obstacles.size():
		_obstacles[i].visible = true
		for point in points:
			if _bounds[i].intersects_segment(point, point + camera_direction) != null:
				_obstacles[i].visible = false
				break


func _process(delta: float) -> void:
	_time += delta
	for i in _fires.size():
		var t := _time * 7.0 + i * 2.5
		_fires[i].light_energy = 5.0 + 0.38 * sin(t) + 0.24 * sin(t * 3.4)


func _floor() -> void:
	_box(Vector3(0, -0.38, 0), Vector3(16, 0.55, 14), Color("101825"))
	for z in range(-7, 7):
		var x := -8
		while x < 8:
			var width := 2 if _rng.randf() < 0.33 and x < 7 else 1
			var tone := _rng.randf_range(0.72, 1.10)
			_box(Vector3(x + width * 0.5, -0.083, z + 0.5), Vector3(width - 0.024, 0.16, 0.975),
				SLATE * tone)
			x += width
	# Eingelegte Messingbänder um das Fundament der alten Glocke.
	var origin := Room.PILLAR.get_center()
	for i in 64:
		var angle := TAU * i / 64
		var axis := Vector3(sin(angle), 0, cos(angle))
		var tick := Vector3(origin.x, 0.001, origin.y) + axis * 2.59
		_box(tick - Vector3.UP * 0.003, Vector3(0.272, 0.003, 0.43), IRON, angle)
		for radius: float in [2.4, 2.78]:
			var center := Vector3(origin.x, 0.001, origin.y) + axis * radius
			_box(center, Vector3(radius * 0.101, 0.005, 0.045), BRASS, angle)
		if i % 4 == 0:
			_box(tick, Vector3(0.16, 0.008, 0.16), BRASS, angle + PI / 4)
		else:
			_box(tick, Vector3(0.028, 0.006, 0.14), TRIM, angle)
	for i in 115:
		var edge := Vector3(_rng.randf_range(-7.9, 7.9), 0, -7 + _rng.randf() ** 3 * 1.5)
		if i % 2:
			edge = Vector3(edge.z - 1, 0, edge.x * 0.82)
		var size := _rng.randf_range(0.04, 0.2)
		_box(edge, Vector3(size, size * 0.75, size * 1.8), TRIM, _rng.randf() * PI)


func _gallery(origin: Vector3, angle: float, length: int) -> void:
	# Nischen aus Mauerwerk mit keilförmig angeordneten Bogensteinen.
	var basis := Basis(Vector3.UP, angle)
	for i in length:
		var anchor := origin + basis * Vector3(i + 0.5, 0, -0.43)
		_box(anchor + Vector3.UP * 1.9, Vector3(1, 3.8, 0.6), IRON, angle)
		for y in [0.19, 3.35]:
			_box(anchor + Vector3.UP * y, Vector3(0.99, 0.37, 1), TRIM, angle)
	for i in range(0, length, 2):
		var pier := origin + basis * Vector3(i, 0, -0.16)
		for j in 6:
			var size := 0.6 if j == 0 or j == 4 else 0.42
			_box(pier + Vector3.UP * (0.25 + 0.5 * j), Vector3(size, 0.485, size),
				SLATE.lightened(0.035 * (j % 3)), angle)
		for j in 11:
			var a := PI * (j + 0.5) / 11
			var center := pier + basis * Vector3(1 + cos(a) * 0.95, 2.1 + sin(a) * 0.95, 0)
			var key := j == 5
			_stone(center, Vector3(0.49 if key else 0.34, 0.248, 0.48),
				TRIM if key else SLATE, basis * Basis(Vector3.BACK, a))
		if i % 4 == 2:
			var banner := pier + basis * Vector3(1, 1.92, 0.12)
			_box(banner, Vector3(0.86, 2.24, 0.05), Color("702637"), angle)
			for side in [-1, 1]:
				_box(banner + basis * Vector3(0.35 * side, 0, 0.03),
					Vector3(0.028, 2.23, 0.018), BRASS, angle)
			_stone(banner + basis * Vector3(0, 0, 0.035), Vector3(0.42, 0.42, 0.025),
				BRASS, basis * Basis(Vector3.BACK, PI / 4))
			_box(banner + basis * Vector3(0, 0, 0.05), Vector3(0.06, 1.48, 0.04), BRASS, angle)


func _wall_base(rect: Rect2) -> void:
	var p := rect.get_center()
	_box(Vector3(p.x, 0.14, p.y), Vector3(rect.size.x, 0.28, rect.size.y), SLATE)
	_box(Vector3(p.x, 0.3, p.y), Vector3(rect.size.x + 0.08, 0.08, rect.size.y + 0.08), TRIM)


func _pillar() -> void:
	var p := Room.PILLAR.get_center()
	for j in 7:
		var width := 1.02 if j > 0 and j < 6 else 1.4
		_box(Vector3(p.x, 0.54 + j * 0.4, p.y), Vector3(width, 0.386, width), SLATE)
	for y in [0.8, 2.64, 3.18]:
		_box(Vector3(p.x, y, p.y), Vector3(1.3, 0.11, 1.3), BRASS)
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]:
			_box(Vector3(p.x + x, 1.72, p.y + z), Vector3(0.22, 1.8, 0.22), TRIM)
	_box(Vector3(p.x, 3.3, p.y), Vector3(1.53, 0.17, 1.53), TRIM)
	_box(Vector3(p.x, 3.42, p.y), Vector3(1.08, 0.1, 1.08), IRON, PI / 4)
	_box(Vector3(p.x, 3.48, p.y), Vector3(0.78, 0.03, 0.78), BRASS, PI / 4)
	_box(Vector3(p.x, 3.5, p.y), Vector3(0.68, 0.03, 0.68), SLATE, PI / 4)
	_box(Vector3(p.x, 3.54, p.y), Vector3(0.21, 0.08, 0.21), BRASS, PI / 4)
	for direction: Vector3 in [Vector3.BACK, Vector3.RIGHT]:
		var face := Vector3(p.x, 1.73, p.y) + direction * 0.52
		_box(face, Vector3(0.065, 1.27, 0.065), BRASS)
		_stone(face, Vector3(0.34, 0.34, 0.34), BRASS, Basis(direction, PI / 4))
		_stone(face + direction * 0.07, Vector3(0.23, 0.23, 0.23), IRON, Basis(direction, PI / 4))


func _partition(rect: Rect2) -> void:
	for i in int(rect.size.y):
		var z := rect.position.y + i + 0.5
		if absf(z - 1.0) < 2:
			continue
		for j in 3:
			_box(Vector3(rect.get_center().x, 0.55 + j * 0.44, z), Vector3(0.6, 0.427, 0.98),
				TRIM if j == 2 else SLATE)
		_box(Vector3(rect.get_center().x, 1.23, z), Vector3(0.64, 0.06, 0.99), BRASS)
		_box(Vector3(rect.get_center().x, 1.67, z), Vector3(0.72, 0.1, 0.98), SLATE)


func _brazier(point: Vector3) -> void:
	_box(point - Vector3.UP * 0.24, Vector3(0.24, 0.48, 0.24), IRON)
	_box(point, Vector3(0.5, 0.14, 0.5), BRASS, PI / 4)
	for i in 4:
		var angle := i * PI / 2
		var prong := Vector3(sin(angle), 0, cos(angle)) * 0.27
		_box(point + prong + Vector3.UP * 0.08, Vector3(0.09, 0.3, 0.09), IRON, PI / 4)
	var light := OmniLight3D.new()
	add_child(light)
	light.position = point + Vector3.UP * 0.45
	light.light_color = EMBER
	light.omni_range = 4.6
	_fires.append(light)
	var material := StandardMaterial3D.new()
	material.emission_enabled = true
	material.emission = Color("ff9f31")
	material.emission_energy_multiplier = 5.5
	for i in 3:
		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.radial_segments = 5
		cone.top_radius = 0.01
		cone.bottom_radius = 0.15 if i == 1 else 0.085
		cone.height = 0.58 if i == 1 else 0.32
		flame.mesh = cone
		flame.material_override = material
		light.add_child(flame)
		flame.position = Vector3((i - 1) * 0.12, -0.4 + cone.height * 0.5, 0)
		flame.rotation.z = (1 - i) * 0.31


func _box(center: Vector3, size: Vector3, color: Color, angle := 0.0) -> void:
	_stone(center, size, color, Basis(Vector3.UP, angle))


func _stone(center: Vector3, size: Vector3, color: Color, basis: Basis) -> void:
	_boxes.append(Transform3D(basis * Basis.from_scale(size), center))
	_colors.append(color.srgb_to_linear())


# Ein gemeinsamer Zeichenaufruf pro unabhängig ausblendbarer Baugruppe.
func _batch() -> MultiMeshInstance3D:
	var group := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = 0.91
	batch.mesh = BoxMesh.new()
	batch.mesh.material = stone
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = _boxes.size()
	for i in _boxes.size():
		batch.set_instance_transform(i, _boxes[i])
		batch.set_instance_color(i, _colors[i])
	group.multimesh = batch
	add_child(group)
	_boxes.clear()
	_colors.clear()
	return group
