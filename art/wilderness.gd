extends "res://art/village_parts.gd"

const Blackthorn = preload("res://art/blackthorn.gd")
const Quartz = preload("res://art/quartz.gd")
const Waterline = preload("res://art/waterline.gd")
const Gallery = preload("res://art/gallery.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Room = preload("res://game/room.gd")
const RUINS = preload("res://art/shrines.glb")
const BARK := Color("543929")
const STONE := Color("445465")
const FERN := Color("587641")
const BRASS := Color("bf8449")
const FOG := preload("res://art/mist.gdshader")
const CURRENT := preload("res://art/current.gdshader")

var soil := ShaderMaterial.new()
var _jewels := Architecture.Parts.new()
var _tide: float
var _frost := false
var _grove := false
var _tint: Color
var _rng := RandomNumberGenerator.new()
var _half: Vector2


func build(crypt, room: Room, value: int) -> void:
	_rng.seed = value
	_frost = room.hall.expedition == Dungeon.Expedition.FROST
	name = "Frost" if _frost else "Fen"
	_tint = Color("80bfff") if _frost else Color("81edb0")
	_grove = room.hall.expedition == Dungeon.Expedition.GROVE
	if _grove:
		name = "Grove"
		_tint = Color("ffbf76")
	_half = room.bounds.end
	_ground(room)
	_water(room)
	for gap in room.hall.gaps:
		_bank(gap)
	_border(room)
	_route(room)
	_dress(room)
	for pier in room.hall.piers:
		_cover(crypt, pier)
	if not _jewels.transforms.is_empty():
		_jewels.build(self, Models.mesh(RUINS, "Jewel"), _luminous(2.4))
		_jewels = Architecture.Parts.new()
	_finish()
	var haze := Gallery._sheet(self, "Mist", room.bounds.size * 1.45, FOG)
	haze.position.y = 0.3
	_weather(room.bounds)


func _ground(room: Room) -> void:
	# Ausgesparte Quadrate sind echte Löcher. Ihre Maße entsprechen den
	# Hindernissen der Wegsuche. Die äußere Plattenreihe wird feuchter.
	var floor_mesh := SurfaceTool.new()
	floor_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	floor_mesh.set_normal(Vector3.UP)
	# Bei ungerader Breite oder Tiefe schließen halbe Randplatten die Ufer.
	for x in range(-ceili(_half.x), ceili(_half.x)):
		for z in range(-ceili(_half.y), ceili(_half.y)):
			var start := Vector2(x, z).max(-_half)
			var end := Vector2(x + 1, z + 1).min(_half)
			var point := (start + end) * 0.5
			var coast := 0.0
			for gap in room.hall.gaps:
				if gap.has_point(point):
					coast = -1.0
					break
				if gap.grow(1.0).has_point(point):
					coast = 0.78
			if coast < 0:
				continue
			floor_mesh.set_color(Color(coast, 0, 0))
			var p := Vector3(start.x, -0.011, start.y)
			var q := Vector3(end.x, p.y, start.y)
			var r := Vector3(end.x, p.y, end.y)
			var s := Vector3(start.x, p.y, end.y)
			for corner in [p, q, r, p, r, s]:
				floor_mesh.add_vertex(corner)
	var land := MeshInstance3D.new()
	land.mesh = floor_mesh.commit()
	soil.shader = preload("res://art/terrain.gdshader")
	soil.set_shader_parameter("grain", Ashlar.grain())
	soil.set_shader_parameter("frost", _frost)
	soil.set_shader_parameter("grove", _grove)
	soil.set_shader_parameter("half_room", _half)
	soil.set_shader_parameter("shift", Vector2(_rng.randf(), _rng.randf()) * 88.0)
	land.material_override = soil
	add_child(land)


func _water(room: Room) -> void:
	var water := Gallery._sheet(self, "Water", room.bounds.size + Vector2(110, 110), CURRENT)
	_tide = -0.73 if _frost else -0.21
	water.position.y = _tide
	var shader := water.material_override as ShaderMaterial
	Waterline.scatter(water, room, _frost, _rng.seed)
	shader.set_shader_parameter("shore", _half)
	shader.set_shader_parameter("frozen", _frost)
	shader.set_shader_parameter("deep", Color("160f39") if _frost else Color("041b19"))
	shader.set_shader_parameter("shallow", Color("5477db") if _frost else Color("34b583"))
	shader.set_shader_parameter("flow", -0.32 if _frost else 0.79)


func _bank(gap: Rect2) -> void:
	# Bankabbrüche und Schilf brechen die gerade Uferkante.
	for j in 4:
		var step := Vector2.from_angle(j * PI * 0.5).round()
		var outward := step.orthogonal()
		var length := roundi(gap.size.dot(step.abs()))
		var point := gap.get_center() + 0.5 * (outward - step) * gap.size
		var footing := gap.get_center() + 0.5 * outward * (gap.size + Vector2.ONE * 0.17)
		var frame := Basis(Vector3.UP, -step.angle())
		var edge := frame * Basis.from_scale(Vector3(length + 0.19, 0.955, 0.19))
		_scatter(COAST, "Ledge", Vector3(footing.x, -0.51, footing.y), edge, STONE if _frost else BARK)
		for i in length * 2:
			var p := point + step * (0.25 + 0.5 * i) + outward * _rng.randf_range(-0.15, 0.06)
			var at := Vector3(p.x, -0.11, p.y)
			var scale := _rng.randf_range(0.16, 0.37)
			var size := Vector3(scale * 1.32, _rng.randf_range(0.36, 0.56), scale * 1.32)
			_scatter(COAST, "Bank", at + Vector3.DOWN * 0.32,
				Basis(Vector3.UP, i) * Basis.from_scale(size), STONE if _frost else FERN.darkened(0.31))
			if _frost:
				if i % 4 == 1:
					Quartz.cluster(self, at, _rng.randf_range(0.38, 0.87), i)
			else:
				_reeds(at, i % 3 == 1)
	var c := gap.get_center()
	_light(Vector3(c.x, 0.58, c.y), _tint, 2.92, 4.85)


func _reeds(at: Vector3, tall: bool) -> void:
	for i in 7:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * i)
		var tip := at + ray * _rng.randf_range(0.12, 0.36) + Vector3.UP * _rng.randf_range(0.22, 0.53)
		var cattail := tall and i % 3 == 1
		if cattail:
			tip.y += 0.25
		_stem(at, tip, cattail, Color.WHITE.darkened(_rng.randf_range(0, 0.28)))


