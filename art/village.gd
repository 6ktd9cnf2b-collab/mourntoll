extends "res://art/village_parts.gd"

const Shapes = preload("res://art/prop_shapes.gd")
const Paths = preload("res://game/village_paths.gd")
const Expedition = preload("res://game/expedition.gd")
const District = preload("res://art/district.gd")
const TombRelic = preload("res://art/tomb_relic.gd")
const MILLER := Paths.MILLER
const SEXTON := Paths.SEXTON
# Ein Stück neben dem Licht stehen, damit der Mantel es nicht verdeckt.
const WEST_LAMP := (District.WEST_LAMP.x + 0.9) * Paths.EAST + 1.24 * Paths.FRONT
const FEN := -District.FERRY_X * Paths.EAST + 3.43 * Paths.FRONT
const FROST := District.FERRY_X * Paths.EAST + 3.43 * Paths.FRONT
const START := Vector2(2.4, 2.4)
const RETURN := Vector2(-0.35, -0.35)
const SMITH := Vector2(-4.3, 2.4)
const MERCHANT := Vector2(2.4, -4.3)
const RESIDENT := Vector2(4.3, 0.45)
const STAIRS := Vector2(-1.9, -1.9)
const PLAQUE := Vector3(0, 1.65, 0.31)
const SHADE := Color("2c2530")
const IRON := Color("404455")
const STONE := Color("766f72")
const SQUARE = preload("res://art/square.glb")
const BRONZE := Color("d38c48")
const FIRE := Color("ff9e47")
const LIGHT := Color("ffd889")
const MOSS := Color("3c5143")

var barrels: Array[Shapes.Cask] = []
var _rng := RandomNumberGenerator.new()
var _motes := MultiMeshInstance3D.new()
var _rise := 0.0
var _board: Node3D
var _memorial := Node3D.new()
var _moth: District.Figure
var _lamp_spot: Vector3
var _flight := 0.0


static func walkable(point: Vector2) -> bool:
	return Paths.zone(point) != Paths.OUTSIDE


static func path(start: Vector2, finish: Vector2) -> PackedVector2Array:
	return Paths.route(start, finish)


static func landmark(target: Vector2) -> Vector2:
	match target:
		FEN, FROST: return target + Paths.FRONT * 1.94
		WEST_LAMP: return District.WEST_LAMP.x * Paths.EAST + District.WEST_LAMP.z * Paths.FRONT
		MILLER, SEXTON: return target - Paths.FRONT * 1.16
		SMITH: return target + Vector2.LEFT
		MERCHANT: return target + Vector2(0.18, -0.54)
		RESIDENT: return target + Vector2(1.0, -0.62)
		STAIRS: return target - Vector2.ONE * 1.07
	return target


func _ready() -> void:
	_rng.seed = 1817
	_square()
	_forest()
	_house(Vector2(-6.9, 2.4), PI / 2)
	_forge()
	_house(Vector2(2.4, -6.9), 0.0)
	_market()
	_house(Vector2(-6.9, -3.2), PI / 2)
	_house(Vector2(-3.2, -6.9), 0.0)
	_well()
	_person(SMITH, PI / 2)
	_person(MERCHANT, -0.30)
	_person(RESIDENT, -0.8)
	_finish(1.29)
	for side in [-1, 1]:
		var district := District.new()
		district.rotation.y = PI / 4
		district.build(side)
		add_child(district)
	visibility_changed.connect(_sync_visibility)
	_sync_visibility()


func _sync_visibility() -> void:
	set_process(is_visible_in_tree() and (_motes.visible or (_moth and _moth.visible)))


func commemorate(completed: bool, freed: Array[String] = [], keepsakes: Array[String] = []) -> void:
	$Mill.shelter(Expedition.FEN in freed)
	$Churchyard.shelter(Expedition.FROST in freed)
	_display($Mill, TombRelic.Story.RILL, keepsakes)
	_display($Churchyard, TombRelic.Story.NICHE, keepsakes)
	var visiting := Expedition.GROVE in freed
	if visiting and not _moth:
		_moth = District.Figure.new(true, "moth")
		_moth.name = "Moth"
		_moth.reset(true)
		_moth.scale = Vector3.ONE * 0.19
		add_child(_moth)
	if _moth:
		_moth.visible = visiting
		if visiting:
			_flutter(0.0)
	_memorial.visible = completed
	$Mill/Ladder.visible = completed
	_motes.visible = not completed
	_sync_visibility()


