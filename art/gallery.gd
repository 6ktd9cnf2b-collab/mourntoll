extends RefCounted

const Hall = preload("res://game/hall.gd")
const Room = preload("res://game/room.gd")
const Architecture = preload("res://art/architecture.gd")
const Relics = preload("res://art/relics.gd")
const Wellhead = preload("res://art/wellhead.gd")
const Ashlar = preload("res://art/ashlar.gd")
const WATER = preload("res://art/blackwater.gdshader")
const MIST = preload("res://art/mist.gdshader")
const STONE := Color("807463")
const PALE := Color("b8a688")
const SHALE := Color("49454a")
const IRON := Color("322f35")
const BRONZE := Color("b48049")
const TARNISH := Color("497774")
const LAMP_ENERGY := 16.0


# Alles unter Kniehöhe bleibt stehen, wenn ein Aufbau die Sicht verdeckt.
static func floor_details(f, room: Room) -> void:
	var hall := room.hall
	for pier in hall.piers:
		f._wall_base(pier)
		_fragments(f, pier.get_center())
	for well in hall.wells:
		var p := well.get_center()
		f._box(Vector3(p.x, 0.075, p.y), Vector3(well.size.x, 0.15, well.size.y), SHALE)
		_course(f, Vector3(p.x, 0.21, p.y), 1.24, 0.34, 0.14, 0, STONE)
		_fragments(f, p)
	if hall.belfry.has_area():
		f._wall_base(hall.belfry)
	for step in hall.treads:
		_step(f, step)
	if f._depth == 0:
		_aisles(f, hall.bounds)


static func _fragments(f, origin: Vector2) -> void:
	var rng: RandomNumberGenerator = f._rng
	for i in 23:
		var p := origin + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.86, 2.13)
		var width := rng.randf_range(0.04, 0.19)
		f._box(Vector3(p.x, 0.005, p.y), Vector3(width, 0.022, width * 0.65),
			STONE.darkened(rng.randf_range(0.12, 0.64)), rng.randf() * PI)


static func _aisles(f, area: Rect2) -> void:
	# Eingelassene Messingspuren führen durch die beiden Schiffe zu den Toren.
	for axis in [Vector3.RIGHT, Vector3.BACK]:
		var across: Vector3 = axis.cross(Vector3.UP)
		var extent := int(area.end.x if axis == Vector3.RIGHT else area.end.y)
		for edge: int in [-1, 1]:
			for i in range(-extent, extent):
				if absi(i) < 3 or f._rng.randf() < 0.08:
					continue
				var center: Vector3 = axis * (i + 0.5) + across * edge * 1.63
				var width: Vector3 = axis * 0.984
				f._box(center, width + across.abs() * 0.21 + Vector3.UP * 0.009, SHALE)
				f._box(center + Vector3.UP * 0.005, width + across.abs() * 0.029 + Vector3.UP * 0.005, BRONZE)
				if i % 2 == 0:
					f._box(center + Vector3.UP * 0.008, Vector3(0.14, 0.006, 0.14), BRONZE, PI / 4)


static func _step(f, step: AABB) -> void:
	var center := step.get_center()
	var size := step.size
	f._box(center, size, SHALE)
	# Die Stirnfugen verspringen von Stufe zu Stufe.
	for i in 4:
		var frame := Basis(Vector3.UP, i * PI * 0.5)
		var span := size.x if i % 2 == 0 else size.z
		var edge := size.z if i % 2 == 0 else size.x
		var count := ceili(span / 0.89)
		var at := center + frame * Vector3(0, 0.021, edge * 0.5 - 0.155)
		for j in count:
			var p := at + frame.x * ((j + 0.5) / count - 0.5) * (span - 0.31)
			f._stone(p, Vector3((span - 0.31) / count - 0.012, 0.08, 0.31),
				STONE.lightened(f._rng.randf_range(0.0, 0.14)), frame)
		f._stone(at + frame * Vector3(0, 0, 0.158), Vector3(span, 0.034, 0.014), BRONZE, frame)


static func build(f, hall: Hall, is_exit: bool) -> void:
	var supports: Dictionary[Vector2, MultiMeshInstance3D] = {}
	for pier in hall.piers:
		var point := pier.get_center()
		var ruined := point.x + point.y > 4
		var group := _pier(f, pier, ruined)
		if not ruined:
			supports[point] = group
	_arcades(f, supports)
	for well in hall.wells:
		_well(f, well)
	if hall.gate.has_area():
		_gate(f, hall, is_exit)
	var haze := _sheet(f, "Mist", hall.bounds.size, MIST)
	haze.position.y = 0.19
	haze.material_override.set_shader_parameter("hot", f._depth == 2)


