extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Descent = preload("res://game/descent.gd")
const Models = preload("res://art/models.gd")
const Hall = preload("res://game/hall.gd")


# Ohne GPU liefert der Dummy-Renderer für MultiMesh nur Identitäten.
# Die Platzierung deshalb vor der Übergabe an den Renderer prüfen.
class Probe extends Crypt:
	var placements := {}

	func _model(source: PackedScene, part: StringName, at: Vector3,
			frame := Basis.IDENTITY, tint := Color.WHITE) -> void:
		if part in [&"Procession", &"Cleats", &"Firewalk", &"PitLamp", &"Frame"] or part.ends_with("Top"):
			if not placements.has(part):
				placements[part] = []
			placements[part].append(Transform3D(frame, at))
		super(source, part, at, frame, tint)


func run(check: Callable) -> void:
	var vault := Probe.new()
	_wick_positions(check)
	var descent := Descent.new(1873)
	for depth in 3:
		var plan := descent.floors[depth].plan
		var room := plan.room(Descent.Dungeon.ENTRY)
		vault.placements.clear()
		vault.build(room, plan.seed_value, plan.stairs(Descent.Dungeon.ENTRY), false, depth)
		_stairs(check, vault, room.hall, depth)
		_lighting(check, vault, depth)
		match depth:
			0:
				_candles(check, vault.get_node("Sarcophagus"))
				var top := Models.mesh(Crypt.HALLS, "Inlay").get_aabb().end.y
				check.call(top < 0.02, "Die Rosette bleibt unter dem Bodenring der Figur")
			1:
				_round_machine(check, vault, "Minecart", &"PitLamp")
			2:
				_round_machine(check, vault, "Ladle", &"Frame")
				var heat := vault.find_children("Updraft", "MeshInstance3D", true, false)
				check.call(heat.size() == room.pillars.size() - 1, "Ein Funkenzug pro Schmelzofen")
				for sheet in heat:
					var oven := sheet.get_parent() as MultiMeshInstance3D
					vault._fade(oven, 0.5)
					check.call(sheet.get_instance_shader_parameter("fade_out") == 0.5,
						"Die Funken weichen mit dem Ofen")
	vault.free()


func _batch(root: Node, mesh: Mesh) -> MultiMesh:
	for group in root.find_children("*", "MultiMeshInstance3D", true, false):
		if group.multimesh.mesh == mesh:
			return group.multimesh
	return null


func _stairs(check: Callable, vault: Probe, hall: Hall, depth: int) -> void:
	var name: String = ["Procession", "Cleats", "Firewalk"][depth]
	var steps := _batch(vault, Models.mesh(Crypt.GATES, name))
	var top := _batch(vault, Models.mesh(Crypt.GATES, name + "Top"))
	check.call(steps and steps.instance_count == hall.treads.size() and top and top.instance_count == 1,
		"Jede Stufe und das Podest tragen den Belag " + name)
	if steps:
		for i in steps.instance_count:
			var step := hall.treads[i]
			var at: Transform3D = vault.placements[name][i]
			var box := at * steps.mesh.get_aabb()
			check.call(is_equal_approx(step.end.y, at.origin.y)
				and is_equal_approx(step.end.z, at.origin.z + Hall.RUN * 0.5)
				and box.end.y < step.end.y + 0.02, "Trittbelag folgt der tatsächlichen Stufe")
	if top:
		var at: Transform3D = vault.placements[name + "Top"][0]
		check.call(is_equal_approx(at.basis.x.length(), at.basis.z.length()),
			"Das Podest verzerrt die Medaillons nicht")


func _candles(check: Callable, group: Node) -> void:
	var flames := _batch(group, Models.mesh(Crypt.FIXTURES, "WickLight"))
	var glow := group.get_node("Candlelight") as MultiMeshInstance3D
	check.call(flames and glow and glow.multimesh.instance_count == flames.instance_count,
		"Jede Kerze erhält genau einen Lichtsaum")


func _wick_positions(check: Callable) -> void:
	var wicks := Crypt.Architecture.Parts.new()
	for i in 3:
		var frame := Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * (0.73 + i * 0.42))
		wicks.add(Transform3D(frame, Vector3(i - 8, 1.1 + i * 0.23, -2.91)), Color.WHITE)
	var halos := Crypt._candle_halos(wicks)
	for i in wicks.transforms.size():
		var at := halos.transforms[i].origin
		var wick := wicks.transforms[i]
		check.call(at.distance_to(wick.origin) < 0.1 and at.y > wick.origin.y,
			"Der Lichtsaum bleibt unmittelbar über dem Docht")


func _lighting(check: Callable, vault: Crypt, depth: int) -> void:
	var water := vault.get_node("DarkWell/Water") as MeshInstance3D
	var gate := vault.get_node("Gate") as MultiMeshInstance3D
	var shafts := vault.find_children("LightShaft", "MeshInstance3D", true, false)
	check.call(water.material_override.get_shader_parameter("depth") == depth,
		"Brunnenoberfläche folgt dem Material der Ebene")
	check.call(shafts.size() == 1 + mini(4, vault._spans.size()), "Licht nur an Tor und beleuchteten Bögen")
	_candles(check, gate)
	vault._fade(gate, 0.4)
	for child in [gate.get_node("Candlelight"), gate.get_node("LightShaft")]:
		check.call(is_equal_approx(child.get_instance_shader_parameter("fade_out"), 0.4),
			"Licht blendet gleichzeitig mit der Treppe aus")


func _round_machine(check: Callable, vault: Probe, title: String, key: StringName) -> void:
	var group := vault.get_node(title) as Node3D
	var frames: Array = vault.placements.get(key, [])
	check.call(frames.size() == 1, "%s steht einmal im Raum" % key)
	for at: Transform3D in frames:
		var frame := group.basis * at.basis
		check.call(is_equal_approx(frame.x.length(), frame.z.length())
			and is_equal_approx(frame.y.length(), frame.z.length()), "%s bleibt auch im Raum rund" % key)
