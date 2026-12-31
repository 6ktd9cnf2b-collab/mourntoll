extends Node3D

const Room = preload("res://game/room.gd")
const Hall = preload("res://game/hall.gd")
const Nightwood = preload("res://art/nightwood.gd")
const Wilderness = preload("res://art/wilderness.gd")
const Pumpworks = preload("res://art/pumpworks.gd")
const Gallery = preload("res://art/gallery.gd")
const Figure = preload("res://art/figure.gd")
const Pouch = preload("res://art/pouch.gd")
const FLAME = preload("res://art/flame.gdshader")
const Ashlar = preload("res://art/ashlar.gd")
const Relics = preload("res://art/relics.gd")
const Bell = preload("res://art/bell.gd")
const Tomb = preload("res://art/tomb.gd")
const Mine = preload("res://art/mine.gd")
const Foundry = preload("res://art/foundry.gd")
const Architecture = preload("res://art/architecture.gd")
const Outcrop = preload("res://art/outcrop.gd")
const SLATE := Color("736655")
const TRIM := Color("988771")
const IRON := Color("232835")
const BRASS := Color("ad7942")
const EMBER := Color("ff802b")
const STEP := Vector3(1.7, 0.04, 0.3)
const STEPS := 7
const SALT := 1
const FOUNDRY := 2
const ICE := Color("71e4df")
const COPPER := Color("bd6945")
const YOKE := Vector3(-8.0, 3.42, 3.0)
const EXIT_YOKE := Vector3(0, 2.67, Room.BOUNDS.position.y + 0.32)
const RING_TIME := 2.4
const LIGHT_OFFSET := Vector3(-1.32, 3.2, 0.58)
const ATTACK_OFFSET := Vector3(2.15, 2.64, -0.78)
const FADE_OUT := 0.12
const FADE_IN := 0.22
const SECTION_SIZE := 4.0

# Die Shader selbst halten, solange die Räume für die Reise bereitstehen.
var _shaders: Dictionary[Shader, RID] = {}
var _depth := 0
var _area := Room.BOUNDS
var _hall: Hall
var _land: Wilderness
var _chamber := false
var _swing := 0.0
var _great_bell: Node3D
var _clapper: Node3D
var _bronze: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _boxes: Array[Transform3D] = []
var _colors: Array[Color] = []
var _obstacles: Array[MultiMeshInstance3D] = []
var _spans: Dictionary[MultiMeshInstance3D, Array] = {}
var _fades: Dictionary[Node3D, float] = {}
var _view_points: Array[Vector3] = []
var _view_direction := Vector3.INF
var _actor_count := -1
var _fading := false
var _bounds: Array[AABB] = []
var _fires: Array[OmniLight3D] = []
var braziers: Array[Vector3] = []
var _loot: Node3D
var _stair_center := Vector2.INF
var _treads: Array[AABB] = []
var _time := 0.0
var _masonry := Ashlar.material()
var _cover := Ashlar.material(preload("res://art/obstacle.gdshader"))
var _flame := ShaderMaterial.new()
var _lantern: SpotLight3D
var _attack_light: SpotLight3D
static var _ashlar: ArrayMesh


func _init() -> void:
	if not _ashlar:
		_ashlar = Ashlar.build()
	_flame.shader = FLAME
	_flame.set_shader_parameter("grain", Ashlar.grain())


func _ready() -> void:
	# Erst das Titelbild zeigen. Danach kann Metal die übrigen Shader
	# schon vorbereiten, während der Spieler noch im Dorf ist.
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame
	for file in ResourceLoader.list_directory("res://art"):
		if file.ends_with(".gdshader"):
			var shader: Shader = load("res://art/" + file)
			_shaders[shader] = shader.get_rid()


