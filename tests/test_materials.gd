extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Room = preload("res://game/room.gd")
const Figure = preload("res://art/figure.gd")
const Duel = preload("res://game/duel.gd")


func run(check: Callable) -> void:
	var crypt := Crypt.new()
	crypt.build(Room.new(0), 13, Vector2.INF, false)
	var stone: Mesh = crypt._obstacles[0].multimesh.mesh
	check.call(stone is ArrayMesh, "Die Steine haben modellierte Fasen")
	if stone is ArrayMesh:
		_bevels(stone, check)
	var atlas = crypt._masonry.get_shader_parameter("surfaces")
	check.call(atlas is Texture2D and atlas.get_width() == atlas.get_height(),
		"Vier Materialfelder teilen sich einen quadratischen Atlas")
	check.call(crypt._lantern.shadow_enabled, "Der Pilger wirft im eigenen Licht Schatten")
	check.call(crypt._lantern.spot_range >= 7.5 and crypt._lantern.shadow_opacity < 0.8,
		"Die Laterne verteilt ihr Licht breiter und lässt im Schatten Zeichnung stehen")
	var crowd: Array[Vector3] = [Vector3.ZERO]
	for i in 12:
		crowd.append(Vector3(4 + i * 0.25, 0, 0))
	var step := Vector3(1, 0.84, 0)
	crowd.append(step)
	crowd.append(Vector3(0, 0, 0.3))
	crypt.reveal(crowd, Duel.VAULT_OFFSET, 14)
	var feet: Variant = crypt._masonry.get_shader_parameter("feet")
	check.call(feet is PackedVector3Array and feet.size() == 13 and feet[0] == Vector3.ZERO
		and step in feet and crowd[12] not in feet and crowd[14] not in feet,
		"Die nächsten Figuren werfen Kontaktschatten auf Tritthöhe, ein Fund bleibt außen vor")
	var monument := crypt._obstacles[0]
	var cover := monument.material_override as ShaderMaterial
	check.call(cover.shader != crypt._masonry.shader,
		"Der Boden braucht keine Ausblendung wie die Sichtblocker")
	for key in ["grain", "surfaces", "depth", "blocks", "shift", "half_room", "feet", "actor_count"]:
		check.call(cover.get_shader_parameter(key) == crypt._masonry.get_shader_parameter(key),
			"Aufbauten und Boden verwenden dieselben Werte für " + key)
	var hero := Figure.new(false)
	crypt.reveal([Vector3(-7.6, 0, 2)], Duel.VAULT_OFFSET, 1)
	var mask := crypt._lantern.shadow_caster_mask
	check.call((mask & hero._chest.layers) != 0 and (mask & monument.layers) == 0,
		"Mauern können den Schatten des Pilgers im eigenen Licht nicht verdecken")
	hero.free()
	var effigy := monument.get_node_or_null("Mourner") as MeshInstance3D
	check.call(effigy != null, "Die Trauernde gehört zum ausblendbaren Grabmal")
	if effigy:
		check.call(effigy.material_override == cover, "Die Trauernde blendet mit dem Grabmal aus")
		var bounds := effigy.transform * effigy.get_aabb()
		check.call(crypt._bounds[0].encloses(bounds) and bounds.end.y > 3.5,
			"Auch die Flügelspitzen sind in der Sichtprüfung enthalten")
		check.call(effigy.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != null,
			"Das Modell behält die Farbwerte der behauenen Flächen")
	crypt.free()


func _bevels(mesh: Mesh, check: Callable) -> void:
	var surface := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
	var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
	var bounds := mesh.get_aabb()
	check.call(bounds.position.is_equal_approx(-Vector3.ONE * 0.5)
		and bounds.size.is_equal_approx(Vector3.ONE), "Fasen halten das Maß des Kollisionskörpers ein")
	var closed := indices.size() > 36
	var edges := {}
	for i in range(0, indices.size(), 3):
		var tri := indices.slice(i, i + 3)
		var a := points[tri[0]]
		var b := points[tri[1]]
		var c := points[tri[2]]
		closed = closed and (c - a).cross(b - a).dot(a) > 0
		for j in 3:
			var pair := Vector2i(tri[j], tri[(j + 1) % 3])
			if edges.has(Vector2i(pair.y, pair.x)):
				edges.erase(Vector2i(pair.y, pair.x))
			else:
				edges[pair] = true
			closed = closed and normals[pair.x].dot(points[pair.x]) > 0
	check.call(closed and edges.is_empty(), "Geschlossene Fasen und nach außen gerichtete Dreiecke")