func show_shaft(available: bool, cleared: int) -> void:
	$Mill/SecondReflection.visible = not (available and cleared >= 10)
	if _board:
		_board.free()
	if available:
		_board = preload("res://art/shaft_board.gd").new()
		add_child(_board)
		_board.name = "HouseMarks"
		_board.rotation.y = PI / 4
		var point := landmark(STAIRS) + Paths.EAST * 3.18 + Paths.FRONT * 0.44
		_board.position = Vector3(point.x, 0, point.y)
		_board.build(cleared)


func _display(district: District, id: String, keepsakes: Array[String]) -> void:
	var relic := district.get_node_or_null(TombRelic.NAMES[id]) as TombRelic
	if not relic and id in keepsakes:
		relic = TombRelic.new()
		relic.keepsake(id)
		relic.position = Vector3(-19 if id == TombRelic.Story.RILL else 19, 0, -3.39)
		relic.scale = Vector3.ONE * 0.78
		district.add_child(relic)
	if relic:
		relic.visible = id in keepsakes


func _process(delta: float) -> void:
	if _moth and _moth.visible:
		_flutter(delta)
	if not _motes.visible:
		return
	_rise = fmod(_rise + 0.23 * delta, 1.5)
	_motes.material_override.set_shader_parameter("rise", _rise)


func _flutter(delta: float) -> void:
	_flight += delta * 1.48
	var arm := Vector3.RIGHT.rotated(Vector3.UP, _flight)
	_moth.position = _lamp_spot + arm * (0.87 + 0.19 * sin(1.7 * _flight))
	_moth.position.y += 0.21 + 0.27 * sin(2.4 * _flight)
	_moth.rotation.y = _flight
	_moth.pose(delta, true, -1.0, -1.0, false)


func _square() -> void:
	var pavement := Architecture.Parts.new()
	_box(Vector3(0, -0.77, 0), Vector3(30, 0.6, 30), SHADE)
	for z in range(-12, 12):
		for x in range(-12, 12):
			var p := Vector2(x, z) + Vector2.ONE * 0.5
			# Unter den Brücken bleibt das Bachbett frei.
			var bank := 6.1 if p.dot(Paths.FRONT) > 2.45 else 8.5
			if absf(p.dot(Paths.EAST)) > bank or p.distance_to(landmark(STAIRS)) < 1.2:
				continue
			var grass := absf(p.x) > 6 or absf(p.y) > 6 or p.x + p.y > 7.5
			var color := STONE if walkable(p) else STONE.darkened(0.27)
			if grass:
				color = MOSS
			_box(Vector3(p.x, -0.28, p.y), Vector3(1, 0.53, 1), color.darkened(0.35))
			if grass:
				continue
			for j in 2:
				var seam := _rng.randf_range(0.32, 0.68)
				for k in 2:
					var width := seam if k == 0 else 1.0 - seam
					var offset := width * 0.5 if k == 0 else 1.0 - width * 0.5
					var pos := Vector3(x + offset, -0.055, z + 0.25 + 0.5 * j)
					var shape := Basis.from_scale(Vector3(width - 0.014, 0.1, 0.49))
					var tint := color * _rng.randf_range(0.73, 1.05)
					pavement.add(Transform3D(shape, pos), tint.linear_to_srgb())
	_pavement(pavement)
	_inlay()


func _inlay() -> void:
	var band := Architecture.Parts.new()
	for i in 48:
		var turn := Basis(Vector3.UP, TAU * i / 48)
		var tone := _rng.randf_range(0.82, 1.14)
		band.add(Transform3D(turn, turn.z * 2.19), Color(tone, tone, tone))
	band.build(self, Models.mesh(SQUARE, "Inlay"), Models.Sculpture.raiment())
	_mosaic(SQUARE, "BellSeal", Vector3.ZERO, Basis(Vector3.UP, PI / 4))
	# Die letzten Splitter liegen zwischen Siegel und Brunnenstufen.
	_place(Vector2.ZERO, PI / 4)
	for i in 7:
		var fleck := Vector3(0.37 * sin(2.4 * i), 0.011, -2.51 - 0.029 * i)
		_box(fleck, Vector3(0.034, 0.007, 0.048), BRONZE, Basis(Vector3.UP, i), i % 4 == 0)


