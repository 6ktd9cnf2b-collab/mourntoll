extends "res://art/village_parts.gd"

const Shapes = preload("res://art/prop_shapes.gd")
const Paths = preload("res://game/village_paths.gd")
const Expedition = preload("res://game/expedition.gd")
const District = preload("res://art/district.gd")
const TombRelic = preload("res://art/tomb_relic.gd")
const MILLER := Paths.MILLER
const SEXTON := Paths.SEXTON
const WEST_LAMP := -3.48 * Paths.EAST - 0.48 * Paths.FRONT
const FEN := -2.76 * Paths.EAST + 3.76 * Paths.FRONT
const FROST := 3.19 * Paths.EAST + 4.33 * Paths.FRONT
const START := Paths.START
const RETURN := 2.08 * Paths.EAST + 1.65 * Paths.FRONT
const SMITH := -5.05 * Paths.EAST + 2.18 * Paths.FRONT
const MERCHANT := 5.65 * Paths.EAST + 2.47 * Paths.FRONT
const RESIDENT := 4.07 * Paths.EAST + 3.58 * Paths.FRONT
const STAIRS := 2.98 * Paths.EAST + 0.58 * Paths.FRONT
const TARGETS := [STAIRS, SMITH, MERCHANT, RESIDENT, MILLER, SEXTON, WEST_LAMP, FEN, FROST]
const PLAQUE := Vector3(0, 1.65, 0.31)
const SQUARE = preload("res://art/square.glb")
const FIRE := Color("ff9e47")
const LIGHT := Color("ffd889")
const CAMERA_OFFSET := Vector3(12, 14, 12)
const VIEW := Vector2(24, 14.8)
# Die Zunftschilder sind Teil der Kulisse. Ihre Positionen auf den Boden projizieren.
const SIGNS := {
	SMITH: -5.95 * Paths.EAST - 1.12 * Paths.FRONT,
	MERCHANT: 7.7 * Paths.EAST - 0.13 * Paths.FRONT,
}
# Die Reihenfolge kennzeichnet die vier Fässer im Spielstand.
const BARRELS := [
	-6.39 * Paths.EAST + 3.39 * Paths.FRONT,
	-5.43 * Paths.EAST + 3.54 * Paths.FRONT,
	-4.81 * Paths.EAST + 4.21 * Paths.FRONT,
	7.21 * Paths.EAST + 3.18 * Paths.FRONT,
]
const BOARD := 0.02 * Paths.EAST - 2.95 * Paths.FRONT

var barrels: Array[Shapes.Cask] = []
var _rng := RandomNumberGenerator.new()
var _motes := MultiMeshInstance3D.new()
var _rise := 0.0
var _board: Node3D
var _memorial := preload("res://art/village_parts.gd").new()
var _moth: District.Figure
var _lamp_spot: Vector3
var _flight := 0.0


static func walkable(point: Vector2) -> bool:
	return Paths.zone(point) != Paths.OUTSIDE


static func path(start: Vector2, finish: Vector2) -> PackedVector2Array:
	return Paths.route(start, finish)


static func landmark(target: Vector2) -> Vector2:
	match target:
		FEN: return -3.95 * Paths.EAST + 4.82 * Paths.FRONT
		FROST: return 4.44 * Paths.EAST + 5.41 * Paths.FRONT
		WEST_LAMP: return District.WEST_LAMP.x * Paths.EAST + District.WEST_LAMP.z * Paths.FRONT
		MILLER: return -6.46 * Paths.EAST - 4.13 * Paths.FRONT
		SEXTON: return 6.69 * Paths.EAST - 3.1 * Paths.FRONT
		SMITH: return -6.28 * Paths.EAST + 1.86 * Paths.FRONT
		MERCHANT: return 6.95 * Paths.EAST + 2.09 * Paths.FRONT
		RESIDENT: return 5.91 * Paths.EAST + 4.59 * Paths.FRONT
		STAIRS: return 2.98 * Paths.EAST - 1.15 * Paths.FRONT
	return target