func build(room: Room, room_seed: int, stairs: Vector2, is_exit: bool, depth := 0, chamber := false) -> void:
	for child in get_children():
		child.free()
	_fires.clear()
	braziers.clear()
	_bounds.clear()
	_obstacles.clear()
	_spans.clear()
	_fades.clear()
	_actor_count = -1
	_treads.clear()
	_time = 0.0
	_depth = depth
	_area = room.bounds
	_hall = room.hall
	_land = null
	for surface in [_masonry, _cover]:
		surface.set_shader_parameter("half_room", _area.size * 0.5)
		surface.set_shader_parameter("depth", depth)
		surface.set_shader_parameter("shift", Vector2(room_seed % 37, room_seed % 13) * 0.091)
	_flame.set_shader_parameter("cold", depth == SALT)
	# Der Mobile-Renderer kann pro Mesh acht Punktlichter darstellen.
	# Der breite Lichtkegel des Pilgers lässt diese Plätze für die Feuer frei.
	_lantern = SpotLight3D.new()
	_lantern.name = "Lantern"
	_lantern.light_color = Color("ffe7c9")
	_lantern.light_energy = 3.95
	_lantern.spot_range = 8.0
	_lantern.spot_angle = 66.0
	_lantern.shadow_enabled = true
	# Die Architektur wirft Schatten im gerichteten Licht. Beim Mitwandern
	# durch Wände und Säulen wirft nur die Figurengruppe einen Schatten.
	_lantern.shadow_caster_mask = Figure.SHADOW_LAYER
	_lantern.shadow_blur = 2.0
	_lantern.shadow_normal_bias = 0.7
	_lantern.shadow_opacity = 0.74
	_lantern.spot_angle_attenuation = 0.85
	_lantern.basis = Basis.looking_at(-LIGHT_OFFSET)
	add_child(_lantern)
	_chamber = chamber
	_great_bell = null
	_clapper = null
	_bronze = null
	_swing = 0.0
	_rng.seed = room_seed
	_stair_center = stairs
	_attack_light = null
	_loot = Node3D.new()
	add_child(_loot)
	if _hall and not _hall.expedition.is_empty():
		_treads.assign(_hall.treads)
		_foundations(room)
		match _hall.expedition:
			Hall.Expedition.GROVE: _land = Nightwood.new()
			Pumpworks.Mill.ID: _land = Pumpworks.new()
			_: _land = Wilderness.new()
		add_child(_land)
		_land.build(self, room, room_seed, is_exit)
		return
	_floor(room)
	for direction: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		_edge(direction, direction in room.doors)
	_wall_base(Rect2(_area.end, Vector2(0.5, 0.5)))
	if _hall:
		_treads.assign(_hall.treads)
		Gallery.floor_details(self, room)
	elif stairs.is_finite():
		_stairs(stairs, is_exit)
	if chamber and not _hall:
		_belfry()
	Relics.arrange(self, room, depth, room_seed)
	_foundations(room)
	_wall_lights(room)
	_static_batches()
	_obstacle_models(room)
	if _hall:
		Gallery.build(self, _hall, is_exit)
		_attack_light = SpotLight3D.new()
		_attack_light.name = "AttackLight"
		_attack_light.light_cull_mask = Figure.SHADOW_LAYER
		_attack_light.light_color = Color("ffe4bb")
		_attack_light.spot_range = 5.5
		_attack_light.spot_angle = 19.0
		_attack_light.basis = Basis.looking_at(-ATTACK_OFFSET)
		_attack_light.hide()
		add_child(_attack_light)
		if chamber:
			_belfry()
	if depth == SALT:
		_salt_veins(room)
	elif depth == FOUNDRY:
		_casting_channels()
		if not _hall and is_exit and stairs.is_finite() and not chamber:
			_bell(EXIT_YOKE + Vector3.RIGHT * stairs.x)


func sync_mill(mill: Pumpworks.Mill) -> void:
	if _land is Pumpworks:
		_land.sync(mill)


func turn_wheel(delta: float) -> void:
	if _land is Pumpworks and _land.wheel:
		_land.wheel.rotate_z(-0.74 * delta)


func _foundations(room: Room) -> void:
	var blocks := PackedVector4Array()
	var rubble := Architecture.Parts.new()
	for rect: Rect2 in room.pillars + room.walls:
		if _depth == SALT and rect in room.pillars:
			# Die niedrige Abbruchkante bleibt auch bei freier Sicht bestehen.
			var p := rect.get_center()
			_box(Vector3(p.x, 0.091, p.y), Vector3(rect.size.x, 0.18, rect.size.y), Color("4c4033"))
			Mine.rubble(rubble, _rng, rect)
		else:
			_wall_base(rect)
		blocks.append(Vector4(rect.get_center().x, rect.get_center().y, rect.size.x * 0.5, rect.size.y * 0.5))
	if not rubble.transforms.is_empty():
		rubble.build(self, Outcrop.mesh(), _masonry)
	while blocks.size() < 3:
		blocks.append(Vector4(30, 30, 0, 0))
	_masonry.set_shader_parameter("blocks", blocks)
	_cover.set_shader_parameter("blocks", blocks)


