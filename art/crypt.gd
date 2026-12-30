extends Node3D

const Room = preload("res://game/room.gd")
const Pouch = preload("res://art/pouch.gd")
const SLATE := Color("46515b")
const TRIM := Color("66707b")
const IRON := Color("232835")
const BRASS := Color("ad7942")
const EMBER := Color("ff802b")
const BANNERS := [Color("702637"), Color("22515c"), Color("6b482a"), Color("44345e")]
const STEP := Vector3(1.7, 0.04, 0.3)
const STEPS := 7
const SALT := 1
const FOUNDRY := 2
const ICE := Color("71e4df")
const COPPER := Color("bd6945")
const YOKE := Vector3(-8.0, 3.42, 3.0)
const RING_TIME := 2.4

var _depth := 0
var _chamber := false
var _swing := 0.0
var _great_bell: Node3D
var _clapper: Node3D
var _bronze: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _boxes: Array[Transform3D] = []
var _colors: Array[Color] = []
var _obstacles: Array[MultiMeshInstance3D] = []
var _bounds: Array[AABB] = []
var _fires: Array[OmniLight3D] = []
var _loot: Node3D
var _banner: Color
var _stair_center := Vector2.INF
var _treads: Array[AABB] = []
var _time := 0.0


func build(room: Room, room_seed: int, stairs: Vector2, is_exit: bool, depth := 0, chamber := false) -> void:
	for child in get_children():
		child.free()
	_fires.clear()
	_bounds.clear()
	_obstacles.clear()
	_treads.clear()
	_time = 0.0
	_depth = depth
	_chamber = chamber
	_great_bell = null
	_clapper = null
	_bronze = null
	_swing = 0.0
	_rng.seed = room_seed
	_stair_center = stairs
	_banner = BANNERS[room.variant]
	_loot = Node3D.new()
	add_child(_loot)
	_floor(room)
	for direction: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		_edge(direction, direction in room.doors)
	_wall_base(Rect2(Room.BOUNDS.end, Vector2(0.5, 0.5)))
	if stairs.is_finite():
		_stairs(stairs, is_exit)
	if chamber:
		_belfry()
	for rect: Rect2 in room.pillars + room.walls:
		_wall_base(rect)
		var height := 3.58 if rect in room.pillars else 1.72
		var corner := Vector3(rect.position.x, 0, rect.position.y)
		_bounds.append(AABB(corner, Vector3(rect.size.x, height, rect.size.y)).grow(0.25))
	for side: int in [-1, 1]:
		_brazier(Vector3(-7.6, 1.65, 0 if chamber and side == 1 else side * 4))
		_brazier(Vector3(side * 4, 1.65, -6.6))
	for wall in room.walls:
		var z := wall.end.y - 0.45 if wall.position.y < 0 else wall.position.y + 0.45
		_brazier(Vector3(wall.get_center().x, 0.7, z))
	_batch()
	for rect in room.pillars:
		_pillar(rect.get_center())
		_obstacles.append(_batch())
	for rect in room.walls:
		_partition(rect)
		_obstacles.append(_batch())
	if depth == SALT:
		_salt_veins()
	elif depth == FOUNDRY:
		_casting_channels()
		if is_exit and stairs.is_finite() and not chamber:
			_bell(Vector3(stairs.x, 1.8, Room.BOUNDS.position.y + 0.32))


func set_loot(points: PackedVector2Array) -> void:
	for child in _loot.get_children():
		child.free()
	for point in points:
		var pouch := Pouch.new()
		pouch.position = Vector3(point.x, floor_height(point), point.y)
		_loot.add_child(pouch)


func floor_height(point: Vector2) -> float:
	var offset := point - _stair_center
	if absf(offset.x) > STEP.x / 2 or absf(offset.y) > STEP.z * STEPS / 2:
		return 0.0
	var index := floori(STEPS * 0.5 - offset.y / STEP.z)
	return STEP.y * clampi(1 + index, 1, STEPS)


