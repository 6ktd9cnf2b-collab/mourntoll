extends RefCounted

const Models = preload("res://art/models.gd")
const Crypt = preload("res://art/crypt.gd")
const Descent = preload("res://game/descent.gd")


func run(check: Callable) -> void:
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
