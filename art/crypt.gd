extends Node3D

const Room = preload("res://game/room.gd")
const Pouch = preload("res://art/pouch.gd")
const MASONRY = preload("res://art/masonry.gdshader")
const FLAME = preload("res://art/flame.gdshader")
const Tomb = preload("res://art/tomb.gd")
const Mine = preload("res://art/mine.gd")
const Foundry = preload("res://art/foundry.gd")
const SLATE := Color("736655")
const TRIM := Color("988771")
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
var _masonry := ShaderMaterial.new()
var _flame := ShaderMaterial.new()
var _lantern: SpotLight3D
static var _grain: ImageTexture
static var _cracks: ImageTexture


func _init() -> void:
	if not _grain:
		var noise := FastNoiseLite.new()
		noise.seed = 1873
		noise.frequency = 0.052
		noise.fractal_gain = 0.65
		var grain := noise.get_seamless_image(512, 512)
		grain.generate_mipmaps()
		_grain = ImageTexture.create_from_image(grain)
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		noise.frequency = 0.019
		var cracks := noise.get_seamless_image(512, 512)
		cracks.generate_mipmaps()
		_cracks = ImageTexture.create_from_image(cracks)
	_masonry.shader = MASONRY
	_masonry.set_shader_parameter("grain", _grain)
	_masonry.set_shader_parameter("cracks", _cracks)
	_flame.shader = FLAME
	_flame.set_shader_parameter("grain", _grain)


func build(room: Room, room_seed: int, stairs: Vector2, is_exit: bool, depth := 0, chamber := false) -> void:
	for child in get_children():
		child.free()
	_fires.clear()
	_bounds.clear()
	_obstacles.clear()
	_treads.clear()
	_time = 0.0
	_depth = depth
	_masonry.set_shader_parameter("depth", depth)
	_flame.set_shader_parameter("cold", depth == SALT)
	# Der Mobile-Renderer kann pro Mesh acht Punktlichter darstellen.
	# Der breite Lichtkegel des Pilgers lässt diese Plätze für die Feuer frei.
	_lantern = SpotLight3D.new()
	_lantern.name = "Lantern"
	_lantern.light_color = Color("ffe0b4")
	_lantern.light_energy = 2.85
	_lantern.spot_range = 5.2
	_lantern.spot_angle = 72.0
	_lantern.spot_angle_attenuation = 0.6
	_lantern.basis = Basis.looking_at(Vector3(0.75, -2.45, -0.45))
	add_child(_lantern)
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
	_foundations(room)
	_wall_lights(room)
	_batch()
	_obstacle_models(room)
	if depth == SALT:
		_salt_veins(room)
	elif depth == FOUNDRY:
		_casting_channels()
		if is_exit and stairs.is_finite() and not chamber:
			_bell(Vector3(stairs.x, 1.8, Room.BOUNDS.position.y + 0.32))


func _foundations(room: Room) -> void:
	var blocks := PackedVector4Array()
	for rect: Rect2 in room.pillars + room.walls:
		_wall_base(rect)
		blocks.append(Vector4(rect.get_center().x, rect.get_center().y, rect.size.x * 0.5, rect.size.y * 0.5))
	while blocks.size() < 3:
		blocks.append(Vector4(30, 30, 0, 0))
	_masonry.set_shader_parameter("blocks", blocks)


func _wall_lights(room: Room) -> void:
	for side: int in [-1, 1]:
		var left := Vector3(-7.6, 1.65, 0 if _chamber and side == 1 else side * 4)
		var back := Vector3(side * 4, 1.65, -6.6)
		if _depth == 0:
			_brazier(left)
			_brazier(back)
		else:
			_light(left)
			_light(back)
	for wall in room.walls:
		var z := wall.end.y - 0.45 if wall.position.y < 0 else wall.position.y + 0.45
		_brazier(Vector3(wall.get_center().x, 0.7, z))


func _landmark(room: Room) -> Rect2:
	var best := room.pillars[0]
	for rect in room.pillars:
		# Die Lore benötigt lange Schienen. Für den Tiegel eine seitliche
		# Position wählen, damit er den Blick auf die Raummitte frei lässt.
		if _depth == SALT and rect.size.x > best.size.x:
			best = rect
		if _depth == FOUNDRY:
			var p := rect.get_center()
			var current := best.get_center()
			if absf(p.x - p.y) > absf(current.x - current.y):
				best = rect
	return best


