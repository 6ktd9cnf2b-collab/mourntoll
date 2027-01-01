extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Models = preload("res://art/models.gd")
const Wells = preload("res://art/wells.glb")
const Mirrors = preload("res://art/riddles.glb")
const Barrels = preload("res://art/barrels.glb")
const MAX_DEVIATION := 0.00085


func run(check: Callable) -> void:
	# Querschnitte der importierten Spielmodelle in Metern, auch bei gedrehter Achse.
	_contour(check, Wells, "Rim", 1.41)
	_contour(check, Wells, "Foot", 1.41)
	_contour(check, Wells, "Shaft", 0.985)
	_contour(check, Crypt.HALLS, "TombColumn", 0.66)
	_contour(check, Crypt.FIXTURES, "Brazier", 0.28)
	_contour(check, Crypt.Mine.MINING, "Wheel", 0.266, true)
	_contour(check, Crypt.Foundry.CASTING, "Crucible", 0.732)
	_contour(check, Crypt.Tomb.BURIAL, "Urn", 0.131)
	_contour(check, Mirrors, "Silver", 0.49, true)
	_contour(check, Crypt.Bell.BELLS, "Toll", 0.79)
	_contour(check, preload("res://art/vesture.glb"), "Buckler", 0.29, true)
	for kind in ["Mana", "Healing"]:
		_contour(check, preload("res://art/drops.glb"), kind, 0.261)
		_contour(check, preload("res://art/drops.glb"), kind + "Small", 0.08)
	_contour(check, preload("res://art/guard_gear.glb"), "Shield", 0.35, true, Vector2(0.08, -0.37), 1.42)
	_contour(check, preload("res://art/mill.glb"), "Rotor", 1.6355, true)
	_contour(check, preload("res://art/square.glb"), "BellSeal", 2.405)
	_contour(check, preload("res://art/waterfront.glb"), "Paddles", 2.38)
	_contour(check, preload("res://art/waterfront.glb"), "Rosette", 2.39)
	var shrines := preload("res://art/shrines.glb")
	_contour(check, shrines, "ChoirPillar", 0.57)
	_contour(check, shrines, "Flower", 1.9595)
	_contour(check, shrines, "DoorPost", 0.323)
	for form in 4:
		_contour(check, Barrels, "Barrel%d" % form, [0.235, 0.365, 0.32, 0.408][form])
		_barrel_flight(check, form)
	_normals(check)


func _contour(check: Callable, kit: PackedScene, key: String, radius: float,
		upright := false, center := Vector2.ZERO, stretch := 1.0) -> void:
	var vertices: PackedVector3Array = Models.mesh(kit, key).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var angles := PackedFloat32Array()
	for v in vertices:
		var point := Vector2(v.x, v.y if upright else v.z) - center
		point.y /= stretch
		if absf(point.length() - radius) < 0.00015:
			angles.append(point.angle())
	angles.sort()
	# Der längste Sehnenabschnitt bestimmt die sichtbare Abweichung vom Kreis.
	var gap := TAU if angles.is_empty() else angles[0] + TAU - angles[-1]
	for i in range(1, angles.size()):
		gap = maxf(gap, angles[i] - angles[i - 1])
	var deviation := radius * stretch * (1.0 - cos(gap * 0.5))
	check.call(deviation <= MAX_DEVIATION,
		"%s hat eine runde Silhouette, größte Abweichung %.3f mm" % [key, deviation * 1000])


func _barrel_flight(check: Callable, form: int) -> void:
	var barrel := MeshInstance3D.new()
	barrel.set_meta("model", "Barrel%d" % form)
	barrel.set_meta("library", Barrels)
	var flight := preload("res://art/fracture.gd").new(barrel, Vector2.ZERO, null, null, null)
	var pieces := {}
	for piece in barrel.get_children():
		pieces[piece] = piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low := INF
	# Vier Abtastungen pro Blender-Bild erfassen auch die interpolierten Drehungen.
	while true:
		var landed := flight.advance(0.01)
		for piece in pieces:
			var at: Transform3D = piece.transform
			for vertex: Vector3 in pieces[piece]:
				low = minf(low, (at * vertex).y)
		if landed:
			break
	check.call(low >= -0.0001 and low < 0.01, "Fass %d zerbricht über dem Boden" % form)
	barrel.free()


func _normals(check: Callable) -> void:
	var data := Models.mesh(Mirrors, "Silver").surface_get_arrays(0)
	var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var sides := 0
	var caps := 0
	for i in positions.size():
		var radial := Vector3(positions[i].x, positions[i].y, 0)
		if absf(radial.length() - 0.49) > 0.00015:
			continue
		if normals[i].dot(radial.normalized()) > 0.9999:
			sides += 1
		if absf(normals[i].z) > 0.9999:
			caps += 1
	check.call(sides >= 100 and caps >= 100, "Spiegelmantel glatt, Spiegelflächen plan")