func _wall_lights(room: Room) -> void:
	for side: int in [-1, 1]:
		var left := Vector3(_area.position.x + 0.4, 1.65, 0 if _chamber and side == 1 else side * 4)
		var back := Vector3(side * 4, 1.65, _area.position.y + 0.4)
		if _depth == 0:
			# Die Halter sitzen hinter den Schalen in den Wandfugen.
			_box(left - Vector3(0.39, 0.42, 0), Vector3(0.82, 0.12, 0.14), IRON)
			_box(back - Vector3(0, 0.42, 0.39), Vector3(0.14, 0.12, 0.82), IRON)
			_brazier(left, not _hall or side == 1)
			_brazier(back, not _hall or side == -1)
		elif _hall:
			_light(left if side == 1 else back)
		else:
			_light(left)
			_light(back)
	for wall in room.walls:
		var z := wall.end.y - 0.45 if wall.position.y < 0 else wall.position.y + 0.45
		_brazier(Vector3(wall.get_center().x, 0.82, z))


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
		if _hall and _hall.final_arena:
			Foundry.cover(self, pivot)
		elif landmark:
			match _depth:
				0: Tomb.sarcophagus(self, pivot)
				SALT: Mine.cart(self, pivot)
				FOUNDRY: Foundry.pour(self, pivot)
		else:
			_pillar(rect.get_center())
		var group := _obstacle(rect)
		if _depth == SALT and not landmark:
			group.multimesh.mesh = Outcrop.mesh()
			group.set_instance_shader_parameter("ashlar", false)
		if landmark:
			group.name = ["Sarcophagus", "Minecart", "Ladle"][_depth]
			var glow: Vector3 = [Vector3(1.34, 2.45, 0.31), Vector3(0.8, 1.65, 1.18),
				Vector3(-0.18, 1.28, 0.9)][_depth]
			_light(pivot + glow, group, 0.25 if _depth == 0 else 0.91)
			if _depth == 0:
				var statue := Tomb.mourner(pivot, _cover)
				group.add_child(statue)
				var shape := statue.transform * statue.get_aabb()
				_bounds[-1] = _bounds[-1].merge(shape.grow(0.1))
		# Um die Mitte skalieren, damit der Aufbau über seinem Kollisionssockel bleibt.
		group.scale = Vector3(rect.size.x, 1.5, rect.size.y) / 1.5
		group.position = pivot - group.scale * pivot
		_obstacles.append(group)
	for rect in room.walls:
		_partition(rect)
		_obstacles.append(_obstacle(rect))


func _obstacle(rect: Rect2, bottom := 0.0, model_height := 0.0) -> MultiMeshInstance3D:
	# Die Grundfläche kommt aus der Wegsuche, die Höhe aus den gedrehten
	# Bauteilen. Ein Blickstrahl oberhalb der Lore darf sie nicht ausblenden.
	var cube := AABB(-Vector3.ONE * 0.5, Vector3.ONE)
	var height := model_height
	for placement in _boxes:
		height = maxf(height, (placement * cube).end.y)
	var corner := Vector3(rect.position.x, bottom, rect.position.y)
	_bounds.append(AABB(corner, Vector3(rect.size.x, height - bottom, rect.size.y)).grow(0.25))
	# Nur diese Aufbauten brauchen den Shader mit pixelweiser Ausblendung.
	var group := _batch()
	group.material_override = _cover
	return group


func set_loot(points: PackedVector2Array, items: Array = []) -> void:
	for child in _loot.get_children():
		child.free()
	for i in points.size():
		var point := points[i]
		var pouch := Pouch.new(items[i] if i < items.size() else null)
		pouch.position = Vector3(point.x, floor_height(point), point.y)
		_loot.add_child(pouch)


func floor_height(point: Vector2) -> float:
	if _hall:
		return _hall.floor_height(point)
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


func reveal(points: Array[Vector3], camera_direction: Vector3, actors := 0, delta := 0.0) -> void:
	if actors != _actor_count or points != _view_points:
		_contacts(points, actors)
		_actor_count = actors
		_view_points.assign(points)
	elif not _fading and camera_direction == _view_direction:
		return
	_view_direction = camera_direction
	_fading = false
	# Die Sockel bleiben sichtbar. Ein Aufbau weicht nur dann, wenn er eine
	# Figur oder deren Laufziel aus der Kameraperspektive verdeckt.
	for i in _obstacles.size():
		var group := _obstacles[i]
		var target := 0.0
		for point in points:
			if _bounds[i].intersects_segment(point, point + camera_direction) != null:
				target = 1.0
				break
		# Stützen stehen vor ihren Bögen in der Liste. Kein Bogen darf
		# sichtbar über einer bereits ausgeblendeten Stütze schweben.
		if _spans.has(group):
			for support in _spans[group]:
				target = maxf(target, _fades.get(support, 0.0))
		var current: float = _fades.get(group, 0.0)
		if current == target:
			continue
		# Beim Raumwechsel ist die neue Sicht im ersten Bild gültig.
		var duration := FADE_OUT if target > current else FADE_IN
		var amount := move_toward(current, target, delta / duration) if delta > 0 else target
		if amount != target:
			_fading = true
		_fades[group] = amount
		_fade(group, smoothstep(0.0, 1.0, amount))