func _border(room: Room) -> void:
	for direction: Vector2i in Dungeon.DIRECTIONS:
		var axis := Vector2(direction)
		var along := axis.orthogonal()
		var center := axis * _half
		var count := roundi(along.abs().dot(_half))
		var tall := direction.x + direction.y < 0
		var open := direction in room.doors
		for i in range(-count, count):
			if open and absi(i) < 2:
				continue
			var p := center + along * (i + 0.5) + axis * _rng.randf_range(0.16, 0.62)
			var root := Vector3(p.x, -0.87, p.y)
			var height := _rng.randf_range(1.28, 2.38) if tall else _rng.randf_range(0.73, 1.22)
			var rock := Basis(Vector3.UP, i) * Basis.from_scale(Vector3(1.25, height, 1.25))
			_scatter(COAST, "Bank", root, rock, STONE.darkened(_rng.randf() * 0.44))
			if not _frost:
				_reeds(root + Vector3.UP * (height - 0.12), tall)
			if tall and i % 4 == 0:
				var far := _rng.randf_range(1.35, 3.82)
				var base := root + Vector3(axis.x * far, 0.6, axis.y * far)
				var h := _rng.randf_range(3.0, 8.5)
				if _frost:
					Quartz.cluster(self, base, h, i)
				else:
					Blackthorn.plant(self, base, h, i)
			elif _frost and i % 3 == 1:
				Quartz.cluster(self, root + Vector3.UP * 0.4, height, i)
		if open:
			_door(center, axis)


func _door(center: Vector2, axis: Vector2) -> void:
	var side := axis.orthogonal()
	var turn := Basis(Vector3.UP, -side.angle())
	for j in 11:
		var at := center + axis * (0.35 + j * 0.28)
		_scatter(RUINS, "Slate" if _frost else "Sill", Vector3(at.x, -0.09, at.y), turn)
	for sign_value: int in [-1, 1]:
		var p := center + side * sign_value * 1.65
		var post := Vector3(p.x, 0.0, p.y)
		_scatter(RUINS, "ColdPost" if _frost else "DoorPost", post, turn)
		_fixture(post + Vector3.UP * 1.51, _tint, turn.scaled(Vector3.ONE * 0.81))
	var inside := center - axis
	_light(Vector3(inside.x, 1.73, inside.y), Color("ffac56"), 3.8, 5.4)