func _obstacle_models(room: Room) -> void:
	var feature := _landmark(room)
	for rect in room.pillars:
		var pivot := Vector3(rect.get_center().x, 0, rect.get_center().y)
		var landmark := rect == feature and not _chamber
		if landmark:
			match _depth:
				0: Tomb.sarcophagus(self, pivot)
				SALT: Mine.cart(self, pivot)
				FOUNDRY: Foundry.pour(self, pivot)
		else:
			_pillar(rect.get_center())
		var group := _obstacle(rect)
		if landmark:
			group.name = ["Sarcophagus", "Minecart", "Ladle"][_depth]
			var glow := Vector3(-0.18, 1.28, 0.9) if _depth == FOUNDRY else Vector3(0.8, 1.65, 1.18)
			_light(pivot + glow, group, 0.43 if _depth == 0 else 0.91)
		# Um die Mitte skalieren, damit der Aufbau über seinem Kollisionssockel bleibt.
		group.scale = Vector3(rect.size.x, 1.5, rect.size.y) / 1.5
		group.position = pivot - group.scale * pivot
		_obstacles.append(group)
	for rect in room.walls:
		_partition(rect)
		_obstacles.append(_obstacle(rect))


func _obstacle(rect: Rect2) -> MultiMeshInstance3D:
	# Die Grundfläche kommt aus der Wegsuche, die Höhe aus den gedrehten
	# Bauteilen. Ein Blickstrahl oberhalb der Lore darf sie nicht ausblenden.
	var cube := AABB(-Vector3.ONE * 0.5, Vector3.ONE)
	var height := 0.0
	for placement in _boxes:
		height = maxf(height, (placement * cube).end.y)
	var corner := Vector3(rect.position.x, 0, rect.position.y)
	_bounds.append(AABB(corner, Vector3(rect.size.x, height, rect.size.y)).grow(0.25))
	return _batch()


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


func reveal(points: Array[Vector3], camera_direction: Vector3, actors := 0) -> void:
	_lantern.visible = actors > 0
	if actors:
		_lantern.position = points[0] + Vector3(-0.75, 2.45, 0.45)
	var feet := PackedVector2Array()
	for i in 3:
		feet.append(Vector2(points[i].x, points[i].z) if i < actors else Vector2(30, 30))
	_masonry.set_shader_parameter("feet", feet)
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
		_fires[i].light_energy = _fires[i].light_specular * (5.0 + 0.45 * sin(t) + 0.29 * sin(t * 3.4))


func _floor(room: Room) -> void:
	var bounds := Room.BOUNDS
	var tile: Color = [Color("706453"), Color("435353"), Color("544a42")][_depth]
	if _depth == SALT:
		_box(Vector3(0, -0.28, 0), Vector3(bounds.size.x, 0.55, bounds.size.y), tile)
		_mine_track(room)
		_scree(room)
		return
	_box(Vector3(0, -0.38, 0), Vector3(bounds.size.x, 0.55, bounds.size.y), Color("101825"))
	var rows := 14 if _depth == FOUNDRY else 21
	var breadth := bounds.size.y / rows
	for row in rows:
		var z := bounds.position.y + row * breadth
		var x := bounds.position.x
		while x < bounds.end.x - 0.001:
			var width := 1.6 if _rng.randf() < 0.25 and x + 1.6 <= bounds.end.x else 0.8
			if _depth == FOUNDRY:
				width = 2.0
				if absf(z + 0.5) > 4.5 or absf(x + 1) > 5.0:
					_grate(Vector3(x + 1, 0, z + 0.5))
			var tone := _rng.randf_range(0.72, 1.10)
			_box(Vector3(x + width * 0.5, -0.083, z + breadth * 0.5), Vector3(width - 0.018, 0.16, breadth - 0.017),
				tile * tone)
			x += width
	if _depth == 0:
		_inlay(room.pillars[0].get_center())
		for door in room.doors:
			_runner(Vector2(door))
	_scree(room)


func _scree(room: Room) -> void:
	# Loser Bruch liegt vor allem an den Rändern und flach unter den Markierungen.
	for i in 44:
		var edge := Vector2.from_angle(_rng.randf() * TAU)
		edge /= maxf(absf(edge.x), absf(edge.y))
		edge *= Room.BOUNDS.size * 0.5 - Vector2.ONE * (_rng.randf() ** 3 * 2.4 + 0.13)
		if absf(edge.x) < 1.3 or absf(edge.y) < 1.3:
			continue
		var color := TRIM.darkened(_rng.randf_range(0.13, 0.65))
		for j in 9:
			var p := edge + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.05, 0.57)
			if not Room.BOUNDS.has_point(p) or p.distance_to(_stair_center) < 1.5:
				continue
			var size := _rng.randf_range(0.02, 0.1)
			var thickness := 0.015 if room.walkable(p) else size
			_box(Vector3(p.x, 0, p.y), Vector3(size, thickness, size * 1.7), color, _rng.randf() * PI)