func pick_floor(ground: Vector2, direction: Vector3) -> Vector2:
	# Vom Schnitt mit y = 0 aus den Blickstrahl bis zur jeweiligen Oberseite
	# zurückverfolgen. Die höchste getroffene Fläche liegt der Kamera am nächsten.
	var slope := Vector2(direction.x, direction.z) / direction.y
	for i in range(_treads.size() - 1, -1, -1):
		var height := _treads[i].end.y
		var point := ground + slope * height
		if _treads[i].has_point(Vector3(point.x, height, point.y)):
			return point
	return ground


func reveal(points: Array[Vector3], camera_direction: Vector3) -> void:
	# Die Sockel bleiben sichtbar. Ein Aufbau weicht nur dann, wenn er eine
	# Figur oder deren Laufziel aus der Kameraperspektive verdeckt.
	for i in _obstacles.size():
		_obstacles[i].visible = true
		for point in points:
			if _bounds[i].intersects_segment(point, point + camera_direction) != null:
				_obstacles[i].visible = false
				break


func ring() -> void:
	if _great_bell:
		_swing = RING_TIME
		_bronze.emission_energy_multiplier = 1.45


func _process(delta: float) -> void:
	_time += delta
	if _swing > 0.0:
		_swing = maxf(0.0, _swing - delta)
		var phase := (RING_TIME - _swing) * TAU
		var strength := _swing / RING_TIME
		_great_bell.rotation.z = sin(phase) * 0.32 * strength
		_clapper.rotation.z = -sin(phase * 1.5) * 0.51 * strength
		_bronze.emission_energy_multiplier = 0.25 + 1.2 * strength ** 5
	for i in _fires.size():
		var t := _time * 7.0 + i * 2.5
		_fires[i].light_energy = 5.0 + 0.38 * sin(t) + 0.24 * sin(t * 3.4)


func _floor(room: Room) -> void:
	var bounds := Room.BOUNDS
	var tile: Color = [SLATE, Color("315561"), Color("584841")][_depth]
	_box(Vector3(0, -0.38, 0), Vector3(bounds.size.x, 0.55, bounds.size.y), Color("101825"))
	for z in range(int(bounds.position.y), int(bounds.end.y)):
		var x := int(bounds.position.x)
		while x < bounds.end.x:
			var width := 2 if _rng.randf() < 0.33 and x + 2 <= bounds.end.x else 1
			var tone := _rng.randf_range(0.72, 1.10)
			_box(Vector3(x + width * 0.5, -0.083, z + 0.5), Vector3(width - 0.024, 0.16, 0.975),
				tile * tone)
			x += width
	if _depth == 0:
		_inlay(room.pillars[0].get_center())
	for i in 115:
		var edge := Vector3(_rng.randf_range(-7.9, 7.9), 0, -7 + _rng.randf() ** 3 * 1.5)
		if i % 2:
			edge = Vector3(edge.z - 1, 0, edge.x * 0.82)
		if absf(edge.x) < 1.3 or absf(edge.z) < 1.3:
			continue
		var size := _rng.randf_range(0.04, 0.2)
		_box(edge, Vector3(size, size * 0.75, size * 1.8), TRIM, _rng.randf() * PI)


func _inlay(origin: Vector2) -> void:
	# Eingelegte Messingbänder um das Fundament der alten Glocke.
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


# Flache Einlagen bleiben unter den Markierungen für Bewegung und Angriff.
func _salt_veins() -> void:
	for side: int in [-1, 1]:
		var center := Vector3(7.5 * side, 0, -6.5 * side)
		for band in 3:
			var radius := 4.3 + band * 0.54
			for i in 32:
				var angle := -PI / 4.0 + (i - 15.5) * 0.045
				var frame := Basis(Vector3.UP, angle)
				var point := center + frame.z * (radius * side)
				var width := 0.095 if band == 1 else 0.035
				_stone(point, Vector3(radius * 0.046, 0.005, width), ICE, frame)
				if band == 1 and i % 6 == 3:
					_stone(point, Vector3(0.18, 0.006, 0.18), Color.WHITE,
						frame * Basis(Vector3.UP, PI / 4))
	_shine("SaltVeins", ICE, 0.26)