func _forest() -> void:
	_place(Vector2.ZERO)
	_pine(Vector3(-5.4, 0, -2.72), 3.2)
	_pine(Vector3(-3.2, 0, -5.7), 2.95)
	_pine(Vector3(-5, 0, -5), 4.5)
	for i in 100:
		var side := 1 if i % 2 else -1
		var p := Vector3(_rng.randf_range(-10, 10), 0, side * _rng.randf_range(6.7, 11))
		if i % 4 < 2:
			p = Vector3(p.z, 0, p.x)
		var h := _rng.randf_range(2.2, 5.4)
		if minf(p.x, p.z) < -5.6 or absf(p.x - p.z) < 11 or p.x + p.z < 10:
			continue
		_pine(p, h)
	for i in 6:
		var point := Vector3(10.1 + i * 0.61, 0, 3.8 - i * 0.5)
		_pine(point, _rng.randf_range(2.6, 4.7))
		_pine(Vector3(point.z, 0, point.x), _rng.randf_range(2.5, 4.8))
	_verge()


func _verge() -> void:
	for i in range(-7, 8):
		var at := Paths.EAST * i * 0.823 + Paths.FRONT * (5.66 + 0.47 * cos(i * 3.6))
		_thicket(Vector3(at.x, -0.07, at.y), 0.84 + 0.23 * sin(1.7 * i), 2.4 * i, i % 3 != 0)
	for i in 180:
		var p := Vector3(_rng.randf_range(-7, 7), -0.07, _rng.randf_range(5.1, 7.4))
		if i % 2:
			p = Vector3(p.z, p.y, p.x)
		var ground := Vector2(p.x, p.z)
		if ground.distance_to(landmark(RESIDENT)) < 0.86 or ground.dot(Paths.FRONT) < 2.85:
			continue
		if absf(ground.dot(Paths.EAST)) > 5.94:
			continue
		var scale_factor := _rng.randf_range(0.13, 0.46)
		var spread := Basis.from_scale(Vector3.ONE * scale_factor)
		_scatter(FLORA, "Bedding", p, spread, MOSS.lightened(i % 3 * 0.08))
		for j in 3:
			var blade := p + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2))
			var height := _rng.randf_range(0.22, 0.57)
			_scatter(FLORA, "Grass", blade, Basis.from_scale(Vector3(1, height, 1)))
	# Auch vor dem Zaun stehen feuchte Büschel zwischen den Laternenreflexen.
	for i in 48:
		var x := 4.23 * sin(1.71 * i)
		var point := Paths.FRONT * (6.2 + 1.51 * absf(sin(i * 3.66))) + Paths.EAST * x
		var clump := Vector3(point.x, -0.045, point.y)
		var frame := Basis(Vector3.UP, 1.4 * i) * Basis.from_scale(Vector3(0.94, 0.43, 0.94))
		_scatter(FLORA, "Grass", clump, frame)
		if i % 4 == 0:
			_scatter(FLORA, "Fern", clump, frame.scaled(Vector3.ONE * 0.49))
	_place(Vector2(-0.8, 5.08), PI / 4)
	_barrel(Vector3(-0.55, 0, 0), 1)
	_barrel(Vector3(0.31, 0, -0.1), 1)
	_barrel(Vector3(-0.1, 0, 0.61), 0)
	_place(Vector2(4.2, 4.2), PI / 4)
	Models.place(self, SQUARE, "Fence", _frame.origin, _frame.basis, _joinery)
	var reflections := preload("res://art/lamplight.gd").new(-0.013)
	for side: int in [-1, 1]:
		var lamp := Vector3(side * 2.7, 1.18, 0)
		_lantern(lamp)
		_light(lamp + Vector3.UP * 0.37, FIRE, 2.7, 4.5)
		reflections.add(_frame * lamp, 1.15, 3.18, 0.76)
	reflections.mount(self)


func _pine(point: Vector3, height: float) -> void:
	var turn := Basis(Vector3.UP, point.x + point.z)
	_scatter(FLORA, "Pine", point, turn.scaled(Vector3.ONE * height))


func _house(front: Vector2, angle: float) -> void:
	_place(front, angle)
	Models.place(self, SQUARE, "Cottage", _frame.origin, _frame.basis, _joinery)
	Models.place(self, SQUARE, "CottageGlass", _frame.origin, _frame.basis, StainedGlass.panes())