static func _sheet(parent: Node3D, title: String, size: Vector2, shader: Shader) -> MeshInstance3D:
	var surface := MeshInstance3D.new()
	surface.name = title
	var plane := PlaneMesh.new()
	plane.size = size
	surface.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("grain", Ashlar.grain())
	surface.material_override = material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(surface)
	return surface


static func _pier(f, rect: Rect2, ruined: bool) -> MultiMeshInstance3D:
	var p := rect.get_center()
	var base := Vector3(p.x, 0, p.y)
	var rows := 0 if ruined else 8
	f._box(base + Vector3.UP * 0.46, Vector3(1.33, 0.24, 1.33), PALE)
	for i in rows:
		var at := base + Vector3.UP * (0.86 + i * 0.56)
		var tint := STONE.darkened(f._rng.randf_range(0.05, 0.26))
		f._box(at, Vector3(0.98, 0.55, 0.98), tint)
		for side in 4:
			var frame := Basis(Vector3.UP, side * PI * 0.5)
			var corner := at + frame * Vector3(0.45, 0, 0.45)
			f._stone(corner, Vector3(0.27, 0.551, 0.27), STONE, frame * Basis(Vector3.UP, PI / 4))
		if i % 3 == 0:
			f._box(at - Vector3.UP * 0.22, Vector3(1.26, 0.085, 1.26), BRONZE if i else PALE)
	var cap := base + Vector3.UP * (0.58 + rows * 0.56)
	if ruined:
		Wellhead.new(f, base).ruin()
	else:
		for i in 4:
			var width := 1.27 + i * 0.12
			f._box(cap + Vector3.UP * (i * 0.15 + 0.075), Vector3(width, 0.146, width), STONE if i % 2 else PALE)
		_standard(f, cap, Basis(Vector3.UP, PI / 2 if p.x < p.y else 0))
	var group: MultiMeshInstance3D = f._obstacle(rect)
	f._obstacles.append(group)
	return group


static func _arcades(f, supports: Dictionary[Vector2, MultiMeshInstance3D]) -> void:
	# Nur die äußeren, kamerafernen Joche überspannen. Beide Stützen
	# müssen stehen, sonst würde der Bogen bei freier Sicht schweben.
	for a in supports:
		for b in supports:
			var along_x := a.y == b.y and a.y < -8 and a.x < b.x
			var along_z := a.x == b.x and a.x < -8 and a.y < b.y
			if not (along_x or along_z) or a.distance_to(b) > 10:
				continue
			var frame := Basis(Vector3.UP, 0 if along_x else PI / 2)
			var middle := a.lerp(b, 0.5)
			var origin := Vector3(middle.x, 3.78, middle.y)
			var span := a.distance_to(b)
			var top := _lintel(f, origin, frame, span)
			var lamp := _pendant(f, top, frame)
			var footprint := Rect2(a, b - a).grow(0.43)
			var arch: MultiMeshInstance3D = f._obstacle(footprint, lamp.y - 0.39)
			f._obstacles.append(arch)
			f._spans[arch] = [supports[a], supports[b]]
			# Vier weitere Kegel beleuchten die Seitenschiffe, unabhängig vom
			# Punktlichtbudget für Fackeln, Brunnen und Glocke.
			if f._spans.size() <= 4:
				var light := SpotLight3D.new()
				arch.add_child(light)
				light.position = lamp
				light.rotation.x = -PI / 2
				light.light_color = Color("9cd8ff") if f._depth == 1 else Color("ffaa5c")
				light.light_energy = LAMP_ENERGY
				light.spot_range = 7.0
				light.spot_angle = 52


static func _lintel(f, origin: Vector3, frame: Basis, span: float) -> Vector3:
	if f._depth == 0:
		var radius := span * 0.5 - 0.23
		Architecture.new(f, origin, frame).arch(Vector3.ZERO, radius, 0.63, 0.88)
		return origin + Vector3.UP * (radius - 0.26)
	var beam := origin + Vector3.UP * 1.17
	var material := Color("926340") if f._depth == 1 else IRON
	f._stone(beam, Vector3(span, 0.39, 0.49), material, frame)
	for side: int in [-1, 1]:
		var brace := beam + frame * Vector3((span * 0.5 - 1.21) * side, -0.91, 0)
		f._stone(brace, Vector3(0.28, 2.45, 0.27), material, frame * Basis(Vector3.BACK, side * 0.78))
		for x: float in [0.24, span * 0.5 - 1.96]:
			f._stone(beam + frame.x * side * x, Vector3(0.14, 0.47, 0.57), BRONZE, frame)
	return beam