func _crystals(origin: Vector3, frame: Basis) -> void:
	for i in range(-1, 2):
		var height := 1.65 if i == 0 else 0.97 + 0.22 * i
		var axis := frame * Basis(Vector3.BACK, -0.29 * i)
		var base := origin + frame.x * i * 0.22
		var tint := ICE.darkened(0.13 * (i + 1))
		var peak := base + axis.y * height
		_stone(base.lerp(peak, 0.5), Vector3(0.28, height, 0.27), tint, axis)
		_stone(peak, Vector3(0.2, 0.2, 0.265), tint.lightened(0.22), axis * Basis(Vector3.BACK, PI / 4))
		_stone(base.lerp(peak, 0.5) + axis.z * 0.14, Vector3(0.041, height, 0.01),
			Color("c1fff8"), axis)


func _furnace(origin: Vector3, frame: Basis) -> void:
	_stone(origin + Vector3.UP * 0.84, Vector3(1.39, 1.68, 0.24), COPPER, frame)
	_stone(origin + frame * Vector3(0, 0.85, 0.13), Vector3(1.17, 1.37, 0.05), IRON, frame)
	for i in range(-2, 3):
		var center := origin + frame * Vector3(i * 0.22, 0.81, 0.17)
		_stone(center, Vector3(0.095, 1.1 - absf(i) * 0.18, 0.035), EMBER, frame)
	_stone(origin + Vector3.UP * 1.67, Vector3(1.46, 0.15, 0.47), BRASS, frame)


func _casting_channels() -> void:
	for side: int in [-1, 1]:
		var bend := Vector3(side * 5.5, 0, side * 4.5)
		for direction: Vector3 in [Vector3.LEFT, Vector3.FORWARD]:
			var length := 9.0 if direction == Vector3.LEFT else 7.0
			var angle := PI / 2.0 if direction == Vector3.LEFT else 0.0
			var frame := Basis(Vector3.UP, angle)
			var center := bend + direction * (side * length / 2)
			_stone(center, Vector3(0.35, 0.002, length), IRON, frame)
			for edge: int in [-1, 1]:
				_stone(center + frame.x * edge * 0.19, Vector3(0.055, 0.004, length), COPPER, frame)
			for i in int(length * 2):
				var point := bend + direction * side * (0.25 + 0.5 * i)
				_stone(point, Vector3(0.13, 0.006, 0.46), EMBER, frame)
		_box(bend, Vector3(0.74, 0.008, 0.74), COPPER, PI / 4)
		_box(bend, Vector3(0.53, 0.01, 0.53), EMBER, PI / 4)
	_shine("CastingChannels", Color("ff4815"), 0.36)


func _shine(label: String, color: Color, strength: float) -> void:
	var group := _batch()
	group.name = label
	var material := group.multimesh.mesh.material as StandardMaterial3D
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = strength
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _belfry() -> void:
	# Die tiefe Nische lässt Platz für die schwingende Glocke.
	_box(YOKE + Vector3(-1.6, -1.7, 0), Vector3(0.24, 3.8, 4.0), IRON)
	_box(YOKE, Vector3(0.5, 0.23, 4.5), BRASS)
	_box(YOKE + Vector3.UP * 0.16, Vector3(0.64, 0.1, 4.7), IRON)
	_box(YOKE + Vector3.DOWN * 0.16, Vector3(0.22, 0.34, 0.22), COPPER)
	for side: int in [-1, 1]:
		var post := YOKE + Vector3.BACK * side * 2.0
		_box(post + Vector3(-0.65, -1.7, 0), Vector3(1.85, 3.6, 0.47), IRON)
		for i in 5:
			_box(post + Vector3.DOWN * 0.78 * i, Vector3(0.74, 0.17, 0.57), COPPER)
		_box(YOKE + Vector3.BACK * side * 0.54, Vector3(0.69, 0.48, 0.23), IRON)
	_light(YOKE + Vector3(1.4, -1.9, 0))
	_bell(YOKE)


