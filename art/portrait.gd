extends RefCounted

const Resident = preload("res://art/resident.gd")
const Figure = preload("res://art/figure.gd")
const Loot = preload("res://game/loot.gd")
const Models = preload("res://art/models.gd")
const DROPS = preload("res://art/drops.glb")
const RIM := [Color("ff9454"), Color("8ed6ab"), Color("9abdef"), Color("9ee8bf"), Color("cdb8ff")]


# Nur eine Aufnahme pro Figur und Spielszene. Das Modell teilt seine Netze
# mit der Welt, dreht sich aber unabhängig von der Person auf dem Dorfplatz.
static func render(host: Control, model: Node3D, size: Vector2i, tint: Color,
		height: float, focus: float, elevation: float) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.msaa_3d = Viewport.MSAA_2X
	host.add_child(view)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	view.add_child(model)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = height
	view.add_child(camera)
	camera.position = Vector3(0, focus + elevation, 4)
	camera.look_at(Vector3(0, focus, 0))
	for back: bool in [true, false]:
		var light := DirectionalLight3D.new()
		light.light_color = tint if back else Color("fff3dc")
		light.light_energy = 4.0 if back else 2.5
		light.rotation_degrees = Vector3(-28, 144 if back else -32, 0)
		view.add_child(light)
	return view


static func resident(host: Control, role: Resident.Role) -> SubViewport:
	var title: String = "Portrait" + Resident.Role.keys()[role].capitalize()
	var cached := host.get_node_or_null(NodePath(title)) as SubViewport
	if cached:
		return cached
	var model := Resident.new().model(role)
	model.rotation.y = 0.39 if role != Resident.Role.SEXTON else 0.29
	var view := render(host, model, Vector2i(336, 336), RIM[role], 0.55, 1.569, 0.24)
	view.name = title
	return view


static func _equipment(id: String, grip: String, weapon: bool) -> MeshInstance3D:
	var actor := Figure.new(false)
	actor.equip(id if weapon else "", "" if weapon else id, grip)
	var model := actor._weapon if weapon else actor._worn
	model.get_parent().remove_child(model)
	actor.free()
	if weapon:
		# Die Schneide einer Axt steht quer zur Parierstange eines Schwerts.
		var sideways := id in ["hatchet", "greataxe", "cleaver", "maul", "mallet", "pike", "halberd"]
		model.basis = Basis(Vector3.UP, -1.26 if sideways else 0.26) * Basis(Vector3.RIGHT, PI / 2)
	else:
		model.basis = Basis(Vector3.UP, 0.23 if id in Figure.Armor.CLOAKS else PI + 0.35)
	return model


static func item(host: Control, id: String, grip: String, resolution: int) -> SubViewport:
	var weapon := id.is_empty() or id in Loot.STRIKES
	var model: MeshInstance3D
	if id in ["tonic", "mana"]:
		model = MeshInstance3D.new()
		model.mesh = Models.mesh(DROPS, "Mana" if id == "mana" else "Healing")
		model.material_override = Models.Sculpture.raiment()
	else:
		model = _equipment(id, grip, weapon)
	var bounds := Transform3D(model.basis, Vector3.ZERO) * model.get_aabb()
	model.position = -bounds.get_center()
	var height := bounds.size.y * 1.04
	# Nur die langen Waffen füllen die ganze Höhe des Spitzbogens aus.
	var rows := resolution if weapon else mini(resolution, 512)
	var pixels := Vector2i(ceili(rows * bounds.size.x * 1.08 / height), rows)
	var view := render(host, model, pixels, Color("a6ddff"), height, 0.0, 0.0)
	view.name = ("Weapon_" if weapon else "Item_") + id + ("" if grip == "base" else "_" + grip)
	return view


static func draw(canvas: Control, view: SubViewport, at: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	canvas.draw_circle(at, radius + 5.0, Color("0d141a"))
	for i in 12:
		canvas.draw_circle(at, radius - i * radius / 12, Color("89b2a313"))
	for i in 80:
		var ray := Vector2.from_angle(TAU * i / 80.0)
		points.append(at + ray * radius)
		uv.append(Vector2.ONE * 0.5 + ray * 0.5)
	canvas.draw_polygon(points, PackedColorArray([Color.WHITE]), uv, view.get_texture())
	canvas.draw_circle(at, radius, Color("d7b17d"), false, 1.5, true)
	canvas.draw_circle(at, radius + 4, Color("896642"), false, 1.0, true)
