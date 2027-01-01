extends RefCounted

const Models = preload("res://art/models.gd")
const Crypt = preload("res://art/crypt.gd")
const Descent = preload("res://game/descent.gd")


func run(check: Callable) -> void:
	_casting(check)
	_mining(check)
	_burial(check)
	_wells(check)
	_bells(check)
	_fixtures(check)
	_gates(check)
	_landings(check)
	_halls(check)


func _library(stem: String, names: Array, check: Callable) -> PackedScene:
	var path := "res://art/%s.glb" % stem
	check.call(ResourceLoader.exists(path), "Blender-Export für " + stem)
	if not ResourceLoader.exists(path):
		return null
	var source: PackedScene = load(path)
	var model := source.instantiate()
	for part: String in names:
		var child := model.get_node_or_null(part) as MeshInstance3D
		check.call(child != null and child.mesh.get_surface_count() == 1
			and child.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != null,
			"Ein Netz mit den exportierten Farben für " + part)
	model.free()
	return source


func _halls(check: Callable) -> void:
	var source := _library("halls", ["Ashlar", "Arcade", "Votive", "Grille", "Seal",
		"TombColumn", "Pier", "Crossbeam", "Girder", "Runner", "Inlay", "Rubble"], check)
	if not source:
		return
	var crypt := Crypt.new()
	for seed_value in [13, 42]:
		var run := Descent.new(seed_value)
		for depth in 3:
			var plan := run.floors[depth].plan
			for i in [Descent.Dungeon.ENTRY, Descent.Dungeon.EXIT]:
				crypt.build(plan.room(i), plan.seed_value + i, plan.stairs(i),
					i == Descent.Dungeon.EXIT, depth)
				var mesh := Models.mesh(source, ["Arcade", "Crossbeam", "Girder"][depth])
				var used := false
				for group in crypt.find_children("*", "MultiMeshInstance3D", true, false):
					if group.multimesh.mesh == mesh and group.multimesh.instance_count > 0:
						used = true
				check.call(used, "Tragwerk für Ebene %d, Seed %d" % [depth, seed_value])
				check.call(crypt._ashlar == Models.mesh(source, "Ashlar"),
					"Boden, Sockel und Mauern nutzen denselben Werkstein")
	crypt.free()


func _gates(check: Callable) -> void:
	var source := _library("gates", ["Threshold", "Tread", "Trap", "StoneLeaf", "OakLeaf",
		"IronLeaf", "PitGate", "BlastGate", "Vestibule", "Boot", "Crossed", "Seam", "Star"], check)
	if not source:
		return
	var crypt := Crypt.new()
	var plan := Descent.new(13).floors[0].plan
	var room := plan.room(Descent.Dungeon.ENTRY)
	crypt.build(room, 13, plan.stairs(Descent.Dungeon.ENTRY), false)
	for step in room.hall.treads:
		var p := step.get_center()
		p.z = step.end.z - 0.16
		p.y = step.end.y
		var ray := Vector3(-12, -9.8, -12).normalized()
		var floor_point: Vector3 = Plane(Vector3.UP).intersects_ray(p, ray)
		var aim := crypt.pick_floor(Vector2(floor_point.x, floor_point.z), ray)
		check.call(aim.is_equal_approx(Vector2(p.x, p.z)), "Jede einzelne Trittkante ist anwählbar")
	crypt.free()
	for depth in 3:
		var hatch := preload("res://art/hatches.gd").new()
		hatch.breach(Vector3.ZERO, depth)
		hatch.advance(0.13)
		var model := Models.mesh(source, ["StoneLeaf", "OakLeaf", "IronLeaf"][depth])
		var leaves := false
		for child in hatch.get_children():
			if child is MultiMeshInstance3D and child.multimesh.mesh == model:
				leaves = child.multimesh.visible_instance_count == 2
		check.call(leaves, "Beide Lukenflügel auf Ebene %d sind sichtbar" % depth)
		hatch.advance(1.0)
		for child in hatch.get_children():
			if child is MultiMeshInstance3D:
				check.call(child.multimesh.visible_instance_count == 0, "Lukenflügel vollständig versenkt")
		hatch.free()


