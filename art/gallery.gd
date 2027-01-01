extends RefCounted

const Hall = preload("res://game/hall.gd")
const Room = preload("res://game/room.gd")
const Architecture = preload("res://art/architecture.gd")
const Relics = preload("res://art/relics.gd")
const Wellhead = preload("res://art/wellhead.gd")
const Ashlar = preload("res://art/ashlar.gd")
const WATER = preload("res://art/blackwater.gdshader")
const MIST = preload("res://art/mist.gdshader")
const SHAFT = preload("res://art/light_shaft.gdshader")
const STONE := Color("807463")
const PALE := Color("b8a688")
const SHALE := Color("49454a")
const IRON := Color("322f35")
const BRONZE := Color("b48049")
const TARNISH := Color("497774")
static var _beam_material: ShaderMaterial


# Alles unter Kniehöhe bleibt stehen, wenn ein Aufbau die Sicht verdeckt.
static func floor_details(f, room: Room) -> void:
	var hall := room.hall
	for pier in hall.piers:
		f._wall_base(pier)
		_fragments(f, pier.get_center())
	for well in hall.wells:
		var p := well.get_center()
		f._box(Vector3(p.x, 0.075, p.y), Vector3(well.size.x, 0.15, well.size.y), SHALE)
		# Die Farbwahl der zwanzig Sockelsteine steckt jetzt im Modell.
		for i in 20:
			f._rng.randf()
		f._model(Wellhead.WELLS, "Foot", Vector3(p.x, 0, p.y))
		_fragments(f, p)
	if hall.belfry.has_area():
		f._wall_base(hall.belfry)
	for step in hall.treads:
		_step(f, step)
		_runner(f, hall, step)
	if f._depth == 0:
		_aisles(f, hall.bounds)


static func _fragments(f, origin: Vector2) -> void:
	var rng: RandomNumberGenerator = f._rng
	for i in 23:
		var p := origin + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.86, 2.13)
		var width := rng.randf_range(0.04, 0.19)
		var tint := STONE.darkened(rng.randf_range(0.12, 0.64))
		var frame := Basis(Vector3.UP, rng.randf() * PI)
		f._model(f.HALLS, "Rubble", Vector3(p.x, 0.005, p.y),
			frame * Basis.from_scale(Vector3(width, 0.022, width * 0.65)), tint)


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
				f._box(center, width + across.abs() * 0.103 + Vector3.UP * 0.009, SHALE)
				f._box(center + Vector3.UP * 0.005, width + across.abs() * 0.029 + Vector3.UP * 0.005, BRONZE)
				if i % 2 == 0:
					f._box(center + Vector3.UP * 0.008, Vector3(0.14, 0.006, 0.14), BRONZE, PI / 4)