func _runner(axis: Vector2) -> void:
	var frame := Basis(Vector3.UP, atan2(-axis.x, -axis.y))
	var border := Vector3(axis.x * 8, 0, axis.y * 7)
	var center := border + frame.z * 1.38
	_stone(center, Vector3(1.34, 0.006, 2.66), Color("762331"), frame)
	for side: int in [-1, 1]:
		_stone(center + frame * Vector3(side * 0.56, 0.005, 0), Vector3(0.04, 0.002, 2.66), BRASS, frame)
	for i in 16:
		var end := center + frame * Vector3(-0.61 + i * 0.082, 0, 1.34)
		_stone(end, Vector3(0.042, 0.005, _rng.randf_range(0.08, 0.32)), BRASS, frame)


func _mine_track(room: Room) -> void:
	# Schienen liegen bündig im Boden und folgen dem begehbaren Korridor.
	var start := Vector2(-7.4, 0)
	for finish in room.path(start, Vector2(7.4, 0)):
		var length := start.distance_to(finish)
		var frame := Basis(Vector3.UP, atan2(finish.x - start.x, finish.y - start.y))
		var base := Vector3(start.x, 0, start.y)
		for i in ceili(length / 0.56):
			var cross := base + frame.z * (0.18 + i * 0.56)
			_stone(cross, Vector3(1.06, 0.006, 0.16), Color("8c603f"),
				frame * Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05)))
		for side: int in [-1, 1]:
			var rail := base + frame * Vector3(0.33 * side, 0.007, length * 0.5)
			_stone(rail, Vector3(0.105, 0.006, length), IRON, frame)
			_stone(rail + Vector3.UP * 0.005, Vector3(0.048, 0.004, length), Color("aaa597"), frame)
		start = finish


func _grate(center: Vector3) -> void:
	# Vernietete Randplatten mit schmalen Lüftungsschlitzen.
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			_box(center + Vector3(side * 0.89, 0, end * 0.39), Vector3(0.075, 0.013, 0.075), COPPER, PI / 4)
	if _rng.randf() < 0.28:
		for i in range(-3, 4):
			_box(center + Vector3.RIGHT * i * 0.16, Vector3(0.09, 0.004, 0.54), Color("101321"))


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
func _salt_veins(room: Room) -> void:
	for block in room.pillars:
		for i in 7:
			var angle := TAU * i / 7.0
			var start := block.get_center()
			for j in 9:
				angle += _rng.randf_range(-0.49, 0.49)
				var finish := start + Vector2.from_angle(angle) * _rng.randf_range(0.2, 0.46)
				if not Room.BOUNDS.has_point(finish) or absf(finish.y) < 0.5:
					break
				var mid := (start + finish) * 0.5
				_box(Vector3(mid.x, 0, mid.y), Vector3(start.distance_to(finish), 0.004, 0.06 - j * 0.006),
					ICE.darkened(0.32), -angle)
				start = finish
	if not _boxes.is_empty():
		_shine("SaltVeins", ICE, 0.13)


func _salt_rock(center: Vector3, frame: Basis, span: Vector3, color: Color) -> void:
	# Schräg gebrochene Felsen bleiben selbst an Türen im vorgegebenen Volumen.
	var cut := Basis.from_euler(Vector3(_rng.randf_range(-0.52, 0.52),
		_rng.randf_range(-0.85, 0.85), _rng.randf_range(-0.82, 0.82)))
	var extent := cut.x.abs() + cut.y.abs() + cut.z.abs()
	_stone(center, Vector3.ONE, color, frame * Basis.from_scale(span / extent) * cut)