func _bell(anchor: Vector3) -> void:
	var bell := Node3D.new()
	bell.name = "Bell"
	add_child(bell)
	bell.position = anchor
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("f6ae45")
	bronze.emission_enabled = true
	bronze.emission = Color("ff902e")
	bronze.emission_energy_multiplier = 0.52
	var rim := StandardMaterial3D.new()
	rim.albedo_color = COPPER
	if _chamber:
		_great_bell = bell
		_bronze = bronze
		bronze.albedo_color = Color("c48841")
		bronze.emission_energy_multiplier = 0.25
		bell.rotation = Vector3(-0.26, PI / 4.0, 0)
		bell.scale = Vector3.ONE * 1.43
		_clapper = Node3D.new()
		_clapper.name = "Clapper"
		_clapper.position.y = -1.32
		bell.add_child(_clapper)
	# Y-Koordinate und Radius von Klöppel, Schlagring, Flanke und Krone.
	var profile := [Vector2(-0.88, 0.11), Vector2(-0.69, 0.16), Vector2(-0.58, 0.07),
		Vector2(-0.57, 0.78), Vector2(-0.45, 0.78), Vector2(-0.29, 0.59),
		Vector2(0.36, 0.47), Vector2(0.58, 0.32), Vector2(0.65, 0.11), Vector2(0.85, 0.11)]
	for i in range(1, profile.size()):
		var part := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.radial_segments = 12
		ring.top_radius = profile[i].y
		ring.bottom_radius = profile[i - 1].y
		ring.height = profile[i].x - profile[i - 1].x
		part.mesh = ring
		part.material_override = rim if i in [1, 4, 7] else bronze
		if _chamber and i <= 2:
			# Der Klöppel pendelt am Aufhängepunkt innerhalb der Flanke.
			ring.height *= 2.0
			ring.top_radius *= 1.3
			ring.bottom_radius *= 1.3
			part.position.y = profile[i].x + profile[i - 1].x + 1.04
			_clapper.add_child(part)
		else:
			part.position.y = (profile[i].x + profile[i - 1].x) / 2.0 - (0.96 if _chamber else 0.0)
			bell.add_child(part)


func _edge(direction: Vector2i, opened: bool) -> void:
	# Die lokale Z-Achse zeigt ins Gewölbe. An der Kameraseite bleiben nur Sockel.
	var axis := Vector2(direction)
	var point := Room.BOUNDS.size * axis * 0.5
	var center := Vector3(point.x, 0, point.y)
	var angle := atan2(-axis.x, -axis.y)
	var right := Basis(Vector3.UP, angle).x
	var length := int(Room.BOUNDS.size.x if direction.x == 0 else Room.BOUNDS.size.y)
	var tall := direction.x + direction.y < 0
	var width := int(length * 0.5) - 1 if opened else length
	for i in (2 if opened else 1):
		var start := center + right * (-length * 0.5 if i == 0 else 1.0)
		if tall:
			var jamb := width if i == 0 else 0
			_gallery(start, angle, width, jamb if opened else -1)
		else:
			var middle := start + right * (width * 0.5)
			var size := Vector2(0.5, width) if direction.x else Vector2(width, 0.5)
			_wall_base(Rect2(Vector2(middle.x, middle.z) + 0.25 * axis - size * 0.5, size))
	if opened:
		_portal(center, angle, tall)