static func _runner(f, hall: Hall, step: AABB) -> void:
	var part: String = ["Procession", "Cleats", "Firewalk"][f._depth]
	var center := step.get_center()
	var edge := step.end.z
	var frame := Basis.from_scale(Vector3(1, Hall.RISE / 0.12, Hall.RUN / 0.34))
	f._model(f.GATES, part, Vector3(center.x, step.end.y, edge - Hall.RUN * 0.5), frame)
	if step == hall.treads[-1]:
		# Auf dem Podest liegt nur Stoff bzw. Metall, keine zusätzliche Stufenkante.
		var landing := step.end.z - hall.gate.end.y - Hall.RUN
		f._model(f.GATES, part + "Top", Vector3(center.x, step.end.y, edge - Hall.RUN - landing * 0.5),
			Basis.from_scale(Vector3(1, 1, landing / 0.96)))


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
			var width := (span - 0.31) / count
			var tint := STONE.lightened(f._rng.randf_range(0.0, 0.14))
			# Parts speichert linear, der Shader erwartet bei den Blender-Netzen sRGB.
			f._model(f.GATES, "Tread", p, frame * Basis.from_scale(Vector3(width, 1, 1)),
				tint.darkened(0.31).linear_to_srgb() if f._slate else tint)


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
	if f._slate:
		var opening: Vector2 = hall.gate.get_center() if hall.gate.has_area() else Vector2.ZERO
		opening = (opening + Vector2(-4.3, -3.1)).clamp(hall.bounds.position + Vector2.ONE, hall.bounds.end - Vector2.ONE)
		f._slate.set_shader_parameter("skylight", opening)
		var spot := Vector3(opening.x, 0, opening.y)
		_shaft(f, spot + Vector3(-3.2, 6, 2.1), spot, 5.2, Color("9bcaffcc"), "Skylight")
	var haze := _sheet(f, "Mist", hall.bounds.size, MIST)
	haze.position.y = 0.19
	haze.material_override.set_shader_parameter("soot", f._depth == 2)
	haze.material_override.set_shader_parameter("steam", f._shaft_floor == 27)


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
		f._rng.randf()
	var cap := base + Vector3.UP * (0.58 + rows * 0.56)
	if ruined:
		Wellhead.new(f, base).ruin()
	else:
		f._model(f.HALLS, "Pier", base)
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
				light.light_color = Color("ff9845") if f._slate else f.lighting.lamp_tint
				light.light_energy = f.VaultLight.LAMP_ENERGY * f.lighting.lamp_power
				light.spot_range = 7.0
				light.spot_angle = 52 * f.lighting.spread
				_shaft(arch, lamp, Vector3(lamp.x, 0, lamp.z),
					3.4 * f.lighting.spread, Color(light.light_color, f.lighting.lamp_power))


static func _shaft(parent: Node3D, source: Vector3, foot: Vector3, width: float,
		tint: Color, title := "LightShaft") -> void:
	# Die Fläche steht zwischen Lichtquelle und Auftreffpunkt quer zur Hallenkamera.
	if not _beam_material:
		_beam_material = ShaderMaterial.new()
		_beam_material.shader = SHAFT
	var sheet := QuadMesh.new()
	var axis := source - foot
	var side := Vector3(1, 0, -1).normalized()
	sheet.size = Vector2(width, axis.length() * 1.1)
	var beam := MeshInstance3D.new()
	beam.name = title
	beam.mesh = sheet
	beam.material_override = _beam_material
	beam.set_instance_shader_parameter("beam", tint)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.basis = Basis(side, axis.normalized(), side.cross(axis).normalized())
	beam.position = foot + axis * 0.55
	parent.add_child(beam)


static func _lintel(f, origin: Vector3, frame: Basis, span: float) -> Vector3:
	if f._depth == 0:
		var radius := span * 0.5 - 0.23
		Architecture.new(f, origin, frame).arch(Vector3.ZERO, "HighArch", radius / 3.2)
		return origin + Vector3.UP * (radius - 0.26)
	var beam := origin + Vector3.UP * 1.17
	f._model(f.HALLS, "Crossbeam" if f._depth == 1 else "Girder", beam,
		frame * Basis.from_scale(Vector3(span / 6, 1, 1)))
	return beam


static func _pendant(f, top: Vector3, frame: Basis) -> Vector3:
	var links := maxi(4, roundi((top.y - 3.23) / 0.143))
	_chain(f, top, frame, links)
	var lamp := top - Vector3.UP * (links * 0.143 + 0.29)
	f._model(f.FIXTURES, "Pendant", lamp, frame)
	var tint: Color = f.EMBER if f.lighting.original else f.lighting.lamp_tint * sqrt(f.lighting.lamp_power)
	f._model(f.FIXTURES, "Glass", lamp, frame.scaled(Vector3.ONE * 1.1), tint.linear_to_srgb())
	return lamp


static func _standard(f, cap: Vector3, frame: Basis) -> void:
	var bar := cap + frame * Vector3(0, -0.34, 0.67)
	# Die dreizehn Fransen sind jetzt Teil des Tuchs. Die Zufallsfolge bleibt gleich.
	for i in 13:
		f._rng.randf()
	f._model(f.FIXTURES, ["RedBanner", "BlueBanner", "RustBanner"][f._depth], bar, frame)


