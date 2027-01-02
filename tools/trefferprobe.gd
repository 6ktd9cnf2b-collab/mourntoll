extends SceneTree

const Preview = preload("res://tools/hit_reaction.gd")
const Crypt = preload("res://art/crypt.gd")
const KINDS := ["hero", "skeleton_sword", "hound", "troll"]
const SAMPLES := [0, 34, 36, 42, 111, 114, 116, 120, 124, 128, 141, 160, 211, 227, 236, 335]
const SIZE := Vector2i(960, 600)

var view := SubViewport.new()
var stage := Node3D.new()
var camera := Camera3D.new()
var title := Label.new()
var blade := MeshInstance3D.new()
var trail := Preview.Figure.WeaponTrail.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var folder := ProjectSettings.globalize_path("user://Treffer")
	print(folder)
	var samples := "probe" in OS.get_cmdline_user_args()
	view.size = SIZE
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.add_child(stage)
	stage.add_child(camera)
	_studio()
	_caption()
	blade.mesh = Preview.Figure.Wardrobe.part_mesh("Greatsword")
	blade.material_override = Preview.Figure.Sculpture.raiment()
	blade.layers = Preview.Figure.SHADOW_LAYER
	stage.add_child(blade)
	trail.material_override.albedo_color = Color(0.74, 0.79, 0.85, 0.18)
	stage.add_child(trail)
	await process_frame
	await process_frame
	for kind in KINDS:
		var take := Preview.new(kind)
		stage.add_child(take)
		take.rotation.y = 1.91 if kind in ["hero", "hound"] else -0.23 if kind == "skeleton_sword" else 0.43
		_shadow(take)
		var out := folder.path_join(kind)
		var ok := DirAccess.make_dir_recursive_absolute(out) == OK
		for i in Preview.FRAMES:
			take.pose_frame(i)
			_strike(take, i)
			_frame(take.actor, i)
			if samples and i not in SAMPLES:
				continue
			await process_frame
			RenderingServer.force_draw(false, Preview.DT)
			var frame := view.get_texture().get_image()
			if not ok or frame.save_jpg(out.path_join("%04d.jpg" % i), 0.98) != OK:
				printerr("Schreiben fehlgeschlagen ", kind, " Bild ", i)
				view.free()
				quit(1)
				return
		take.free()
		print(kind, " fertig")
	view.free()
	await process_frame
	quit()


func _strike(take: Preview, frame: int) -> void:
	# Die Spitze streift zuerst die Schulter, der zweite Hieb kommt steil von oben.
	var heavy := frame > Preview.LIGHT + 15
	var tick := frame - (Preview.HEAVY if heavy else Preview.LIGHT)
	blade.visible = absi(tick) <= 7
	if blade.visible:
		var t := tick / 7.0
		var point := take.spray.contact(take.actor)
		var h := take.actor.height
		point.z -= h * (1.87 * t * t - 0.045)
		point.y += h * t * (-0.91 if heavy else 0.25)
		var direction := Vector3(signf(point.x) * 0.27, -0.23 - 0.82 * t if heavy else 0.12, 1)
		var local := Basis.looking_at(direction) * Basis(Vector3.BACK, 0.77)
		local = local.scaled_local(Vector3(1.16, 1.16, 1.48 * h))
		blade.transform = take.transform * Transform3D(local,
			point + local.z * -blade.mesh.get_aabb().position.z)
		if heavy and absi(tick) <= 4:
			trail.sample(blade, true, false)
	trail.advance(Preview.DT, -1.0)


func _shadow(take: Preview) -> void:
	var shadow := MeshInstance3D.new()
	shadow.mesh = PlaneMesh.new()
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://art/contact.gdshader")
	shadow.material_override = shade
	shadow.position = Vector3(0, 0.03, 0.06)
	shadow.scale = Vector3(0.65, 1, 0.86) * maxf(1, take.actor.height / 1.9)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	take.add_child(shadow)


func _frame(actor: Preview.Figure, frame: int) -> void:
	title.text = "Pilger" if actor.kind == "hero" else actor.Enemy.NAMES[actor.kind]
	var h := actor.height
	var focus := Vector3(0, 0.51 * h, -0.07)
	var distance := Vector3(-5.65, 2.45, -4.1)
	var span := 1.32 * h
	if actor.kind == "hound":
		focus.y = 0.68
		span = 2.06
	elif actor.kind == "troll":
		span = 3.78
	if actor.kind in ["skeleton_sword", "troll"]:
		var pull := smoothstep(166, 207, frame) - smoothstep(242, 310, frame)
		focus.y += 0.27 * pull * h
		span += 0.56 * pull * h
	camera.fov = rad_to_deg(2.0 * atan(0.5 * span / distance.length()))
	camera.look_at_from_position(focus + distance, focus)


func _caption() -> void:
	view.add_child(title)
	title.position = Vector2(32, 18)
	title.add_theme_font_override("font", preload("res://art/fonts/Mourntoll-Nachtdorn.ttf"))
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color("f6dcaa"))
	title.add_theme_color_override("font_shadow_color", Color("090607"))
	title.add_theme_constant_override("shadow_outline_size", 6)
	var border := ReferenceRect.new()
	view.add_child(border)
	border.editor_only = false
	border.border_color = Color("987445")
	border.size = SIZE


func _studio() -> void:
	# Dieselbe Bodenfläche und dasselbe Gegenlicht für alle vier Aufnahmen.
	var room := Crypt.new()
	stage.add_child(room)
	room.build(Crypt.Room.new(0, [], 0, null, true), 1873, Vector2.INF, false)
	room.rotation.y = PI
	room.position = Vector3(-3.15, 0, 0.76)
	room._lantern.position = room.to_local(Crypt.LIGHT_OFFSET)
	room._lantern.basis = Basis.looking_at(Crypt.LIGHT_OFFSET)
	room._lantern.light_energy = 7.3
	room.set_process(false)
	for light in room._fires:
		light.light_energy *= 0.38
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101321")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a1aec4")
	env.ambient_light_energy = 0.21
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 7.85
	env.fog_depth_end = 12.5
	env.fog_depth_curve = 0.8
	env.fog_density = 0.69
	env.fog_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4
	env.glow_enabled = true
	env.glow_intensity = 0.41
	camera.environment = env
	for back in [true, false]:
		var light := DirectionalLight3D.new()
		light.light_color = Color("ffc084") if back else Color("ddeaff")
		light.light_energy = 3.18 if back else 1.96
		light.light_cull_mask = Preview.Figure.SHADOW_LAYER
		stage.add_child(light)
		light.look_at_from_position(Vector3(2, 1, 2) if back else Vector3(-3, 5, -4), Vector3.ZERO)