func _salt_cliff(origin: Vector3, frame: Basis, at_door: bool) -> void:
	var rise := _rng.randf_range(1.55, 4.95)
	var width := 0.96 if at_door else _rng.randf_range(1.65, 2.66)
	var depth := _rng.randf_range(1.55, 3.05)
	_stone(origin + frame * Vector3(0, 0.53, -0.82), Vector3(1, 1.06, 1.2), IRON, frame)
	_salt_rock(origin - frame.z * depth * 0.54 + Vector3.UP * rise * 0.45, frame,
		Vector3(width, rise, depth), Color("284158"))
	for i in 4:
		var height := rise * _rng.randf_range(0.34, 0.78)
		var shift := _rng.randf_range(-0.22, 0.22)
		var point := origin + frame * Vector3(shift, height * 0.44, -0.65 + i * 0.10)
		var tint := Color("304956").lightened(_rng.randf_range(0.0, 0.18))
		_salt_rock(point, frame, Vector3(width - 2 * absf(shift), height, 1.32 - i * 0.2), tint)


func _mine_edge(origin: Vector3, frame: Basis, length: int, jamb: int) -> void:
	for i in length:
		_salt_cliff(origin + frame.x * (i + 0.5), frame, i == jamb or i + 1 == jamb)
	var spans := roundi(length / 5.5)
	var spacing := float(length) / spans
	for i in spans:
		var center := origin + frame.x * ((i + 0.5) * spacing)
		var side := 1 if _rng.randf() > 0.5 else -1
		_mine_support(center - frame.x * side * 1.09, frame, spacing - 2.34)
		_crystals(center + frame.x * side * (spacing * 0.5 - 1.1), frame)


func _mine_support(origin: Vector3, frame: Basis, width: float) -> void:
	var height := _rng.randf_range(2.14, 3.08)
	var top := origin + frame * Vector3(0, height, -0.08)
	var half := width * 0.5 - 0.36
	_stone(top, Vector3(width, 0.33, 0.49), Color("a46a3c"), frame)
	for side: int in [-1, 1]:
		var joint := top + frame.x * side * half
		var post := frame * Basis(Vector3.BACK, side * _rng.randf_range(0.018, 0.067))
		_stone(joint - post.y * height * 0.5, Vector3(0.31, height, 0.34), Color("805132"), post)
		var brace := joint + frame * Vector3(-side * 0.35, -0.43, 0.08)
		_stone(brace, Vector3(0.2, 1.09, 0.21), Color("a46a3c"), frame * Basis(Vector3.BACK, side * 0.83))
		for y: float in [0.35, height - 0.36]:
			_stone(joint - post.y * y, Vector3(0.36, 0.12, 0.39), IRON, post)
		for i in 3:
			_stone(joint + frame.x * (i - 1) * 0.087, Vector3(0.064, 0.39, 0.53), Color("d3a768"), frame)
	# Durchhängendes Hanfseil mit einer Grubenlampe am tiefsten Punkt.
	var sag := _rng.randf_range(0.48, 0.91)
	var start := top + frame * Vector3(-half, 0, 0.22)
	for i in range(1, 9):
		var t := i * 0.25 - 1.0
		var end := top + frame * Vector3(t * half, (t * t - 1.0) * sag, 0.22)
		var piece := end - start
		var angle := atan2(piece.y, piece.dot(frame.x))
		_stone(start.lerp(end, 0.5), Vector3(piece.length() + 0.02, 0.055, 0.055),
			Color("d3a768"), frame * Basis(Vector3.BACK, angle))
		start = end
	var lamp := top + frame * Vector3(0, -sag - 0.23, 0.22)
	_stone(lamp, Vector3(0.21, 0.37, 0.19), EMBER, frame)
	for y: float in [-0.2, 0.2]:
		_stone(lamp + Vector3.UP * y, Vector3(0.34, 0.09, 0.28), IRON, frame)


func _crystals(origin: Vector3, frame: Basis) -> void:
	var size := _rng.randf_range(2.3, 3.75)
	var count := _rng.randi_range(5, 8)
	for i in count:
		var spread := 2.0 * i / (count - 1) - 1.0
		var rise := size * (1.0 - 0.62 * absf(spread)) * _rng.randf_range(0.56, 1.0)
		var axis := frame * Basis(Vector3.BACK, -spread * 0.35 + _rng.randf_range(-0.05, 0.05))
		var base := origin + frame * Vector3(spread * 0.16, 0.1, -0.13 + absf(spread) * 0.18)
		_salt_shard(base, axis, rise, _rng.randf_range(0.24, 0.43))