func _portal(origin: Vector3, angle: float, tall: bool) -> void:
	var frame := Basis(Vector3.UP, angle)
	# Steine jenseits der Schwelle laufen in der Dunkelheit aus.
	for i in 6:
		var center := origin + frame * Vector3(0, -0.12, -0.2 - 0.4 * i)
		_box(center, Vector3(2, 0.23, 0.39), SLATE.darkened(0.15 * i), angle)
	for side: int in [-1, 1]:
		var jamb := origin + frame * Vector3(side * 1.24, 0, -0.18)
		for i in (5 if tall else 1):
			_box(jamb + Vector3.UP * (0.25 + 0.5 * i), Vector3(0.44, 0.485, 0.77), TRIM, angle)
		for y: float in [0.12, 0.48]:
			_box(jamb + Vector3.UP * y, Vector3(0.47, 0.09, 0.81), BRASS, angle)
		var offset := frame * Vector3(side * 0.12, 1.4 if tall else 0.55, 0.43 if tall else 0.0)
		_brazier(jamb + offset, false)
		var strip := origin + frame * Vector3(side * 0.8, 0.004, 0.58)
		_box(strip, Vector3(0.045, 0.01, 1.85), BRASS, angle)
	if tall:
		_arch(origin + frame * Vector3(0, 2.45, -0.18), frame, 1.22, BRASS)
	_light(origin + frame * Vector3(0, 1.45, 0.28))
	_box(origin + frame * Vector3(0, 0.004, 0.02), Vector3(1.95, 0.012, 0.1), BRASS, angle)


func _tread(center: Vector3, size: Vector3, color: Color) -> void:
	_treads.append(AABB(center - size * 0.5, size))
	_box(center, size, color)


func _stairs(point: Vector2, is_exit: bool) -> void:
	var origin := Vector3(point.x, 0, point.y)
	var border := Color("efbd61") if is_exit else TRIM
	for i in STEPS:
		var height := STEP.y * (i + 1)
		var tread := origin + Vector3(0, height, STEP.z * ((STEPS - 1) * 0.5 - i))
		_tread(tread - Vector3.UP * height * 0.5, Vector3(STEP.x, height, STEP.z - 0.008),
			TRIM.lightened(i * 0.06) if is_exit else SLATE.darkened(i * 0.06))
		_tread(tread + Vector3.BACK * 0.125, Vector3(STEP.x, 0.008, 0.035), border)
		for side: int in [-1, 1]:
			var edge := tread + Vector3(side * 0.95, 0, 0)
			_box(edge - Vector3.UP * 0.09, Vector3(0.19, 0.46, STEP.z), IRON)
			_box(edge + Vector3.UP * 0.14, Vector3(0.195, 0.04, STEP.z), border)
	if is_exit:
		if _depth == FOUNDRY:
			var yoke := Vector3(point.x, 2.67, Room.BOUNDS.position.y + 0.32)
			_box(yoke, Vector3(1.86, 0.16, 0.34), IRON)
			for side: int in [-1, 1]:
				_box(yoke + Vector3.RIGHT * side * 0.76, Vector3(0.13, 0.21, 0.39), COPPER)
		for side: int in [-1, 1]:
			var post := origin + Vector3(0.95 * side, 0.4, -0.91)
			_box(post, Vector3(0.28, 0.8, 0.28), TRIM)
			_box(post + Vector3.UP * 0.16, Vector3(0.31, 0.06, 0.31), border)
			_brazier(post + Vector3.UP * 0.4, false)
		_light(origin + Vector3(0, 1.3, -0.75))