static func _well(f, rect: Rect2) -> void:
	var p := rect.get_center()
	var base := Vector3(p.x, 0, p.y)
	# Drei Steinlagen, Fassung und Rand hatten jeweils zwanzig Farbwerte.
	for i in 100:
		f._rng.randf()
	f._model(Wellhead.WELLS, "Shaft", base)
	f._model(Wellhead.WELLS, "Rim", base)
	var head := Wellhead.new(f, base)
	match f._depth:
		0: head.memorial()
		1: head.hoist()
		2: head.casting_rig()
	var group: MultiMeshInstance3D = f._obstacle(rect)
	group.name = "DarkWell"
	group.set_instance_shader_parameter("wellhead", true)
	for part in group.get_children():
		if part is MultiMeshInstance3D:
			part.set_instance_shader_parameter("wellhead", true)
	f._obstacles.append(group)
	var water := _sheet(group, "Water", Vector2.ONE * 2.18, WATER)
	water.position = base + Vector3.UP * 0.72
	water.material_override.set_shader_parameter("depth", f._depth)
	water.material_override.set_shader_parameter("dark", f._shaft_floor >= 37)
	var light: OmniLight3D = f._light(base + Vector3(0.62, 2.16, 0.69), group, 0.85)
	light.light_color = f.lighting.well_tint


static func _chain(f, at: Vector3, frame: Basis, links: int) -> void:
	for i in links:
		var pivot := at - Vector3.UP * 0.143 * i
		var turn := frame * Basis(Vector3.UP, PI / 2 if i % 2 else 0)
		f._model(f.FIXTURES, "Link", pivot, turn)


static func _gate(f, hall: Hall, is_exit: bool) -> void:
	var p := hall.gate.get_center()
	var foot := Vector3(p.x, hall.treads[-1].end.y, p.y)
	var spring := foot + Vector3.UP * 2.39
	if f._depth == 0:
		var arch := Architecture.new(f, spring, Basis.IDENTITY)
		arch.arch(Vector3.ZERO, "GateArch")
		arch.arch(Vector3.BACK * 0.25, "Arcade", 1.02 / 1.5, 0.42 / 0.48)
	f._model(f.GATES, ["Vestibule", "PitGate", "BlastGate"][f._depth], foot)
	var flames: Array[MeshInstance3D] = []
	for side: int in [-1, 1]:
		var post := foot + Vector3.RIGHT * side * 1.245
		if is_exit:
			var flame: MeshInstance3D = f._brazier(post + Vector3(0, 1.56, 0.59), f.Brazier.MARKER)
			if flame:
				flames.append(flame)
		else:
			Relics._candles(f, Transform3D(Basis.IDENTITY, post + Vector3.BACK * 0.58), f._rng, 6)
	var bell_gate: bool = is_exit and f._depth == 2 and f._shaft_floor == 0
	if bell_gate:
		f._model(f.Bell.BELLS, "Yoke", spring + Vector3.BACK * 0.4)
	var gate: MultiMeshInstance3D = f._obstacle(hall.gate)
	gate.name = "Gate"
	f._obstacles.append(gate)
	for flame in flames:
		flame.reparent(gate, false)
	var light: OmniLight3D = f._light(foot + Vector3(0, 1.51, 1.2), gate, 1.25)
	if not is_exit:
		light.light_color = Color("ffbe77") if f._slate else Color("9da8f4")
	if hall.expedition.is_empty():
		var energy: float = (0.25 if f._slate else 0.76) * f.lighting.fire_power
		_shaft(gate, foot + Vector3(0, 2.78, 0.36),
			foot + Vector3(0, -0.25, 2.81), 3.85 * f.lighting.spread, Color(light.light_color, energy))
	if bell_gate:
		f._bell(spring + Vector3.BACK * 0.4, gate)
