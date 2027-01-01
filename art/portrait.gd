extends RefCounted

const ODO = preload("res://art/nebelsilber/odo.png")
const PEOPLE = preload("res://art/nebelsilber/residents.png")
const REGIONS := {
	"Jara": Rect2(0, 0, 627, 627), "Ivo": Rect2(627, 0, 627, 627),
	"Raban": Rect2(0, 627, 627, 627), "Enna": Rect2(627, 627, 627, 627),
}
const Figure = preload("res://art/figure.gd")
const Loot = preload("res://game/loot.gd")
const Models = preload("res://art/models.gd")
const Pouch = preload("res://art/pouch.gd")


# Anprobe und Einzelansicht teilen ihre Netze mit der Welt.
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


static func _equipment(id: String, grip: String, weapon: bool) -> MeshInstance3D:
	var actor := Figure.new(false)
	actor.equip(id if weapon else "", "" if weapon else id, grip)
	var model := actor._weapon if weapon else actor._worn
	model.get_parent().remove_child(model)
	actor.free()
	if weapon:
		model.basis = Figure.Weapon.display(model, id)
	else:
		model.basis = Basis(Vector3.UP, 0.23 if id in Figure.Armor.CLOAKS else PI + 0.35)
	return model


static func item(host: Control, id: String, grip: String, resolution: int) -> SubViewport:
	var weapon := id.is_empty() or id in Loot.STRIKES
	var model: MeshInstance3D
	if id in Pouch.FLASKS:
		model = MeshInstance3D.new()
		model.mesh = Models.mesh(Pouch.DROPS, Pouch.FLASKS[id])
		model.material_override = Models.Sculpture.raiment()
		model.set_instance_shader_parameter("battle_worn", true)
	else:
		model = _equipment(id, grip, weapon)
	var bounds := Transform3D(model.basis, Vector3.ZERO) * Figure.Weapon.display_bounds(model)
	model.position = -bounds.get_center()
	var height := bounds.size.y * 1.04
	# Nur die langen Waffen füllen die ganze Höhe des Spitzbogens aus.
	var rows := resolution if weapon else mini(resolution, 512)
	var pixels := Vector2i(ceili(rows * bounds.size.x * 1.08 / height), rows)
	var view := render(host, model, pixels, Color("a6ddff"), height, 0.0, 0.0)
	view.name = ("Weapon_" if weapon else "Item_") + id + ("" if grip == "base" else "_" + grip)
	return view


static func draw_story(canvas: Control, speaker: String, height: float) -> void:
	var box := Rect2(83, height - 371, 455, 452)
	if speaker == "Odo":
		_fade(canvas, ODO, Rect2(Vector2.ZERO, ODO.get_size()), box)
	else:
		_fade(canvas, PEOPLE, REGIONS[speaker], Rect2(100, height - 360, 419, 419))


static func merchant(canvas: Control, speaker: String) -> void:
	_fade(canvas, PEOPLE, REGIONS[speaker], Rect2(24, 4, 107, 107))


static func _fade(canvas: Control, texture: Texture2D, region: Rect2, box: Rect2) -> void:
	var clear := Color(1, 1, 1, 0)
	var rows := [0.0, 0.71, 0.84, 0.96]
	var colors := [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.85), clear]
	var target := Transform2D(0, box.size, 0, box.position)
	var uv := Transform2D(0, region.size / texture.get_size(), 0, region.position / texture.get_size())
	for i in rows.size() - 1:
		var strip := PackedVector2Array([Vector2(0, rows[i]), Vector2(1, rows[i]),
			Vector2(1, rows[i + 1]), Vector2(0, rows[i + 1])])
		canvas.draw_polygon(target * strip, PackedColorArray([colors[i], colors[i],
			colors[i + 1], colors[i + 1]]), uv * strip, texture)