func _gallery(origin: Vector3, angle: float, length: int, jamb: int) -> void:
	# Nischen aus Mauerwerk mit keilförmig angeordneten Bogensteinen.
	var basis := Basis(Vector3.UP, angle)
	_box(origin + basis * Vector3(length * 0.5, 0.17, -0.42), Vector3(length, 0.34, 0.9),
		IRON, angle)
	for i in length:
		var anchor := origin + basis * Vector3(i + 0.5, 0, -0.43)
		if _chamber and anchor.x < YOKE.x and absf(anchor.z - YOKE.z) < 2.0:
			continue
		_box(anchor + Vector3.UP * 1.9, Vector3(1, 3.8, 0.6), IRON, angle)
		for y in [0.19, 3.35]:
			_box(anchor + Vector3.UP * y, Vector3(0.99, 0.37, 1), TRIM, angle)
	for i in range(0, length + 1, 2):
		var pier := origin + basis * Vector3(i, 0, -0.16)
		if _chamber and pier.x < YOKE.x and absf(pier.z - 1.0 - YOKE.z) < 2.0:
			continue
		if i != jamb:
			for j in 6:
				var size := 0.6 if j == 0 or j == 4 else 0.42
				_box(pier + Vector3.UP * (0.25 + 0.5 * j), Vector3(size, 0.485, size),
					SLATE.lightened(0.035 * (j % 3)), angle)
		if i + 2 > length:
			break
		_arch(pier + basis * Vector3(1, 2.1, 0), basis, 0.95, SLATE)
		var niche := pier + basis * Vector3(1, 0.35, 0.04)
		if _depth == SALT:
			_crystals(niche, basis)
		elif _depth == FOUNDRY:
			_furnace(niche, basis)
		elif i % 4 == 2:
			var banner := pier + basis * Vector3(1, 1.92, 0.12)
			_box(banner, Vector3(0.86, 2.24, 0.05), _banner, angle)
			for side in [-1, 1]:
				_box(banner + basis * Vector3(0.35 * side, 0, 0.03),
					Vector3(0.028, 2.23, 0.018), BRASS, angle)
			_stone(banner + basis * Vector3(0, 0, 0.035), Vector3(0.42, 0.42, 0.025),
				BRASS, basis * Basis(Vector3.BACK, PI / 4))
			_box(banner + basis * Vector3(0, 0, 0.05), Vector3(0.06, 1.48, 0.04), BRASS, angle)


func _arch(origin: Vector3, frame: Basis, radius: float, color: Color) -> void:
	for j in 11:
		var a := PI * (j + 0.5) / 11
		var center := origin + frame * Vector3(cos(a), sin(a), 0) * radius
		var size := Vector3(0.49 if j == 5 else 0.34, 0.26 * radius, 0.48)
		_stone(center, size, TRIM if j == 5 else color, frame * Basis(Vector3.BACK, a))


func _wall_base(rect: Rect2) -> void:
	var p := rect.get_center()
	_box(Vector3(p.x, 0.14, p.y), Vector3(rect.size.x, 0.28, rect.size.y), SLATE)
	_box(Vector3(p.x, 0.3, p.y), Vector3(rect.size.x + 0.08, 0.08, rect.size.y + 0.08), TRIM)


func _pillar(p: Vector2) -> void:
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


func _light(point: Vector3) -> void:
	var light := OmniLight3D.new()
	add_child(light)
	light.position = point
	light.light_color = [EMBER, ICE, Color("ff6329")][_depth]
	light.omni_range = 4.6
	_fires.append(light)


func _brazier(point: Vector3, illuminate := true) -> void:
	_box(point - Vector3.UP * 0.24, Vector3(0.24, 0.48, 0.24), IRON)
	_box(point, Vector3(0.5, 0.14, 0.5), BRASS, PI / 4)
	for i in 4:
		var angle := i * PI / 2
		var prong := Vector3(sin(angle), 0, cos(angle)) * 0.27
		_box(point + prong + Vector3.UP * 0.08, Vector3(0.09, 0.3, 0.09), IRON, PI / 4)
	if illuminate:
		_light(point + Vector3.UP * 0.45)
	var material := StandardMaterial3D.new()
	material.emission_enabled = true
	material.emission = ICE if _depth == SALT else Color("ff9f31")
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
		add_child(flame)
		flame.position = point + Vector3((i - 1) * 0.12, 0.05 + cone.height * 0.5, 0)
		flame.rotation.z = (1 - i) * 0.31


func _box(center: Vector3, size: Vector3, color: Color, angle := 0.0) -> void:
	_stone(center, size, color, Basis(Vector3.UP, angle))


func _stone(center: Vector3, size: Vector3, color: Color, basis: Basis) -> void:
	if _depth == SALT:
		if color == BRASS:
			color = Color("70b9bf")
		elif color == TRIM:
			color = Color("567887")
	elif _depth == FOUNDRY:
		if color == BRASS:
			color = COPPER
		elif color == TRIM:
			color = Color("916650")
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