func _forge() -> void:
	const FORGE = preload("res://art/forge.glb")
	var stove := _frame * Vector3(1.67, 0, 0.75)
	Models.place(self, FORGE, "Hearth", stove, _frame.basis, _joinery)
	var coals := Models.place(self, FORGE, "Coals", stove, _frame.basis, _joinery)
	coals.set_instance_shader_parameter("coals", true)
	Models.place(self, SQUARE, "SwordRack", _frame.origin, _frame.basis, _joinery)
	_contact(_frame * Vector3(1.7, 0, 2.04), 2.15, 1.04, _frame.basis)
	_contact(stove, 3.53, 2.85, _frame.basis)
	_halo(stove + Vector3.UP, 2.98, Color("ff722c"), 0.45)
	Models.place(self, SQUARE, "HotSteel", _frame.origin, _frame.basis, _luminous(1.65))
	_sign("SmithSign", 1)
	_forge_fire()
	_chimney(stove)
	_light(Vector3(1.4, 1.32, 1.67), Color("ffac51"), 2.89, 5.1)
	_light(Vector3(-0.54, 2.02, 2.3), Color("ffbc7b"), 1.48, 3.5)
	Models.place(self, FORGE, "Anvil", _frame * Vector3(-1.12, 0, 1.18), _frame.basis)
	_barrel(Vector3(-2.05, 0, 1.44), 2)
	Models.place(self, STORY_PROPS, "BirdScale", _frame * Vector3(-2.49, 0, 0.81), Basis(Vector3.UP, PI / 4))


func _chimney(stove: Vector3) -> void:
	var plume := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.43, 2.45)
	var smoke := ShaderMaterial.new()
	smoke.shader = preload("res://art/updraft.gdshader")
	smoke.set_shader_parameter("grain", Ashlar.grain())
	smoke.set_shader_parameter("chimney", true)
	sheet.material = smoke
	plume.mesh = sheet
	plume.name = "Chimney"
	plume.position = stove + Vector3.UP * 5.57
	plume.rotation.y = PI / 4
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plume)


func _forge_fire() -> void:
	var fire := ShaderMaterial.new()
	fire.shader = preload("res://art/flame.gdshader")
	fire.set_shader_parameter("grain", Ashlar.grain())
	var tongues := Architecture.Parts.new()
	for i in 5:
		var foot := _frame * Vector3(1.28 + i * 0.194, 0.69, 1.03 + (i % 2) * 0.126)
		var face := Basis(Vector3.UP, PI / 4).scaled(Vector3(0.89, 1.14 - 0.31 * (i % 2), 1.0))
		tongues.add(Transform3D(face, foot), Color.WHITE)
	var flame := tongues.build(self, QuadMesh.new(), fire)
	flame.name = "ForgeFire"
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _sign(part: StringName, side: int) -> void:
	var enamel := Models.Sculpture.raiment()
	enamel.set_shader_parameter("fill", 0.23)
	var post := _frame * Vector3(2.52 * side, 0, 1.54)
	_contact(post, 0.84, 0.84)
	Models.place(self, SQUARE, part, post, Basis(Vector3.UP, PI / 4), enamel)


func _market() -> void:
	Models.place(self, SQUARE, "Market", _frame.origin, _frame.basis, _joinery)
	for x: float in [-1.406, 0.773]:
		_contact(_frame * Vector3(x, 0, 2.013), 1.5, 1.37)
	_contact(_frame * Vector3(0, 0, 1.02), 6.4, 2.82, _frame.basis)
	_sign("HerbSign", -1)
	Models.place(self, STORY_PROPS, "TornCoat", _frame * Vector3(2.08, 0, 1.96), Basis(Vector3.UP, 0.27))
	_lantern(Vector3(-1.7, 1.63, 1.77))
	_light(Vector3(-0.62, 1.92, 2.12), FIRE, 3.3, 4.5)


func _barrel(point: Vector3, variant: int) -> void:
	barrels.append(Shapes.Cask.new(_frame.translated_local(point), variant))


func _lantern(point: Vector3) -> void:
	_fixture(_frame * point, LIGHT, _frame.basis.scaled(Vector3.ONE * 0.95))
	_halo(_frame * point, 1.71, FIRE, 0.44)