func _jewel(at: Vector3, size: Vector3, tint: Color) -> void:
	_jewels.add(Transform3D(Basis.from_scale(size), at), tint)


func _route(room: Room) -> void:
	var cache := room.variant == Dungeon.CACHE
	var junction := room.variant == Dungeon.HUB
	if _frost or cache:
		# Ein im Eis versunkener Stern, am Schrein mit einem zweiten Kranz.
		var radius := 2.64 if cache else (3.15 if junction else 4.35)
		for i in 60:
			var turn := Basis(Vector3.UP, TAU * i / 60)
			var center := turn.x * radius
			if not room.walkable(Vector2(center.x, center.z)):
				continue
			var spike := i % 5 == 0
			var size := Vector3(1.0, 0.3 if spike else 1.0, radius)
			_scatter(RUINS, "Starpoint" if spike else "Inlay", center,
				turn * Basis.from_scale(size), BRASS if cache else Color("8ba3da"))
			var inset := Vector2(center.x, center.z) * 0.89
			if room.walkable(inset):
				if spike:
					_jewel(center * 0.89, Vector3(0.09, 0.023, 0.09), _tint)
				else:
					_scatter(RUINS, "Inlay", center * 0.89, turn * Basis.from_scale(Vector3(0.4, 1, 1.3)), _tint)
			if cache and room.walkable(Vector2(center.x, center.z) * 0.68):
				_scatter(RUINS, "Inlay", center * 0.68, turn * Basis.from_scale(Vector3(0.62, 1, 1.66)), BRASS)
		if cache:
			_light(Vector3(0, 2.42, 0), Color("ffbc6c"), 5.0, 5.9)
		return
	var path_width := 2.7 if junction else 1.67
	for axis in [Vector2.RIGHT, Vector2.DOWN]:
		var length := roundi(_half.dot(axis)) * 3
		for j in range(-length, length):
			var at: Vector2 = axis * ((j + 0.5) / 3.0)
			if not room.walkable(at) or (axis == Vector2.DOWN and absf(at.y) < path_width * 0.51):
				continue
			var rot := Basis(Vector3.UP, -axis.angle() + _rng.randf_range(-0.02, 0.02))
			var width := path_width * _rng.randf_range(0.9, 1.07)
			var p := Vector3(at.x, -0.071, at.y)
			var tint := Color.WHITE.darkened(_rng.randf_range(0.0, 0.38))
			# Auch die seitlichen Enden der gedrehten Bohlen dürfen kein Wasser überdecken.
			var span := rot.x.abs() * 0.313 + rot.z.abs() * width
			var size := Vector2(span.x, span.z)
			var footprint := Rect2(at - size * 0.5, size)
			if not room.hall.gaps.any(func(gap: Rect2): return gap.intersects(footprint)):
				_scatter(RUINS, "Plank", p, rot * Basis.from_scale(Vector3(1, 1, width)), tint)