func _salt_shard(base: Vector3, axis: Basis, rise: float, width: float) -> void:
	var center := base + axis.y * rise * 0.5
	var tint := ICE.darkened(_rng.randf_range(0.02, 0.35))
	_stone(center, Vector3(width, rise, width * 0.72), tint, axis)
	_stone(base + axis.y * rise, Vector3(width * 0.707, width * 0.707, width * 0.72),
		tint.lightened(0.42), axis * Basis(Vector3.BACK, PI / 4))
	_stone(center + axis * Vector3(-0.28, 0, 0.36) * width, Vector3(0.04, rise, 0.012), ICE, axis)


func _furnace(origin: Vector3, frame: Basis) -> void:
	var stack := _rng.randf_range(3.6, 4.55)
	_stone(origin + frame * Vector3(0, stack * 0.5, -0.32), Vector3(1.06, stack, 0.48), SLATE, frame)
	for y: float in [stack - 0.16, 2.75, 0.42]:
		_stone(origin + frame * Vector3(0, y, -0.24), Vector3(1.28, 0.16, 0.59), COPPER, frame)
	_stone(origin + frame * Vector3(0, 1.42, -0.17), Vector3(1.72, 2.04, 0.45), TRIM, frame)
	for side: int in [-1, 1]:
		var flank := origin + frame * Vector3(0.64 * side, 2.47, -0.17)
		_stone(flank, Vector3(0.62, 0.56, 0.45), TRIM, frame * Basis(Vector3.BACK, -side * 0.82))
	var mouth := origin + frame * Vector3(0, 1.17, 0.07)
	_stone(mouth, Vector3(1.45, 1.38, 0.09), IRON, frame)
	_stone(mouth + frame.z * 0.05, Vector3(1.25, 1.16, 0.04), EMBER, frame)
	for i in range(-2, 3):
		var tilt := _rng.randf_range(-0.08, 0.08)
		_stone(mouth + frame * Vector3(i * 0.26, 0, 0.09), Vector3(0.13, 1.28, 0.08),
			IRON, frame * Basis(Vector3.BACK, tilt))
	# Glut bricht durch die gesprungene Haube.
	var crack := origin + frame * Vector3(_rng.randf_range(-0.36, 0.36), 1.86, 0.064)
	for turn: float in [0.61, -0.84, 0.39]:
		var axis := frame * Basis(Vector3.BACK, turn)
		_stone(crack + axis.y * 0.12, Vector3(0.06, 0.28, 0.04), EMBER, axis)
		crack += axis.y * 0.24


func _casting_mould(origin: Vector3, frame: Basis) -> void:
	var links := _rng.randi_range(4, 8)
	var top := origin + frame * Vector3(0, 3.17, -0.04)
	for i in links:
		var link := top - Vector3.UP * i * 0.18
		if i % 2:
			_stone(link, Vector3(0.06, 0.26, 0.17), SLATE, frame)
		else:
			_stone(link, Vector3(0.18, 0.25, 0.06), TRIM, frame)
			_stone(link + frame.z * 0.035, Vector3(0.08, 0.15, 0.02), IRON, frame)
	var mould := top - Vector3.UP * (links * 0.18 + 0.5)
	_stone(mould, Vector3(1.13, 1.24, 0.32), COPPER, frame)
	# Der Abdruck der Glocke weitet sich zum Schlagring hin.
	for i in 4:
		var inset := mould + frame * Vector3(0, 0.31 - i * 0.21, 0.16)
		_stone(inset, Vector3(0.36 + i * i * 0.062, 0.22, 0.03), IRON, frame)
	for side: int in [-1, 1]:
		_stone(mould + Vector3.UP * side * 0.56, Vector3(1.28, 0.12, 0.39), SLATE, frame)


func _casting_channels() -> void:
	# Begehbare Roststege über den beiden Rinnen lassen die Hallenmitte frei.
	for side: int in [-1, 1]:
		var center := Vector3(side * 4.35, 0, 0)
		_box(center, Vector3(0.61, 0.004, 13.9), IRON)
		_box(center + Vector3.UP * 0.004, Vector3(0.41, 0.005, 13.9), EMBER)
		for i in 64:
			var p := center + Vector3(0, 0.01, (i - 31.5) * 0.217)
			_box(p, Vector3(0.64, 0.009, 0.153 if i % 8 else 0.2), IRON)
			if i % 8 == 0:
				for edge: int in [-1, 1]:
					_box(p + Vector3(0.31 * edge, 0.006, 0), Vector3(0.1, 0.009, 0.15), COPPER)
	var grates := _batch()
	grates.name = "CastingChannels"
	grates.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _shine(label: String, color: Color, strength: float) -> void:
	var group := _batch()
	group.name = label
	var material := StandardMaterial3D.new()
	group.multimesh.mesh.material = material
	material.vertex_color_use_as_albedo = true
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
			_foreground(start, Basis(Vector3.UP, angle), width)
	if opened:
		_portal(center, angle, tall)