func _landings(check: Callable) -> void:
	const Dungeon = Descent.Dungeon
	var crypt := Crypt.new()
	var tread := Models.mesh(Crypt.GATES, "Tread")
	for area: String in Dungeon.Expedition.IDS + [Dungeon.Mill.ID]:
		var plan := Dungeon.new(1873, 0, Dungeon.VERSION, area)
		for index in [Dungeon.ENTRY, Dungeon.EXIT]:
			var room := plan.room(index)
			if not room.hall.gate.has_area():
				continue
			crypt.build(room, plan.seed_value + index, plan.stairs(index), index == Dungeon.EXIT)
			var gate := crypt.get_node("Gate") as MultiMeshInstance3D
			var center := room.hall.gate.get_center()
			var behind := Vector3(center.x - 2, 0, center.y - 2)
			crypt.reveal([behind], Vector3(12, 9.8, 12), 1)
			var edges := 0
			for part in crypt.find_children("*", "MultiMeshInstance3D", true, false):
				if part.multimesh.mesh == tread and part.get_parent() == crypt:
					edges += part.multimesh.instance_count
			check.call(not gate.visible and edges > 0 and not gate.get_children().any(func(child):
				return child is MultiMeshInstance3D and child.multimesh.mesh == tread),
				"Stufenkanten bleiben beim Ausblenden des Tors sichtbar · %s %d" % [area, index])
	crypt.free()


func _fixtures(check: Callable) -> void:
	var source := _library("fixtures", ["Brazier", "Holder", "Cage", "Glass", "Pendant",
		"Candle", "WickLight", "Link", "RedBanner", "BlueBanner", "RustBanner"], check)
	if not source:
		return
	var crypt := Crypt.new()
	for depth in 3:
		var plan := Descent.new(42).floors[depth].plan
		for i in [Descent.Dungeon.ENTRY, Descent.Dungeon.EXIT]:
			crypt.build(plan.room(i), plan.seed_value + i, plan.stairs(i),
				i == Descent.Dungeon.EXIT, depth)
			var gate := crypt.get_node("Gate")
			var part := "Brazier" if i == Descent.Dungeon.EXIT else "Candle"
			var group: MultiMeshInstance3D
			for child in gate.get_children():
				if child is MultiMeshInstance3D and child.multimesh.mesh == Models.mesh(source, part):
					group = child
			check.call(group != null and group.material_override == crypt._cover
				and group.multimesh.instance_count == (2 if part == "Brazier" else 12),
				"Feuerschalen und Kerzen markieren die beiden Treppen und blenden mit dem Tor aus")
	crypt.free()


func _bells(check: Callable) -> void:
	var source := _library("bells", ["Toll", "SplitToll", "Knocker", "BellFrame", "Yoke"], check)
	if not source:
		return
	var whole := Crypt.Bell.new(Crypt.Ashlar.grain())
	var broken := Crypt.Bell.new(Crypt.Ashlar.grain(), true)
	check.call(whole.mesh == Models.mesh(source, "Toll") and broken.mesh == Models.mesh(source, "SplitToll"),
		"Glockentor und Endarena verwenden getrennte Schalen")
	check.call(whole.clapper.mesh == broken.clapper.mesh and whole.bronze != broken.bronze,
		"Gleicher Klöppel, unabhängige Bronze für Glockenzorn und Glockenturm")
	for bell in [whole, broken]:
		var data: Array = bell.mesh.surface_get_arrays(0)
		var strength: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var dark := false
		var bright := false
		for point in strength:
			dark = dark or point.x < 0.2
			bright = bright or point.x > 0.9
		check.call(dark and bright, "Patina und erhabene Ringe glühen unterschiedlich")
		bell.free()


func _wells(check: Callable) -> void:
	var source := _library("wells", ["Rim", "Shaft", "Memorial", "Cross", "Hoist", "SaltShelf",
		"Rig", "Flue", "Mould"], check)
	if not source:
		return
	var crypt := Crypt.new()
	for depth in 3:
		var plan := Descent.new(42).floors[depth].plan
		crypt.build(plan.room(Descent.Dungeon.HUB), plan.seed_value+1, Vector2.INF, false, depth)
		var count := 0
		for group in crypt._obstacles:
			if not group.get_node_or_null("Water"):
				continue
			var crown := Models.mesh(source, ["Memorial", "Hoist", "Rig"][depth])
			for part in group.get_children():
				if part is MultiMeshInstance3D and part.multimesh.mesh == crown:
					check.call(part.get_instance_shader_parameter("wellhead") == true,
						"Die Oberfläche des Aufbaus erhält die Gebrauchsspuren des Brunnens")
					count += 1
		check.call(count == 2, "Beide Brunnen an der Wegscheide haben den Aufbau für Ebene %d" % depth)
	crypt.free()