func _dress(room: Room) -> void:
	# Zwei weitere Uferstaffeln lösen die scharfe Spielfeldkante im Nebel auf.
	var rocks := Architecture.Parts.new()
	for direction: Vector2i in Dungeon.DIRECTIONS:
		var axis := Vector2(direction)
		var along := axis.orthogonal()
		var far := axis.x + axis.y < 0
		for i in 28:
			var dist := _rng.randf_range(1.46, 9.8)
			var pos := _half * (axis + along * _rng.randf_range(-1.25, 1.25)) + axis * dist
			if direction in room.doors and absf(pos.dot(along)) < 2.2:
				continue
			var width := _rng.randf_range(0.35, 1.96)
			var at := Vector3(pos.x, -1.35, pos.y)
			var height := _rng.randf_range(1.45, 3.63) if far else _rng.randf_range(0.65, 1.61)
			var rock := Color("5970ac") if _frost else Color("41605c")
			var diameter := minf(2.42 * width, dist * 1.72)
			var span := Vector3(diameter, height, diameter * 0.83)
			var frame := Basis(Vector3.UP, 2.4 * i) * Basis.from_scale(span)
			rocks.add(Transform3D(frame, at + Vector3.UP * height * 0.5), rock.darkened(dist * 0.047))
			if _frost and i % 4 == 2:
				Quartz.cluster(self, at, height + 0.81, i * 0.72)
			if not _frost and height > 1.24:
				_reeds(at + Vector3.UP * (height - 0.09), far)
	var wet := ShaderMaterial.new()
	wet.shader = preload("res://art/reef.gdshader")
	wet.set_shader_parameter("tide", _tide)
	wet.set_shader_parameter("grain", Ashlar.grain())
	rocks.build(self, Architecture.Outcrop.mesh(), wet).name = "Reef"
	for i in (84 if _frost else 185):
		var pos := _half * Vector2(_rng.randf_range(-0.96, 0.96), _rng.randf_range(-0.96, 0.96))
		if pos.distance_to(Dungeon.START) < 0.97 or minf(absf(pos.x), absf(pos.y)) < 1.7:
			continue
		if not room.walkable(pos) or room.hall.floor_height(pos) > 0:
			continue
		var root := Vector3(pos.x, -0.07, pos.y)
		if _frost:
			var size := Basis.from_scale(Vector3(0.44, _rng.randf_range(0.087, 0.23), 0.44))
			_scatter(COAST, "Needles", root, Basis(Vector3.UP, pos.x) * size)
		else:
			for leaf in 6:
				var turn := Basis(Vector3.UP, 2.4 * leaf + pos.x)
				var height := _rng.randf_range(0.19, 0.51)
				var scale := Basis.from_scale(Vector3(0.295, height, 0.295))
				_scatter(FLORA, "Fern", root, turn * scale)
			if i % 6 == 1:
				_scatter(FLORA, "Bloom", root + Vector3.UP * 0.32, Basis.IDENTITY, Color("fa9352"))
	if room.variant == Dungeon.CACHE:
		_shrine()
	elif room.variant == Dungeon.EXIT:
		_choir()
	elif room.variant == Dungeon.HUB:
		_crossing(room)


func _shrine() -> void:
	# Kerzen in einer schmalen Fassung lassen die Fläche am Fund frei.
	var motif := "Flower" if _grove else ("SnowStar" if _frost else "Thorns")
	Models.place(self, RUINS, motif, Vector3.ZERO)
	const FIXTURES = preload("res://art/fixtures.glb")
	var candles := Architecture.Parts.new()
	var flames := Architecture.Parts.new()
	for i in 12:
		var turn := Basis(Vector3.UP, TAU * i / 12)
		var p := turn.x * 1.86
		if not _frost and i % 2:
			_reeds(p, false)
		for j in 3:
			var height := _rng.randf_range(0.13, 0.35)
			var foot := p + turn.z * j * 0.13
			var scale := Basis.from_scale(Vector3(1.33, height / 0.2, 1.33))
			candles.add(Transform3D(scale, foot), Color.WHITE)
			flames.add(Transform3D(turn, foot + Vector3.UP * height), Color.WHITE)
	candles.build(self, Models.mesh(FIXTURES, "Candle"), Models.Sculpture.raiment()).name = "Candles"
	var unlit := StandardMaterial3D.new()
	unlit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	unlit.albedo_color = Color(1.89, 0.93, 0.41)
	flames.build(self, Models.mesh(FIXTURES, "WickLight"), unlit)
	_jewel(Vector3(0, 0.008, 0), Vector3(0.62, 0.072, 0.62), _tint)


func _choir() -> void:
	# Die Ruine steht hinter der begehbaren Fläche. Die offenen Bögen
	# lassen zwischen den Strebepfeilern Himmel und Sumpf durchscheinen.
	var width := _half.x * 0.3
	for i: int in [-2, -1, 1, 2]:
		var origin := Vector3(i * width, 0, -_half.y - 0.97)
		var stone := Color("9db5e8") if _frost else Color("bca68d")
		var base := 4.93 - 0.72 * absf(i)
		for side: int in [-1, 1]:
			var foot := origin + Vector3.RIGHT * side * width * 0.41
			_scatter(RUINS, "ChoirPillar", foot, Basis.from_scale(Vector3(1, base, 1)), stone)
			if _frost:
				Quartz.cluster(self, foot + Vector3.UP * base, 1.8, i)
		for part in 16:
			if not _frost and i == -2 and part in range(3, 8):
				continue
			var frame := Basis(Vector3.BACK, PI * ((part + 0.5) / 16.0 - 0.5))
			var at := origin + Vector3.UP * base + frame.y * width * 0.41
			var wedge := frame * Basis.from_scale(Vector3(width * 0.078, 1, 1))
			_scatter(RUINS, "ArchStone", at, wedge, stone)
			if part % 3 == 2:
				var length := _rng.randf_range(0.56, 1.85)
				_scatter(RUINS, "Pendant", at, Basis.from_scale(Vector3(1, length, 1)))
				_jewel(at + Vector3.DOWN * length, Vector3(0.173, 0.29, 0.173), _tint)