static func _pendant(f, top: Vector3, frame: Basis) -> Vector3:
	var links := maxi(4, roundi((top.y - 3.23) / 0.143))
	_chain(f, top, frame, links)
	var lamp := top - Vector3.UP * (links * 0.143 + 0.29)
	for side: int in [-1, 1]:
		f._stone(lamp + Vector3.UP * side * 0.31, Vector3(0.56, 0.12, 0.56), BRONZE, frame)
		f._stone(lamp, Vector3(0.3, 0.56, 0.3), f.EMBER, Basis(Vector3.UP, side * PI / 8))
		for edge: int in [-1, 1]:
			f._box(lamp + Vector3(side * 0.19, 0, edge * 0.19), Vector3(0.052, 0.59, 0.052), IRON)
	return lamp


static func _standard(f, cap: Vector3, frame: Basis) -> void:
	var bar := cap + frame * Vector3(0, -0.34, 0.67)
	var cloth: Color = [Color("761e2c"), Color("295161"), Color("8c3d21")][f._depth]
	f._stone(bar, Vector3(1.58, 0.09, 0.096), BRONZE, frame)
	for i in range(-6, 7):
		var length: float = 2.8 - absf(i) * 0.12 - f._rng.randf_range(0.01, 0.22)
		var top := bar + frame * Vector3(i * 0.081, 0, 0.04 * sin(i * 1.8))
		f._stone(top - Vector3.UP * length * 0.5, Vector3(0.085, length, 0.067),
			BRONZE if absi(i) == 5 else cloth, frame)
	# Die gesprungene Glocke auf dem ausgefransten Tuch.
	for i in 6:
		var row := bar + frame * Vector3(0, -0.67 - i * 0.091, 0.092)
		f._stone(row, Vector3(0.19 + i * i * 0.016, 0.09, 0.022), BRONZE, frame)
	f._stone(bar + frame * Vector3(0, -1.26, 0.096), Vector3.ONE * 0.117, PALE, frame)


static func _course(f, at: Vector3, radius: float, width: float, height: float, offset: float, tint: Color) -> void:
	for i in 20:
		var frame := Basis(Vector3.UP, (i + offset) * TAU / 20)
		var size := Vector3(0.315 * (radius + width * 0.48), height, width)
		f._stone(at + frame.z * radius, size, tint.darkened(f._rng.randf_range(0, 0.16)), frame)


static func _well(f, rect: Rect2) -> void:
	var p := rect.get_center()
	var base := Vector3(p.x, 0, p.y)
	for row in 3:
		_course(f, base + Vector3.UP * (0.37 + row * 0.19), 1.14, 0.27, 0.183, 0.5 * (row % 2), STONE)
	_course(f, base + Vector3.UP * 0.84, 1.19, 0.32, 0.06, 0, TARNISH)
	_course(f, base + Vector3.UP * 0.96, 1.18, 0.46, 0.18, 0.5, PALE)
	var head := Wellhead.new(f, base)
	match f._depth:
		0: head.memorial()
		1: head.hoist()
		2: head.casting_rig()
	var group: MultiMeshInstance3D = f._obstacle(rect)
	group.name = "DarkWell"
	group.set_instance_shader_parameter("wellhead", true)
	f._obstacles.append(group)
	var water := _sheet(group, "Water", Vector2.ONE * 2.18, WATER)
	water.position = base + Vector3.UP * 0.72
	var light: OmniLight3D = f._light(base + Vector3(0.62, 2.16, 0.69), group, 0.85)
	light.light_color = [Color("ffcc87"), Color("95e6ff"), Color("ff773b")][f._depth]


static func _chain(f, at: Vector3, frame: Basis, links: int) -> void:
	for i in links:
		var pivot := at - Vector3.UP * 0.143 * i
		var turn := frame * Basis(Vector3.UP, PI / 2 if i % 2 else 0)
		for side: int in [-1, 1]:
			f._stone(pivot + turn.x * side * 0.044, Vector3(0.027, 0.17, 0.027), TARNISH, turn)
			f._stone(pivot + turn.y * side * 0.091, Vector3(0.104, 0.028, 0.028), BRONZE, turn)