func _foreground(start: Vector3, frame: Basis, width: int) -> void:
	if _depth == SALT:
		for i in width * 4:
			var p := start + frame * Vector3((i + 0.5) * 0.25, 0.09, -0.74)
			var h := _rng.randf_range(0.43, 1.08)
			var span := 0.25 if i == 0 or i == width * 4 - 1 else 0.73
			_salt_rock(p, frame, Vector3(span, h, _rng.randf_range(0.74, 1.6)),
				TRIM.darkened(_rng.randf_range(0.1, 0.7)))
	elif _depth == FOUNDRY:
		# Hinter der Brüstung ist der Höhenunterschied zum flüssigen Erz sichtbar.
		var center := start + frame.x * width * 0.5
		_stone(center + frame * Vector3(0, -0.74, -1.32), Vector3(width, 0.18, 1.8), EMBER, frame)
		_stone(center + frame * Vector3(0, -0.23, -0.28), Vector3(width, 0.72, 0.49), IRON, frame)
		for i in width:
			var beam := start + frame * Vector3(i + 0.5, -0.4, -1.13)
			_stone(beam, Vector3(0.17, 0.22, 1.83), IRON, frame)
			_stone(beam + frame * Vector3(0, 0.48, 0.64), Vector3(0.23, 0.8, 0.23), COPPER, frame)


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
		if _depth == 0:
			_arch(origin + frame * Vector3(0, 2.45, -0.18), frame, 1.22, BRASS)
		else:
			_stone(origin + frame * Vector3(0, 2.69, -0.18), Vector3(3.12, 0.38, 0.77),
				Color("a46a3c") if _depth == SALT else COPPER, frame)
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
	var frame := Basis(Vector3.UP, angle)
	_stone(origin + frame * Vector3(length * 0.5, 0.17, -0.42), Vector3(length, 0.34, 0.9),
		IRON, frame)
	if _depth == SALT:
		_mine_edge(origin, frame, length, jamb)
		return
	for i in length:
		var anchor := origin + frame.x * (i + 0.5)
		if _chamber and is_equal_approx(anchor.x, YOKE.x) and absf(anchor.z - YOKE.z) < 2.0:
			continue
		_stone(anchor + frame * Vector3(0, 1.8, -0.65), Vector3(1, 3.6, 0.6), IRON, frame)
		_stone(anchor + frame * Vector3(0, 0.28, -0.36), Vector3(0.99, 0.22, 0.87), TRIM, frame)
		if _depth == FOUNDRY:
			_stone(anchor + frame * Vector3(0, 3.36, -0.21), Vector3(1, 0.26, 0.5), SLATE, frame)
		else:
			var cap := _rng.randf_range(3.55, 3.77)
			_stone(anchor + frame * Vector3(0, cap, -0.44), Vector3(0.99, 0.37, 0.96), SLATE, frame)
	# Bei ungerader Länge bleibt der schmale Streifen am Türpfosten frei.
	var first := length % 2 if jamb == 0 else 0
	var pattern := _rng.randi_range(0, 2)
	for i in range(first, length - 1, 2):
		var niche := origin + frame.x * (i + 1)
		if _chamber and is_equal_approx(niche.x, YOKE.x) and absf(niche.z - YOKE.z) < 2.0:
			continue
		pattern = (pattern + 1) % 3
		if _depth == FOUNDRY:
			# Hinter der Glocke am Treppenausgang bleibt die Wand zurückgesetzt.
			if _stair_center.y < 0 and is_equal_approx(niche.z, Room.BOUNDS.position.y) \
					and absf(niche.x - _stair_center.x) < 1.95:
				continue
			for side: int in [-1, 1]:
				var post := niche + frame * Vector3(side * 0.91, 1.8, -0.14)
				_stone(post, Vector3(0.14, 3.0, 0.45), SLATE, frame)
				_stone(post + frame * Vector3(-side * 0.31, 1.09, 0.08), Vector3(0.17, 1, 0.26),
					TRIM, frame * Basis(Vector3.BACK, side * 0.8))
			if pattern == 0:
				_furnace(niche, frame)
			else:
				_casting_mould(niche, frame)
		else:
			_grave(niche, frame, pattern)