func _contacts(points: Array[Vector3], actors: int) -> void:
	if actors != _actor_count:
		_lantern.visible = actors > 0
		if _land:
			_land.soil.set_shader_parameter("actors", mini(actors, 3))
		_masonry.set_shader_parameter("actor_count", mini(actors, 13))
		_cover.set_shader_parameter("actor_count", mini(actors, 13))
	if actors and (_actor_count <= 0 or points[0] != _view_points[0]):
		_lantern.position = points[0] + LIGHT_OFFSET
	# Die nächsten Kontakte erhalten das begrenzte Schattenbudget.
	# Die Reihenfolge für Sichtprüfung und Laufziele bleibt unberührt.
	var nearby := points.slice(0, actors)
	if actors > 13:
		var hero := points[0]
		nearby.sort_custom(func(a: Vector3, b: Vector3):
			return a.distance_squared_to(hero) < b.distance_squared_to(hero))
	var feet := PackedVector3Array(nearby)
	feet.resize(13)
	if _land:
		_land.soil.set_shader_parameter("feet", feet.slice(0, 3))
	_masonry.set_shader_parameter("feet", feet)
	_cover.set_shader_parameter("feet", feet)


func _fade(group: MultiMeshInstance3D, amount: float) -> void:
	group.visible = amount < 1.0
	group.set_instance_shader_parameter("fade_out", amount)
	for child in group.get_children():
		if child is Bell:
			# Glocke und Klöppel teilen ihr Bronzematerial nur miteinander.
			child.bronze.transparency = (BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
				if amount > 0 else BaseMaterial3D.TRANSPARENCY_DISABLED)
			child.bronze.albedo_color.a = 1.0 - amount
		elif child is GeometryInstance3D:
			child.set_instance_shader_parameter("fade_out", amount)
		elif child is SpotLight3D:
			child.light_energy = Gallery.LAMP_ENERGY * (1.0 - amount)


func silence() -> void:
	if _great_bell:
		_swing = 0.0
		_great_bell.rotation.z = 0.0
		_clapper.rotation.z = 0.0
		_bronze.emission_energy_multiplier = Bell.IDLE


func ring() -> void:
	if _great_bell:
		_swing = RING_TIME
		_bronze.emission_energy_multiplier = Bell.STRIKE


func _process(delta: float) -> void:
	_time += delta
	if _swing > 0.0:
		_swing = maxf(0.0, _swing - delta)
		var phase := (RING_TIME - _swing) * TAU
		var strength := _swing / RING_TIME
		_great_bell.rotation.z = sin(phase) * 0.32 * strength
		_clapper.rotation.z = -sin(phase * 1.5) * 0.51 * strength
		_bronze.emission_energy_multiplier = lerpf(Bell.IDLE, Bell.STRIKE, strength ** 5)
	for i in _fires.size():
		var t := _time * 7.0 + i * 2.5
		var fade: float = _fades.get(_fires[i].get_parent(), 0.0)
		var flicker := 4.4 + 0.41 * sin(t) + 0.23 * sin(t * 3.4)
		_fires[i].light_energy = _fires[i].light_specular * flicker * (1.0 - smoothstep(0.0, 1.0, fade))


func _floor(room: Room) -> void:
	var bounds := room.bounds
	var tile: Color = [Color("635745"), Color("564f43"), Color("544a42")][_depth]
	if _depth == SALT:
		_box(Vector3(0, -0.28, 0), Vector3(bounds.size.x, 0.55, bounds.size.y), tile)
		_mine_track(room)
		_scree(room)
		return
	_box(Vector3(0, -0.38, 0), Vector3(bounds.size.x, 0.55, bounds.size.y), Color("101825"))
	var rows := int(bounds.size.y) if _depth == FOUNDRY else roundi(bounds.size.y * 24 / 14)
	var breadth := bounds.size.y / rows
	var unit := bounds.size.x / roundi(bounds.size.x / 0.64)
	for row in rows:
		var z := bounds.position.y + row * breadth
		var x := bounds.position.x
		while x < bounds.end.x - 0.001:
			var width := unit * 2 if _rng.randf() < 0.14 and x + unit * 2 <= bounds.end.x else unit
			if _depth == FOUNDRY:
				width = 2.0
				if absf(z + 0.5) > 4.5 or absf(x + 1) > 5.0:
					_grate(Vector3(x + 1, 0, z + 0.5))
			var tone := _rng.randf_range(0.81, 1.10)
			_box(Vector3(x + width * 0.5, -0.083, z + breadth * 0.5), Vector3(width - 0.009, 0.16, breadth - 0.01),
				tile * tone)
			x += width
	if _depth == 0:
		_inlay(room.pillars[0].get_center())
		for door in room.doors:
			_runner(Vector2(door))
	_scree(room)


