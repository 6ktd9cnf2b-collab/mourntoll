extends SceneTree

const Figure = preload("res://art/figure.gd")
const Fighter = preload("res://game/fighter.gd")
const Loot = preload("res://game/loot.gd")
const Crypt = preload("res://art/crypt.gd")
const Lore = preload("res://art/item_lore.gd")
# Nischen von links nach rechts wie in armory_gallery.py.
const PLATES := ["starter", "dirk", "bronze", "greatsword", "hatchet", "greataxe",
	"cleaver", "mallet", "maul", "mace", "pike", "fork", "halberd"] + Loot.HEIRLOOMS
const DT := 1.0 / 60.0

var stage := Node3D.new()
var camera := Camera3D.new()
var model := Figure.new(false)
var view := SubViewport.new()


func _initialize() -> void:
	_run.call_deferred()


func _catalog(folder: String) -> bool:
	var file := FileAccess.open(folder.path_join("katalog.js"), FileAccess.WRITE)
	if not file:
		return false
	file.store_line("// Mit tools/waffenprobe.gd aus dem Spielkatalog erzeugt.")
	file.store_line("const weapons = [")
	for id: String in PLATES:
		var item := Loot.make(id)
		var entry := {
			"id": id, "title": item.title if item else "Startklinge",
			"damage": Fighter.HERO.damage + (item.damage if item else 0),
			"reach": item.reach() if item else Fighter.HERO.reach,
			"time": snappedf(item.attack_time() if item else Fighter.HERO.windup + Fighter.HERO.recovery, 0.01),
			"hands": 2 if Figure.Weapon.two_handed(id) else 1,
			"origin": Lore.SAGAS.get(id, ""), "text": Lore.ORIGINS.get(id, "Die Klinge, mit der der Pilger aufbricht."),
		}
		file.store_line("  " + JSON.stringify(entry) + ",")
	file.store_line("];")
	file.flush()
	return file.get_error() == OK


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := ProjectSettings.globalize_path("user://Waffenkammer")
	print(folder)
	var success := DirAccess.make_dir_recursive_absolute(folder) == OK and _catalog(folder)
	if not success or args == PackedStringArray(["katalog"]):
		stage.free()
		model.free()
		camera.free()
		view.free()
		quit(0 if success else 1)
		return
	view.size = Vector2i(960, 540)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.add_child(stage)
	stage.add_child(camera)
	stage.add_child(model)
	_light()
	await process_frame
	await process_frame
	var selection := args if not args.is_empty() else PackedStringArray(PLATES)
	for id in selection:
		if id != "starter" and id not in Loot.STRIKES:
			printerr("Unbekannte Waffe ", id)
			success = false
			break
		if not await _take(id, folder):
			success = false
			break
	view.free()
	await process_frame
	quit(0 if success else 1)


func _light() -> void:
	# Die Nahaufnahme blickt von der Waffenseite auf eine freie Stelle der Krypta.
	var room := Crypt.new()
	stage.add_child(room)
	room.build(Crypt.Room.new(0, [], 0, null, true), 1873, Vector2.INF, false)
	room.rotation.y = PI
	room.position = Vector3(-3.9, 0, 0.18)
	room._lantern.position = room.to_local(Crypt.LIGHT_OFFSET)
	room._lantern.basis = Basis.looking_at(Crypt.LIGHT_OFFSET)
	room._lantern.light_energy = 7.3
	room.set_process(false)
	for light in room._fires:
		light.light_energy *= 0.34
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101321")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a1aec4")
	env.ambient_light_energy = 0.19
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 7.15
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
		light.light_cull_mask = Figure.SHADOW_LAYER
		stage.add_child(light)
		light.look_at_from_position(Vector3(2, 1, 2) if back else Vector3(-3, 5, -4), Vector3.ZERO)


func _take(id: String, folder: String) -> bool:
	var actor := Fighter.new(Fighter.HERO)
	if id != "starter":
		actor.set_attack(Fighter.HERO.damage + Loot.make(id).damage, Loot.STRIKES[id])
	model.equip(id if id != "starter" else "", "")
	model.rare_weapon = id in Loot.HEIRLOOMS
	model.reset()
	model.target_distance = actor.reach
	var tall := model._stance.two_handed
	var focus := Vector3(0, 1.33 if tall else 1.18, -0.32)
	camera.fov = 32.7 if tall else 26.7
	if actor.circle:
		focus.y = 1.53
		camera.fov = 34.8
	elif id in Figure.Weapon.POLES or id == "firewhip":
		camera.fov = 29.8
		focus.y = 1.23
	camera.look_at_from_position(focus + Vector3(-5.91, 1.47, -3.04), focus)
	var step := 0
	var frames := 4 * ceili((actor.windup + actor.recovery) / DT - 0.00001) + 60
	var out := folder.path_join(id)
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		printerr("Ausgabeordner nicht verfügbar ", out)
		return false
	# Vier Angriffe in Spielzeit, am Anfang und Ende je eine halbe Sekunde Stand.
	for i in frames:
		if i >= 30 and step < 4 and actor.phase == Fighter.Phase.IDLE:
			step += 1
			actor.begin_attack()
		var t := actor.progress()
		var preparing := actor.phase == Fighter.Phase.WINDUP
		model.chaining = step < 4
		model.follow_up = actor.follow_up
		model.combo = step if actor.phase != Fighter.Phase.IDLE else 0
		model.pose(DT, false, t if preparing else -1.0, t if actor.phase == Fighter.Phase.RECOVERY else -1.0, false)
		model.trace(DT, actor, false)
		actor.advance_attack(DT, null, false)
		if i % 2:
			continue
		# Vor dem Bild alle Gelenktransformationen an den Renderer übergeben.
		await process_frame
		RenderingServer.force_draw(false, DT * 2)
		var frame := view.get_texture().get_image()
		if frame.save_jpg(out.path_join("%04d.jpg" % (i/2)), 0.98) != OK:
			printerr("Schreiben fehlgeschlagen ", id, " Bild ", i)
			return false
	print(id, " · ", frames/2, " Bilder")
	return true