static func _gate(f, hall: Hall, is_exit: bool) -> void:
	var p := hall.gate.get_center()
	var foot := Vector3(p.x, hall.treads[-1].end.y, p.y)
	var spring := foot + Vector3.UP * 2.39
	match f._depth:
		0:
			var arch := Architecture.new(f, spring, Basis.IDENTITY)
			arch.arch(Vector3.ZERO, 1.24, 0.43, 0.76)
			arch.arch(Vector3.BACK * 0.25, 1.02, 0.16, 0.42)
		1: _pithead(f, spring)
		2: _blast_door(f, spring)
	# Dunkle Öffnung mit hochgezogenem Fallgatter und zwei Ketten.
	for i in range(-8, 9):
		var x := i * 0.12
		var height := 2.39
		match f._depth:
			0: height += sqrt(1.08 - x * x)
			1: height += 0.33
			2: height += minf(0.81, 1.26 - absf(x))
		f._box(foot + Vector3(x, height / 2, -0.27), Vector3(0.124, height, 0.19), Color("080b11"))
		if i % 2 == 0:
			var length := 0.68 + 0.14 * cos(i * 1.4)
			var tip := foot + Vector3(x, height - length, -0.04)
			f._box(tip + Vector3.UP * length * 0.5, Vector3(0.063, length, 0.09), IRON)
			f._stone(tip, Vector3(0.1, 0.1, 0.08), BRONZE, Basis(Vector3.BACK, PI / 4))
	var flames: Array[MeshInstance3D] = []
	for side: int in [-1, 1]:
		var post := foot + Vector3.RIGHT * side * 1.245
		if f._depth == 0:
			for i in 6:
				f._box(post + Vector3.UP * (i + 0.5) * 0.4, Vector3(0.53, 0.39, 0.8), STONE if i % 2 else PALE)
		else:
			var tint := Wellhead.OAK if f._depth == 1 else IRON
			f._box(post + Vector3.UP * 1.35, Vector3(0.53, 2.7, 0.8), tint)
			if f._depth == 2:
				for i in 7:
					f._box(post + Vector3(0.27 * side, 0.74 + i * 0.18, 0), Vector3(0.04, 0.06, 0.57), f.EMBER)
		for y: float in [0.12, 0.41, 2.29]:
			f._box(post + Vector3.UP * y, Vector3(0.67, 0.14, 0.94), BRONZE)
		_chain(f, post + Vector3(0, 2.24, 0.48), Basis.IDENTITY, 11)
		if is_exit:
			flames.append(f._brazier(post + Vector3(0, 1.56, 0.59), false))
		else:
			Relics._candles(f, Transform3D(Basis.IDENTITY, post + Vector3.BACK * 0.58), f._rng, 6)
	var gate: MultiMeshInstance3D = f._obstacle(hall.gate)
	gate.name = "Gate"
	f._obstacles.append(gate)
	for flame in flames:
		flame.reparent(gate, false)
	var light: OmniLight3D = f._light(foot + Vector3(0, 1.51, 1.2), gate, 1.25)
	if not is_exit:
		light.light_color = Color("9da8f4")
	if is_exit and f._depth == 2:
		f._bell(spring + Vector3.BACK * 0.4, gate)


static func _pithead(f, spring: Vector3) -> void:
	# Ein gedrungener Türstock, dahinter die versetzten Bohlen der Verzimmerung.
	for i in 3:
		var cap := spring + Vector3(0, 0.44 + i * 0.238, 0)
		f._box(cap, Vector3(3.28 - 0.19 * i, 0.231, 0.8), Wellhead.OAK.darkened(i * 0.16))
	for side: int in [-1, 1]:
		var brace := spring + Vector3(side * 0.84, 0.03, 0.31)
		f._stone(brace, Vector3(0.23, 1.07, 0.18), Wellhead.OAK, Basis(Vector3.BACK, side * 0.78))
		for i in 3:
			var strap := spring + Vector3(side * (0.89 + 0.102 * i), 0.66, 0)
			f._box(strap, Vector3(0.086, 0.75, 0.84), IRON if i == 1 else BRONZE)
			f._box(strap + Vector3.BACK * 0.44, Vector3.ONE * 0.075, PALE)


static func _blast_door(f, spring: Vector3) -> void:
	# Abgekantete Eisenplatten schließen um die Aufhängung der Glocke.
	f._box(spring + Vector3.UP * 0.91, Vector3(1.49, 0.46, 0.83), IRON)
	for side: int in [-1, 1]:
		var seam := spring + Vector3(side * 0.95, 0.59, 0)
		var frame := Basis(Vector3.BACK, side * PI / 4)
		f._stone(seam, Vector3(0.58, 1.48, 0.82), IRON, frame)
		for i in 5:
			var rib := seam + frame.y * (0.26 * i - 0.52)
			f._stone(rib, Vector3(0.63, 0.107, 0.87), Wellhead.RUST, frame)
			f._stone(rib + Vector3.BACK * 0.45, Vector3.ONE * 0.082, PALE, frame)