func _burial(check: Callable) -> void:
	var source := _library("burial", ["Coffin", "Urn", "Lectern", "Leaf"], check)
	if not source:
		return
	var crypt := Crypt.new()
	crypt.build(Crypt.Room.new(0), 13, Vector2.INF, false)
	var group := crypt.get_node("Sarcophagus")
	for part in ["Coffin", "Urn", "Candle"]:
		var mesh := Models.mesh(Crypt.FIXTURES if part == "Candle" else source, part)
		check.call(group.get_children().any(func(node):
			return node is MultiMeshInstance3D and node.multimesh.mesh == mesh and node.material_override == crypt._cover),
			"Beigaben und Sarg blenden gemeinsam aus, auch " + part)
	crypt.free()


class WheelProbe extends Crypt:
	var wheels: Array[Transform3D] = []

	func _model(source: PackedScene, part: StringName, at: Vector3,
			frame := Basis.IDENTITY, tint := Color.WHITE) -> void:
		if part == &"Wheel":
			wheels.append(Transform3D(frame, at))
		super._model(source, part, at, frame, tint)


func _mining(check: Callable) -> void:
	var source := _library("mining", ["Cart", "Wheel", "Rock", "Crystal", "Vein", "Rail",
		"Sleeper", "Winch", "Pickaxe", "Plank", "Splinter"], check)
	if not source:
		return
	var crypt := WheelProbe.new()
	for seed_value in [13, 42, 1873, 1874]:
		crypt.wheels.clear()
		var room := Crypt.Room.new(seed_value % 4, [], 1)
		crypt.build(room, seed_value, Vector2.INF, false, 1)
		var cart := crypt.get_node("Minecart")
		var track := crypt._landmark(room).get_center()
		for wheel in crypt.wheels:
			var at: Transform3D = cart.transform * wheel
			var offset := absf(at.origin.z - track.y)
			check.call(is_equal_approx(at.basis.x.length(), at.basis.y.length()) and
				is_equal_approx(offset, cart.scale.z * 0.5) and is_equal_approx(at.origin.y - 0.266, 0.464),
				"Auf jeder Felsinsel steht das runde Rad auf der Schiene")
		check.call(crypt.wheels.size() == 4, "Vier Räder unter der Lore")
	check.call(Models.mesh(source, "Rail").get_aabb().end.y < 0.02, "Gleise liegen unter den Warnzeichen")
	crypt.free()


func _casting(check: Callable) -> void:
	var source := _library("casting", ["Furnace", "Stack", "Link", "Pipe", "Crucible", "Frame",
		"Ladle", "Pour", "MouldHalf", "Order", "Grate", "Bearing", "Lever", "FloorPlate",
		"Vents", "Bar", "Clamp", "Conduit"], check)
	if not source:
		return
	var crypt := Crypt.new()
	var sluice := preload("res://art/sluice.gd").new(crypt)
	check.call(crypt.lighting and crypt.lighting.fire_power > 0.0,
		"Einzeln montierte Schleuse besitzt bereits ein Lichtprofil")
	var channel := preload("res://game/channel.gd").new()
	var mask: PlaneMesh = sluice.mesh
	var center := Vector2(sluice.position.x, sluice.position.z)
	check.call(Rect2(center - mask.size * 0.5, mask.size) == channel.AREA and
		Models.mesh(source, "Grate").get_aabb().end.y < sluice.position.y,
		"Die Markierung deckt die ganze Gefahrenzone über dem Rost ab")
	channel.ready = true
	sluice.sync(channel)
	var waiting := sluice.arm.rotation.x
	channel.pull()
	sluice.sync(channel)
	check.call(sluice.arm.rotation.x != waiting and
		sluice.arm.position == Vector3(channel.LEVER.x, 0.32, channel.LEVER.y) and
		sluice.surface.get_shader_parameter("charge") == 0.0, "Der Hebel dreht am Lager, die Vorwarnung beginnt")
	channel.remaining = 0
	channel.heat = 1
	sluice.sync(channel)
	check.call(sluice.surface.get_shader_parameter("heat") == 1.0, "Glut nach dem Guss")
	channel.quench()
	sluice.sync(channel)
	check.call(sluice.surface.get_shader_parameter("heat") == 0.0 and
		not sluice.surface.get_shader_parameter("ready"), "Die verbrauchte Rinne kühlt aus")
	sluice.free()
	crypt.free()
	var mold := preload("res://art/casting_mold.gd").new(Vector2(5, 2))
	check.call(mold.get_node("Order").mesh == Models.mesh(source, "Order") and
		mold.position == Vector3(5, 0, 2), "Die Auftragsform steht am Abholpunkt")
	mold.free()