func _crossing(room: Room) -> void:
	for gap in room.hall.gaps:
		var center := gap.get_center()
		if _frost:
			for j in 9:
				var p := gap.position.y + (j + 0.5) * gap.size.y / 9
				var beam := Vector3(center.x, -0.35, p)
				var tilt := Basis(Vector3.UP, 0.167 * sin(j))
				_scatter(RUINS, "Sunken", beam, tilt * Basis.from_scale(Vector3(gap.size.x + 0.3, 1, 1)))
				_jewel(beam + Vector3.UP * 0.16, Vector3(0.16, 0.05, 0.14), _tint)
		else:
			for sign_value in [-1, 1]:
				var last := Vector3.ZERO
				for i in 6:
					var root := Vector3(gap.position.x + gap.size.x * (i + 0.5) / 6, -0.31,
						center.y + sign_value * 1.24)
					_scatter(RUINS, "RailPost", root)
					var top := root + Vector3.UP * 0.86
					if i > 0:
						var width := Basis.from_scale(Vector3(top.x - last.x, 1, 1))
						_scatter(RUINS, "Handrail", last.lerp(top, 0.5), width)
					last = top


func _cover(crypt, rect: Rect2) -> void:
	var p := rect.get_center()
	var root := Vector3(p.x, 0, p.y)
	_scatter(COAST, "Footing", root, Basis.IDENTITY, STONE if _frost else BARK)
	# Die niedrige Wurzel markiert weiterhin den gesperrten Boden, wenn
	# sich eine Figur hinter Krone oder Kristall befindet.
	crypt._box(root + Vector3.UP * 0.16, Vector3(1.08, 0.24, 1.08), STONE)
	var height := _rng.randf_range(3.34, 4.74)
	var group: MultiMeshInstance3D = crypt._obstacle(rect.grow(0.34), 0.0, height)
	crypt._obstacles.append(group)
	if _frost:
		Quartz.cluster(group, root, height, _rng.randf() * TAU)
	else:
		Blackthorn.plant(group, root, height, _rng.randf() * TAU)
	for i in 9:
		var angle := TAU * i / 9
		var at := root + Vector3(cos(angle), 0.0, sin(angle)) * 0.83
		if _frost:
			var scale := Basis.from_scale(Vector3(0.33, _rng.randf_range(0.27, 0.58), 0.33))
			_scatter(COAST, "Needles", at, Basis(Vector3.UP, angle) * scale)
		else:
			var shape := Basis(Vector3.UP, angle) * Basis.from_scale(Vector3(0.19, 0.39, 0.19))
			_scatter(preload("res://art/nightwood.glb"), "Cap", at, shape)


func _weather(bounds: Rect2) -> void:
	var snow := MultiMeshInstance3D.new()
	snow.name = "Spores" if _grove else ("Snow" if _frost else "Fireflies")
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_custom_data = true
	field.instance_count = 416 if _grove else (860 if _frost else 196)
	var plane := QuadMesh.new()
	var flakes := ShaderMaterial.new()
	flakes.shader = preload("res://art/flurries.gdshader")
	flakes.set_shader_parameter("frost", _frost)
	flakes.set_shader_parameter("grove", _grove)
	plane.material = flakes
	field.mesh = plane
	for i in field.instance_count:
		var p := bounds.position + bounds.size * Vector2(_rng.randf(), _rng.randf())
		var at := Vector3(p.x, _rng.randf_range(0.49, 2.38), p.y)
		field.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		field.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	snow.multimesh = field
	snow.extra_cull_margin = 7.0
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)