func _scree(room: Room) -> void:
	# Loser Bruch liegt vor allem an den Rändern und flach unter den Markierungen.
	for i in (100 if _hall else 44):
		var edge := Vector2.from_angle(_rng.randf() * TAU)
		edge /= maxf(absf(edge.x), absf(edge.y))
		edge *= _area.size * 0.5 - Vector2.ONE * (_rng.randf() ** 3 * 2.4 + 0.13)
		if absf(edge.x) < 1.3 or absf(edge.y) < 1.3:
			continue
		var color := TRIM.darkened(_rng.randf_range(0.13, 0.65))
		for j in 9:
			var p := edge + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.05, 0.57)
			if not _area.has_point(p) or p.distance_to(_stair_center) < 1.5:
				continue
			var size := _rng.randf_range(0.02, 0.1)
			var thickness := 0.015 if room.walkable(p) else size
			_box(Vector3(p.x, 0, p.y), Vector3(size, thickness, size * 1.7), color, _rng.randf() * PI)


func _runner(axis: Vector2) -> void:
	var frame := Basis(Vector3.UP, atan2(-axis.x, -axis.y))
	var border := Vector3(axis.x * _area.end.x, 0, axis.y * _area.end.y)
	var center := border + frame.z * 1.38
	_stone(center, Vector3(1.34, 0.006, 2.66), Color("501823"), frame)
	for side: int in [-1, 1]:
		for x: float in [0.46, 0.575]:
			_stone(center + frame * Vector3(side * x, 0.005, 0), Vector3(0.023, 0.002, 2.66), BRASS, frame)
		for i in 16:
			var p := center + frame * Vector3(side * 0.515, 0.005, i * 0.16 - 1.2)
			_stone(p, Vector3(0.057, 0.003, 0.057), TRIM, frame * Basis(Vector3.UP, PI / 4))
	for i in 16:
		var end := center + frame * Vector3(-0.61 + i * 0.082, 0, 1.34)
		_stone(end, Vector3(0.042, 0.005, _rng.randf_range(0.08, 0.32)), BRASS, frame)


func _mine_track(room: Room) -> void:
	# Schienen liegen bündig im Boden und folgen dem begehbaren Korridor.
	var start := room.door_point(Vector2i.LEFT)
	for finish in room.path(start, room.door_point(Vector2i.RIGHT)):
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
	# Fehlende Stücke geben den Blick auf das Pflaster unter der Einlage frei.
	for i in 64:
		if i in [3, 4, 17, 25, 26, 27, 44, 49, 50, 59]:
			continue
		var angle := TAU * i / 64
		var axis := Vector3(sin(angle), 0, cos(angle))
		var tick := Vector3(origin.x, 0.002, origin.y) + axis * 2.21
		var patina := BRASS.darkened(0.15 + 0.12 * sin(i * 3.47))
		_box(tick - Vector3.UP * 0.003, Vector3(0.225, 0.003, 0.29), Color("3c352d"), angle)
		for side: int in [-1, 1]:
			var center := tick + axis * (side * 0.127)
			_box(center, Vector3(0.217 + side * 0.013, 0.005, 0.023), patina, angle)
		if i % 4 == 0:
			_box(tick, Vector3(0.138, 0.008, 0.138), patina, angle + PI / 4)
			_box(tick + Vector3.UP * 0.005, Vector3(0.084, 0.006, 0.084), IRON, angle + PI / 4)
		else:
			for j in 2:
				var slant := 0.7 if j == 0 else -0.7
				var p := tick + axis * (0.051 if j == 0 else -0.051)
				_box(p, Vector3(0.018, 0.008, 0.133), patina, angle + slant)