func _ready() -> void:
	_rng.seed = 1817
	_ground()
	_workshops()
	_place(landmark(STAIRS), PI / 4)
	_bronze_dust()
	_plaque()
	for role: Vector2 in [SMITH, MERCHANT, RESIDENT]:
		var facing := landmark(role).direction_to(role)
		_person(role, atan2(facing.x, facing.y))
	_finish(1.29)
	for side in [-1, 1]:
		var district := District.new()
		district.rotation.y = PI / 4
		var person := landmark(MILLER if side < 0 else SEXTON)
		var post := landmark(FEN if side < 0 else FROST)
		district.build(side, _local(person), _local(post))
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
		_board.position = Vector3(BOARD.x, 0, BOARD.y)
		_board.build(cleared)


func _display(district: District, id: String, keepsakes: Array[String]) -> void:
	var relic := district.get_node_or_null(TombRelic.NAMES[id]) as TombRelic
	if not relic and id in keepsakes:
		relic = TombRelic.new()
		relic.keepsake(id)
		relic.position = Vector3(-7.34, 0, -4.62) if id == TombRelic.Story.RILL else Vector3(7.67, 0, -1.82)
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


static func _local(point: Vector2) -> Vector3:
	return Vector3(point.dot(Paths.EAST), 0, point.dot(Paths.FRONT))


func _ground() -> void:
	var yard := MeshInstance3D.new()
	yard.name = "November"
	yard.rotation.y = PI / 4
	var plane := PlaneMesh.new()
	plane.size = Vector2(128, 128)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://art/november.gdshader")
	surface.set_shader_parameter("village", preload("res://art/november.png"))
	var slope := CAMERA_OFFSET.normalized().y
	surface.set_shader_parameter("span", Vector2(24, 15 / slope))
	plane.material = surface
	yard.mesh = plane
	yard.position.y = -0.015
	yard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(yard)
	var mist := preload("res://art/november_mist.gd").new(slope)
	mist.rotation.y = PI / 4
	add_child(mist)


func _workshops() -> void:
	_place(Vector2.ZERO, PI / 4)
	var scale_frame := _frame.basis.scaled(Vector3.ONE * 0.72)
	Models.place(self, STORY_PROPS, "BirdScale", _frame * Vector3(-8.71, 0, 3.03), scale_frame)
	var linen := Models.Sculpture.raiment()
	linen.set_shader_parameter("livery", Color("4a4844"))
	Models.place(self, STORY_PROPS, "TornCoat", _frame * Vector3(9.5, -0.21, 3.83), scale_frame, linen)
	_halo(_frame * Vector3(-8.29, 0.43, 1.08), 1.2, FIRE, 0.23)
	_light(Vector3(-7.54, 0.88, 1.05), FIRE, 1.02, 2.6)
	const FORMS := [1, 1, 0, 2]
	for i in BARRELS.size():
		var at: Vector2 = BARRELS[i]
		var frame := Transform3D(_frame.basis, Vector3(at.x, 0, at.y))
		barrels.append(Shapes.Cask.new(frame, FORMS[i]))


func _plaque() -> void:
	const Inscription = preload("res://art/inscription.gd")
	const MARKS = preload("res://game/descent.gd").INSCRIPTIONS
	_memorial.name = "Memorial"
	_memorial.transform = _frame
	_memorial.hide()
	add_child(_memorial)
	for side in [-1, 1]:
		_memorial._box(Vector3(side * 0.94, 0.8, PLAQUE.z), Vector3(0.11, 1.6, 0.11), Color("443d39"))
	_memorial._finish()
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
	water.scale = Vector3.ONE * 0.63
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
	var cloth := Color("593f3b") if role == MERCHANT else Color("48454a")
	var person := Resident.new().model(kind, cloth)
	person.transform = _frame
	_contact(person.position, 1.69, 1.14, _frame.basis)
	if role == MERCHANT:
		person.scale = Vector3.ONE * 0.95
	add_child(person)
	if role == RESIDENT:
		var lamp := Resident.STAFF + Vector3.UP * 1.443
		_lamp_spot = _frame * lamp
		_fixture(_lamp_spot, LIGHT, _frame.basis.scaled(Vector3.ONE * 0.6))
		_halo(_lamp_spot, 0.91, FIRE, 0.21)
		_light(lamp + Vector3(0.17, 0.11, 0.085), FIRE, 0.61, 2.1)
