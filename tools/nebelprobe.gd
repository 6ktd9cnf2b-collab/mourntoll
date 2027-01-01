extends SceneTree

# Echte Fenster mit einem flüchtigen, vom Nutzerprofil unabhängigen Spielstand.
const Loot = preload("res://game/loot.gd")
const Journey = preload("res://game/journey.gd")
const Lore = preload("res://art/lore.gd")
const DEST := "res://build/Nebelsilber/"
const MAGIC := {7: "fireball", 8: "frost", 9: "ring", 0: "lure"}
var scene := preload("res://game/duel.tscn").instantiate()
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	FileAccess.open(DEST + ".gdignore", FileAccess.WRITE).close()
	scene.store.path = "user://nebelprobe-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	scene.sound.muted = true
	root.add_child(scene)
	scene.set_physics_process(false)
	var gallery := "--all" in OS.get_cmdline_user_args()
	if gallery:
		await _capture("Titel")
		scene.menu.show_title("Dorf  ·  Stufe 2  ·  73 Gold", "", false)
		scene.menu.get_node("New").pressed.emit()
		await _capture("Bestaetigung")
	scene._begin()
	var trip: Journey = scene.journey
	var pack := trip.inventory
	for id in ["dirk", "greataxe", "tonic", "mana"]:
		pack.pickup(Loot.make(id))
	for key in MAGIC:
		trip.skills.learn(MAGIC[key], ["fen"])
		trip.assign_spell(key, MAGIC[key])
	pack.selected = 1
	var hud: Control = scene.get_node("HUD")
	hud.refresh_quick()
	scene.menu.talk(false)
	await _capture("Odo")
	scene.menu.close()
	if gallery:
		await _gallery(trip, hud)
	scene.sound.stop()
	scene.free()
	# Auch nach nur einem Bild müssen die letzten Audiostimmen auslaufen.
	var end := Time.get_ticks_msec() + 600
	while Time.get_ticks_msec() < end:
		await process_frame
		OS.delay_msec(8)
	quit(1 if failed else 0)


func _gallery(trip: Journey, hud: Control) -> void:
	await _capture("Dorf")
	scene.menu.visit(true, false, true, "lure", true)
	await _capture("Jara")
	scene.menu.close()
	scene.menu.visit(false, true, true, "anchor")
	await _capture("Ivo")
	scene.menu.close()
	scene.reader.open("Am Brunnen", Lore.well(trip))
	await _capture("Lesen")
	scene.reader.close()
	scene.reader.open("Inschrift", Lore.inscription("candle"))
	await _capture("Inschrift")
	scene.reader.close()
	var pack := trip.inventory
	var blade := Loot.make("blacksword")
	pack.pickup(blade)
	scene.panel.open(pack, null, scene.game.hero, true, trip.skills)
	await _capture("Inventar")
	scene.panel._select(blade)
	await _capture("Fundvergleich")
	scene.panel.get_node("Origin").pressed.emit()
	await _capture("Herkunft")
	scene.reader.close()
	scene.panel.get_node("Magnify").pressed.emit()
	await _capture("Detail")
	scene.panel._detail.dismiss()
	scene.panel.close()
	for merchant in 2:
		scene.shop.open(pack, merchant, true)
		await _capture("Raban" if merchant == 0 else "Enna")
		scene.shop.close()
	scene.callings.open(pack.calling)
	await _capture("Klassen")
	scene.callings.close()
	trip.skills.gain(500)
	scene.skills.open(trip.skills, trip)
	await _capture("Faehigkeiten")
	scene.skills._open_training()
	await _capture("Spezialisierung")
	scene.skills.training.close()
	scene.skills.open_book("frost")
	await _capture("Zauber")
	scene.skills.book._open_forms()
	await _capture("Frostformen")
	scene.skills.book._frost.close()
	scene.skills.book.close()
	scene.skills.close()
	scene.contracts.open("", "01 · Der zweite Schacht")
	await _capture("Auftraege")
	scene.contracts.close()
	scene.arena_panel.open("start")
	await _capture("Arena")
	scene.arena_panel.close()
	scene.pause_menu.open()
	await _capture("Pause")
	scene.pause_menu.close()
	scene.mixer.open(scene.sound.levels)
	await _capture("Audio")
	scene.mixer.close()
	var mill := Journey.new(1873)
	mill.returned = true
	mill.freed.append("fen")
	mill.explore(Journey.Dungeon.Mill.ID)
	scene.weir.open(mill.run)
	await _capture("Schoepfwerk")
	scene.weir.close()
	trip.depart()
	scene._start()
	scene.game.hero.hp = 41
	trip.skills.mana = 25
	await create_timer(0.3).timeout
	hud.notice("Freier Platz · Im Inventar [I] oder unter Kampfzauber [K] belegen.")
	await _capture("Hinweis")
	scene.game.hero.take_damage(999)
	hud.defeat()
	await _capture("Niederlage")


func _capture(title: String) -> void:
	for frame in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var file := "%s%s-%dx%d" % [DEST, title, shot.get_width(), shot.get_height()]
	print(file)
	var lossless := title == "Odo" and shot.get_size() == Vector2i(1586, 992)
	var result := shot.save_png(file + ".png") if lossless else shot.save_webp(file + ".webp", true, 0.94)
	if result != OK:
		push_error(file)
		failed = true