# Flache Einlagen bleiben unter den Markierungen für Bewegung und Angriff.
func _salt_veins(room: Room) -> void:
	for block in room.pillars:
		for i in 7:
			var angle := TAU * i / 7.0
			var start := block.get_center()
			for j in 9:
				angle += _rng.randf_range(-0.49, 0.49)
				var finish := start + Vector2.from_angle(angle) * _rng.randf_range(0.2, 0.46)
				if not _area.has_point(finish) or absf(finish.y) < 0.5:
					break
				var mid := (start + finish) * 0.5
				_box(Vector3(mid.x, 0, mid.y), Vector3(start.distance_to(finish), 0.004, 0.06 - j * 0.006),
					ICE.darkened(0.32), -angle)
				start = finish
	if not _boxes.is_empty():
		var veins := _batch()
		veins.name = "SaltVeins"
		veins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _furnace(origin: Vector3, frame: Basis) -> void:
	var stack := _rng.randf_range(3.6, 4.55)
	_stone(origin + frame * Vector3(0, stack * 0.5, -0.32), Vector3(1.06, stack, 0.48), SLATE, frame)
	for y: float in [stack - 0.16, 2.75, 0.42]:
		_stone(origin + frame * Vector3(0, y, -0.24), Vector3(1.28, 0.16, 0.59), COPPER, frame)
	_stone(origin + frame * Vector3(0, 1.42, -0.17), Vector3(1.72, 2.04, 0.45), TRIM, frame)
	for side: int in [-1, 1]:
		var flank := origin + frame * Vector3(0.57 * side, 2.47, -0.17)
		_stone(flank, Vector3(0.62, 0.56, 0.45), TRIM, frame * Basis(Vector3.BACK, -side * 0.82))
	var mouth := origin + frame * Vector3(0, 1.17, 0.07)
	_stone(mouth, Vector3(1.45, 1.38, 0.09), IRON, frame)
	_stone(mouth + frame.z * 0.05, Vector3(1.25, 1.16, 0.04), EMBER, frame)
	for i in range(-2, 3):
		var tilt := _rng.randf_range(-0.08, 0.08)
		_stone(mouth + frame * Vector3(i * 0.26, 0, 0.09), Vector3(0.13, 1.28, 0.08),
			IRON, frame * Basis(Vector3.BACK, tilt))
	# Die Glut dringt nur an beschädigten Hauben bis zur Oberfläche.
	if _rng.randf() < 0.56:
		var crack := origin + frame * Vector3(_rng.randf_range(-0.26, 0.26), 1.86, 0.064)
		for i in 7:
			var axis := frame * Basis(Vector3.BACK, _rng.randf_range(-0.99, 0.99))
			var piece := axis.y * _rng.randf_range(0.053, 0.119)
			var width := 0.032 - i * 0.004
			_stone(crack + piece * 0.5, Vector3(width, piece.length() + 0.014, 0.018), EMBER, axis)
			crack += piece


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
	var length := _area.size.y - 0.1
	var bars := roundi(length / 0.217)
	for side: int in [-1, 1]:
		var center := Vector3(side * 4.35, 0, 0)
		_box(center, Vector3(0.61, 0.004, length), IRON)
		_box(center + Vector3.UP * 0.004, Vector3(0.41, 0.005, length), EMBER)
		for i in bars:
			var p := center + Vector3(0, 0.01, ((i + 0.5) / bars - 0.5) * length)
			_box(p, Vector3(0.64, 0.009, 0.153 if i % 8 else 0.2), IRON)
			if i % 8 == 0:
				for edge: int in [-1, 1]:
					_box(p + Vector3(0.31 * edge, 0.006, 0), Vector3(0.1, 0.009, 0.15), COPPER)
	var grates := _batch()
	grates.name = "CastingChannels"
	grates.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _belfry() -> void:
	# Die tiefe Nische lässt Platz für die schwingende Glocke.
	var yoke := YOKE
	if _hall and _hall.final_arena:
		var center := _hall.belfry.get_center()
		yoke = Vector3(center.x + 0.65, YOKE.y, center.y)
	_box(yoke + Vector3(-1.6, -1.7, 0), Vector3(0.24, 3.8, 4.0), IRON)
	_box(yoke, Vector3(0.5, 0.23, 4.5), BRASS)
	_box(yoke + Vector3.UP * 0.16, Vector3(0.64, 0.1, 4.7), IRON)
	_box(yoke + Vector3.DOWN * 0.16, Vector3(0.22, 0.34, 0.22), COPPER)
	for side: int in [-1, 1]:
		var post := yoke + Vector3.BACK * side * 2.0
		_box(post + Vector3(-0.65, -1.7, 0), Vector3(1.85, 3.6, 0.47), IRON)
		for i in 5:
			_box(post + Vector3.DOWN * 0.78 * i, Vector3(0.74, 0.17, 0.57), COPPER)
		_box(yoke + Vector3.BACK * side * 0.54, Vector3(0.69, 0.48, 0.23), IRON)
	var parent: Node3D = self
	if _hall:
		var belfry := _obstacle(_hall.belfry)
		_obstacles.append(belfry)
		parent = belfry
	_light(yoke + Vector3(1.4, -1.9, 0), parent)
	_bell(yoke, parent)