func _well() -> void:
	_place(landmark(STAIRS), PI / 4)
	Models.place(self, SQUARE, "BrokenWell", _frame.origin, _frame.basis, _joinery)
	Models.place(self, SQUARE, "WellRoof", _frame.origin, _frame.basis, _joinery)
	Models.place(self, SQUARE, "WellGlass", _frame.origin, _frame.basis, _luminous())
	_halo(_frame * Vector3(0, 2.996, 0.761), 1.96, Color("92fbe4"), 0.4)
	_halo(_frame * Vector3(0, 0.52, 0.59), 3.6, Color("30eddb"), 0.19)
	for side in [-1, 1]:
		_lantern(Vector3(side * 1.66, 1.78, 0))
		var pot := _frame * Vector3(1.95 * side, 0, 0.52)
		_contact(pot, 1.48, 1.32)
		_contact(_frame * Vector3(side * 1.06, 0, 0.25), 1.7, 3.58, _frame.basis)
		_scatter(SQUARE, "Planter", pot)
		_thicket(pot + Vector3.UP * 0.38, 0.78, 0.72 * side, true)
	Models.place(self, SQUARE, "Treads", _frame.origin, _frame.basis, _luminous())
	_light(Vector3(0, 1.08, 0.55), Color("50d7cf"), 1.78, 3.6)
	_bronze_dust()
	_plaque()


func _plaque() -> void:
	const Inscription = preload("res://art/inscription.gd")
	const MARKS = preload("res://game/descent.gd").INSCRIPTIONS
	_memorial.name = "Memorial"
	_memorial.transform = _frame
	_memorial.hide()
	add_child(_memorial)
	var plate := Models.place(_memorial, SQUARE, "Plaque", PLAQUE)
	var letters := Models.Sculpture.raiment()
	letters.set_shader_parameter("fill", 0.96)
	var people: Array[String] = []
	for i in MARKS.size():
		var id: String = MARKS[i]
		people.append(Inscription.CAPTIONS[id].person.to_upper())
		var at := Vector3(0.962 if i % 2 else -0.962, 0.151 if i < 2 else -0.151, 0.075)
		Models.place(plate, TombRelic.KIT, id.capitalize(), at, Basis.from_scale(Vector3.ONE * 0.29), letters)
	var names := Label3D.new()
	names.text = "%s  ·  %s\n%s  ·  %s" % people
	names.font_size = 34
	names.pixel_size = 0.008
	names.modulate = Color("ffe6a5")
	names.position = plate.position + Vector3.BACK * 0.071
	_memorial.add_child(names)
	Models.place(_memorial, STORY_PROPS, "Buckets", Vector3.ZERO)
	_high_water()


func _high_water() -> void:
	var water := MeshInstance3D.new()
	water.name = "HighWater"
	var pool := PlaneMesh.new()
	pool.size = Vector2(4.5, 3.3)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://art/high_water.gdshader")
	surface.set_shader_parameter("grain", Ashlar.grain())
	pool.material = surface
	water.mesh = pool
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(0, 0.011, 0.9)
	_memorial.add_child(water)


func _bronze_dust() -> void:
	_motes.name = "BronzeDust"
	_motes.transform = _frame
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://art/bronze_dust.gdshader")
	glow.set_shader_parameter("light_color", LIGHT)
	_motes.material_override = glow
	var dust := MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	dust.use_custom_data = true
	dust.mesh = _cube
	dust.instance_count = 16
	for i in dust.instance_count:
		var start := Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf(), _rng.randf_range(0, 1.25))
		dust.set_instance_custom_data(i, Color(start.y, 0, 0))
		start.y = 0.0
		dust.set_instance_transform(i, Transform3D(Basis.IDENTITY, start))
	_motes.multimesh = dust
	_motes.custom_aabb = AABB(Vector3(-0.7, 0, 0), Vector3(1.4, 1.5, 1.25)).grow(0.05)
	add_child(_motes)


func _person(role: Vector2, angle: float) -> void:
	const Resident = preload("res://art/resident.gd")
	_place(landmark(role), angle)
	var kind := Resident.Role.ELDER
	if role == SMITH:
		kind = Resident.Role.SMITH
	elif role == MERCHANT:
		kind = Resident.Role.MERCHANT
	var person := Resident.new().model(kind)
	person.transform = _frame
	_contact(person.position, 1.69, 1.14, _frame.basis)
	if role == MERCHANT:
		person.scale = Vector3.ONE * 0.95
	add_child(person)
	if role == RESIDENT:
		var lamp := Resident.STAFF + Vector3.UP * 1.443
		_lamp_spot = _frame * lamp
		_fixture(_lamp_spot, LIGHT, _frame.basis.scaled(Vector3.ONE * 0.6))
		_halo(_lamp_spot, 1.44, FIRE, 0.51)
		_light(lamp + Vector3(0.17, 0.11, 0.085), FIRE, 1.45, 3.65)