func _grave(origin: Vector3, frame: Basis, pattern: int) -> void:
	# Zwei Kreisbögen mit versetzten Mittelpunkten bilden einen Spitzbogen.
	for side: int in [-1, 1]:
		var post := origin + frame * Vector3(0.87 * side, 1.15, -0.12)
		_stone(post, Vector3(0.18, 1.68, 0.39), SLATE, frame)
		_stone(post + Vector3.UP * 0.76, Vector3(0.25, 0.15, 0.5), TRIM, frame)
		for j in 4:
			var a := (j + 0.5) * 0.273
			var rib := Vector3(side * (cos(a) * 1.62 - 0.75), 1.96 + sin(a) * 1.62, -0.12)
			_stone(origin + frame * rib, Vector3(0.23, 0.43, 0.43),
				SLATE.lightened(j * 0.045), frame * Basis(Vector3.BACK, side * a))
	if pattern == 0:
		var banner := origin + frame * Vector3(0, 1.78, -0.21)
		_stone(banner, Vector3(0.9, 2.04, 0.05), _banner, frame)
		for side: int in [-1, 1]:
			_stone(banner + frame * Vector3(0.36 * side, 0, 0.03), Vector3(0.03, 2.03, 0.02), BRASS, frame)
		_stone(banner + frame.z * 0.035, Vector3(0.43, 0.43, 0.025), BRASS,
			frame * Basis(Vector3.BACK, PI / 4))
		_stone(banner + frame.z * 0.05, Vector3(0.06, 1.48, 0.04), BRASS, frame)
		return
	var broken := pattern == 2
	var slab := origin + frame * Vector3(0, 1.31, -0.2)
	if broken:
		_stone(slab + Vector3.UP * 0.75, Vector3(1.16, 0.32, 0.2), SLATE, frame)
		_stone(slab + frame * Vector3(-0.33, -0.18, 0.1), Vector3(0.56, 1.46, 0.22),
			SLATE, frame * Basis(Vector3.BACK, -0.29))
		_stone(slab + frame * Vector3(-0.1, -0.63, 0.21), Vector3(0.79, 0.36, 0.16),
			TRIM, frame * Basis(Vector3.BACK, -0.24))
	else:
		_stone(slab, Vector3(1.16, 1.82, 0.2), SLATE, frame)
		var head := slab + frame * Vector3(0, 0.65, 0.11)
		_stone(head, Vector3(0.32, 0.36, 0.18), TRIM, frame * Basis(Vector3.BACK, PI / 4))
		_stone(head - Vector3.UP * 0.69, Vector3(0.54, 0.91, 0.13), TRIM, frame)
		for side: int in [-1, 1]:
			var arm := head + frame * Vector3(0.18 * side, -0.48, 0.09)
			_stone(arm, Vector3(0.12, 0.58, 0.1), SLATE, frame * Basis(Vector3.BACK, -side * 0.66))
	for i in (2 if broken else 3):
		var height := _rng.randf_range(0.14, 0.39)
		var foot := origin + frame * Vector3(0.45 - i * 0.14, 0.39, 0.06)
		_stone(foot + Vector3.UP * height * 0.5, Vector3(0.09, height, 0.09), Color("eed9a3"), frame)
		_stone(foot + Vector3.UP * (height + 0.06), Vector3(0.06, 0.13, 0.06), EMBER, frame)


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
	if _depth == SALT:
		_salt_stack(Vector3(p.x, 0, p.y))
		return
	if _depth == FOUNDRY:
		_crucible(Vector3(p.x, 0, p.y))
		return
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


func _salt_stack(base: Vector3) -> void:
	_salt_rock(base + Vector3.UP * 0.74, Basis.IDENTITY, Vector3(1.5, 1.41, 1.5), IRON)
	for i in 9:
		var offset := Vector3(_rng.randf_range(-0.41, 0.41), 0.0, _rng.randf_range(-0.41, 0.41))
		var height := _rng.randf_range(0.68, 2.22)
		var span := Vector3(1.5 - 2 * absf(offset.x), height, 1.5 - 2 * absf(offset.z))
		var tint := Color("30536c").lightened(_rng.randf_range(0.0, 0.17))
		_salt_rock(base + offset + Vector3.UP * height * 0.52, Basis.IDENTITY, span, tint)
	var turn := _rng.randf_range(-0.8, 0.8)
	for i in range(-2, 3):
		var axis := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, -0.095 * i)
		var foot := base + Vector3.UP * 0.55 + axis.x * i * 0.09
		var rise := _rng.randf_range(2.24, 2.7) - 0.55 * absi(i)
		_salt_shard(foot, axis, rise, 0.45 - 0.07 * absi(i))