func _bell(anchor: Vector3, parent: Node3D = self) -> void:
	var bell := Bell.new(Ashlar.grain(), _hall and _hall.final_arena)
	parent.add_child(bell)
	bell.position = anchor
	if _chamber:
		_great_bell = bell
		_bronze = bell.bronze
		_clapper = bell.clapper
		bell.rotation = Vector3(-0.26, PI / 4.0, 0)
		bell.scale = Vector3.ONE * 1.43
	else:
		bell.rotation = Vector3(-0.2, 0.55, 0)


func _edge(direction: Vector2i, opened: bool) -> void:
	# Die lokale Z-Achse zeigt ins Gewölbe. An der Kameraseite bleiben nur Sockel.
	var axis := Vector2(direction)
	var point := _area.size * axis * 0.5
	var center := Vector3(point.x, 0, point.y)
	var angle := atan2(-axis.x, -axis.y)
	var right := Basis(Vector3.UP, angle).x
	var length := int(_area.size.x if direction.x == 0 else _area.size.y)
	var tall := direction.x + direction.y < 0
	var width := int(length * 0.5) - 1 if opened else length
	for i in (2 if opened else 1):
		var start := center + right * (-length * 0.5 if i == 0 else 1.0)
		if tall:
			Architecture.new(self, start, Basis(Vector3.UP, angle)).build(width)
		else:
			var middle := start + right * (width * 0.5)
			var size := Vector2(0.5, width) if direction.x else Vector2(width, 0.5)
			_wall_base(Rect2(Vector2(middle.x, middle.z) + 0.25 * axis - size * 0.5, size))
			_foreground(start, Basis(Vector3.UP, angle), width)
	if opened:
		_portal(center, angle, tall)


func _foreground(start: Vector3, frame: Basis, width: int) -> void:
	if _depth == SALT:
		var rocks := Architecture.Parts.new()
		for i in width * 4:
			var p := start + frame * Vector3((i + 0.5) * 0.25, 0.09, -0.74)
			var h := _rng.randf_range(0.43, 1.08)
			var span := 0.25 if i == 0 or i == width * 4 - 1 else 0.73
			var size := Vector3(span, h, _rng.randf_range(0.74, 1.6))
			var tint := TRIM.darkened(_rng.randf_range(0.1, 0.7))
			rocks.add(Transform3D(frame * Outcrop.cut(_rng, size), p), tint)
		rocks.build(self, Outcrop.mesh(), _masonry)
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
		var offset := frame * Vector3(side * 0.12, 1.4 if tall else 1.0, 0.43 if tall else 0.0)
		if tall:
			_stone(jamb + frame * Vector3(0, 0.95, 0.34), Vector3(0.39, 0.11, 0.53), IRON, frame)
		_brazier(jamb + offset, false)
		var strip := origin + frame * Vector3(side * 0.8, 0.004, 0.58)
		_box(strip, Vector3(0.045, 0.01, 1.85), BRASS, angle)
	if tall:
		if _depth == 0:
			Architecture.new(self, origin, frame).arch(Vector3(0, 2.45, -0.18), 1.22, 0.34, 0.48)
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
			var yoke := EXIT_YOKE + Vector3.RIGHT * point.x
			_box(yoke, Vector3(1.86, 0.16, 0.34), IRON)
			for side: int in [-1, 1]:
				_box(yoke + Vector3.RIGHT * side * 0.76, Vector3(0.13, 0.21, 0.39), COPPER)
		for side: int in [-1, 1]:
			var post := origin + Vector3(0.95 * side, 0.4, -0.91)
			_box(post, Vector3(0.28, 0.8, 0.28), TRIM)
			_box(post + Vector3.UP * 0.16, Vector3(0.31, 0.06, 0.31), border)
			_brazier(post + Vector3.UP * 0.86, false)
		_light(origin + Vector3(0, 1.3, -0.75))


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
	Tomb.column(self, Vector3(p.x, 0, p.y))


func _salt_stack(base: Vector3) -> void:
	# Versetzte Lagen Gestein mit einer hellen, schräg aufbrechenden Salzader.
	var axis := Basis(Vector3.UP, _rng.randf_range(-PI, PI))
	for layer in 5:
		var y := 0.39 + layer * 0.34
		var breadth := 1.5 - layer * 0.12
		var tint := Color("584f47").lightened(_rng.randf_range(0.03, 0.17))
		for i in 4:
			var offset := Vector3(1 if i % 2 else -1, 0, 1 if i < 2 else -1) * breadth * 0.15
			var at := base + offset + Vector3.UP * (y + _rng.randf_range(-0.15, 0.15))
			var span := Vector3(breadth * 0.7, _rng.randf_range(0.98, 1.53), breadth * 0.7)
			_stone(at, Vector3.ONE, tint, Outcrop.cut(_rng, span))
	for i in 13:
		var offset := axis.x * _rng.randf_range(-0.34, 0.34)
		var rise := _rng.randf_range(1.0, 2.45) - offset.length()
		var p := base + offset + Vector3.UP * (rise * 0.5 + 0.7)
		var size := Vector3(0.57, rise, 0.58)
		var tint := Color("658884").lightened(_rng.randf_range(0.0, 0.42))
		_stone(p, Vector3.ONE, tint, Outcrop.cut(_rng, size))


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