func _crucible(base: Vector3) -> void:
	# Durchbrochene Ofenwand und umlaufende eiserne Spannbänder.
	_box(base + Vector3.UP * 1.38, Vector3(0.73, 2.0, 0.73), EMBER, PI / 4)
	for i in 8:
		var frame := Basis(Vector3.UP, i * PI / 4)
		var rim := base + frame.z * 0.57
		_stone(rim + Vector3.UP * 1.44, Vector3(0.36, 2.2, 0.17), SLATE, frame)
		_stone(rim + Vector3.UP * 1.66 + frame.z * 0.09, Vector3(0.09, 0.73, 0.02), EMBER, frame)
		for y: float in [0.51, 1.09, 2.22, 2.51]:
			_stone(rim + Vector3.UP * y, Vector3(0.56, 0.12, 0.25), COPPER, frame)
			_stone(rim + Vector3.UP * y + frame.z * 0.14, Vector3.ONE * 0.075, TRIM, frame)
		var crown := rim + Vector3.UP * (2.76 if i % 2 else 2.92)
		_stone(crown, Vector3(0.45, 0.76, 0.17), IRON, frame * Basis(Vector3.RIGHT, -0.22))
	_box(base + Vector3.UP * 2.74, Vector3(0.67, 0.12, 0.67), EMBER, PI / 4)
	for i in range(-1, 2):
		_box(base + Vector3(i * 0.22, 2.85, 0), Vector3(0.075, 0.11, 1.01), IRON)


func _partition(rect: Rect2) -> void:
	for i in int(rect.size.y):
		var z := rect.position.y + i + 0.5
		if absf(z - 1.0) < 2:
			continue
		var base := Vector3(rect.get_center().x, 0, z)
		if _depth == SALT:
			for j in 3:
				var height := _rng.randf_range(0.42, 1.28)
				var center := base + Vector3(0, 0.33 + height / 2, (j - 1) * 0.33)
				_stone(center, Vector3(0.53, height, 0.32), ICE.darkened(j * 0.14 + 0.23),
					Basis(Vector3.RIGHT, 0.12))
			continue
		if _depth == FOUNDRY:
			_box(base + Vector3.UP * 0.9, Vector3(0.44, 1.18, 0.22), IRON)
			for y: float in [0.47, 1.4]:
				_box(base + Vector3.UP * y, Vector3(0.43, 0.15, 1.0), COPPER)
			for side: int in [-1, 1]:
				_stone(base + Vector3(0, 0.93, 0.25 * side), Vector3(0.26, 1.01, 0.12),
					TRIM, Basis(Vector3.RIGHT, 0.49 * side))
			continue
		for j in 3:
			_box(Vector3(rect.get_center().x, 0.55 + j * 0.44, z), Vector3(0.6, 0.427, 0.98),
				TRIM if j == 2 else SLATE)
		_box(Vector3(rect.get_center().x, 1.23, z), Vector3(0.64, 0.06, 0.99), BRASS)
		_box(Vector3(rect.get_center().x, 1.67, z), Vector3(0.72, 0.1, 0.98), SLATE)


func guide_to(target: Vector2) -> void:
	var shaft := SpotLight3D.new()
	shaft.name = "Guide"
	add_child(shaft)
	shaft.position = Vector3(target.x * 0.3, 5.4, target.y * 0.3)
	shaft.look_at_from_position(shaft.position, Vector3(target.x, 0, target.y), Vector3.BACK)
	shaft.light_color = [Color("ffdbaa"), Color("c2fbff"), Color("ffaf5e")][_depth]
	shaft.spot_range = 11.0
	shaft.spot_angle = 24.0
	shaft.light_energy = 21.0


func _light(point: Vector3, parent: Node3D = self, strength := 1.0) -> void:
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = point
	light.light_color = [Color("ff993c"), Color("86cace"), Color("ff6524")][_depth]
	light.light_specular = strength
	light.omni_range = 3.85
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
	var flame := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.7, 1.95)
	sheet.material = _flame
	flame.mesh = sheet
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flame)
	flame.position = point + Vector3.UP * 0.41
	flame.basis = Basis.looking_at(Vector3(-12, -14, -12))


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
	batch.mesh = BoxMesh.new()
	batch.mesh.material = _masonry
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