func light_attacker(point: Vector3, progress := 0.0) -> void:
	# Ein schmaler Kegel pro Halle. Er teilt die Ebene der Figuren und
	# trifft weder die Bodenwarnung noch spiegelnde Platten darunter.
	if not _attack_light:
		return
	_attack_light.visible = point.is_finite()
	if _attack_light.visible:
		_attack_light.position = point + Vector3.UP + ATTACK_OFFSET
		_attack_light.light_energy = lerpf(2.8, 7.6, progress)


func guide_to(target: Vector2) -> void:
	var shaft := get_node_or_null("Guide") as SpotLight3D
	if not shaft:
		shaft = SpotLight3D.new()
		shaft.name = "Guide"
		add_child(shaft)
	var near := target - (target * 0.7).limit_length(6.0)
	shaft.position = Vector3(near.x, 5.4, near.y)
	shaft.look_at_from_position(shaft.position, Vector3(target.x, 0, target.y), Vector3.BACK)
	shaft.light_color = [Color("ffdbaa"), Color("c2fbff"), Color("ffaf5e")][_depth]
	shaft.spot_range = 11.0
	shaft.spot_angle = 24.0
	shaft.light_energy = 21.0


func _light(point: Vector3, parent: Node3D = self, strength := 1.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = point
	light.light_color = [Color("ff9d49"), Color("9cb5bd"), Color("ff6222")][_depth]
	light.light_specular = strength
	light.omni_range = 3.85
	_fires.append(light)
	return light


func _brazier(point: Vector3, illuminate := true) -> MeshInstance3D:
	braziers.append(point)
	# Auf dem Schaft trägt ein genieteter Eisenkorb das Kohlebett.
	for i in 2:
		_box(point - Vector3.UP * 0.32, Vector3(0.14, 0.36, 0.14), IRON, i * PI / 4)
		_box(point - Vector3.UP * 0.455, Vector3(0.29, 0.09, 0.29), BRASS, i * PI / 4)
		_box(point - Vector3.UP * 0.214, Vector3(0.186, 0.055, 0.186), BRASS, i * PI / 4)
	for i in 12:
		var frame := Basis(Vector3.UP, i * TAU / 12)
		var edge := point + frame.z * 0.265
		_stone(edge, Vector3(0.147, 0.056, 0.038), BRASS, frame)
		_stone(point + frame.z * 0.169 - frame.y * 0.083,
			Vector3(0.136, 0.246, 0.057), IRON, frame * Basis(Vector3.RIGHT, 0.92))
		if i % 2 == 0:
			_stone(edge + frame.z * 0.025, Vector3.ONE * 0.034, TRIM, frame)
	_box(point, Vector3(0.332, 0.04, 0.33), EMBER, PI / 4)
	if illuminate:
		_light(point + Vector3.UP * 0.32)
	var flame := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.7, 1.95)
	sheet.material = _flame
	flame.mesh = sheet
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flame)
	flame.position = point + Vector3.UP * 0.31
	flame.basis = Basis.looking_at(Vector3(-12, -9.8, -12))
	return flame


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


# Der Mobile-Renderer wählt Lichter pro MultiMesh. Lokale Gruppen ersparen
# jedem Bodenstein die Lichtquellen am anderen Ende der Halle.
func _static_batches() -> void:
	var sections: Dictionary[Vector2i, Array] = {}
	for i in _boxes.size():
		var p := _boxes[i].origin
		var key := Vector2i(floori(p.x / SECTION_SIZE), floori(p.z / SECTION_SIZE))
		if not sections.has(key):
			sections[key] = []
		sections[key].append(i)
	var placements := _boxes
	var colors := _colors
	_boxes = []
	_colors = []
	for section in sections.values():
		for i: int in section:
			_boxes.append(placements[i])
			_colors.append(colors[i])
		_batch()


# Ein gemeinsamer Zeichenaufruf pro unabhängig ausblendbarer Baugruppe.
func _batch() -> MultiMeshInstance3D:
	var group := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.mesh = _ashlar
	group.material_override = _masonry
	# Zylinder und Skulpturen nutzen dasselbe Material ohne die Quaderfasen.
	group.set_instance_shader_parameter("ashlar", true)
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
