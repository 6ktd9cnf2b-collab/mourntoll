extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Duel = preload("res://game/duel.gd")
const Journey = preload("res://game/journey.gd")
const SaveStore = preload("res://game/save_store.gd")


func run(check: Callable) -> void:
	var path := "user://test-menu-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var trip := Journey.new(42)
	trip.inventory.gold = 81
	var store := SaveStore.new(path)
	check.call(store.write(Checkpoint.encode(trip)), "Gültiger Stand für das Startmenü")
	var original := FileAccess.get_file_as_bytes(path)
	var future := '{"version":99}'.to_utf8_buffer()
	var backup := FileAccess.open(path + ".bak", FileAccess.WRITE)
	backup.store_buffer(future)
	backup.close()

	var game := _open(path)
	var start: Button = game.menu.get_node("New")
	check.call(start.is_visible_in_tree() and not start.disabled and start.text == "Ohne Speichern spielen",
		"Das Startmenü bietet eine Reise ohne Speichern an")
	start.pressed.emit()
	check.call(not game.menu.visible and game.in_village() and game.journey.inventory.gold == 30,
		"Ohne Speichern spielen startet sofort ohne Ersetzungsfrage")
	game.free()

	game = _open(path)
	var resume: Button = game.menu.get_node("Continue")
	check.call(resume.is_visible_in_tree() and not resume.disabled, "Fortsetzen bleibt verfügbar")
	resume.pressed.emit()
	check.call(not game.menu.visible and game.journey.inventory.gold == trip.inventory.gold,
		"Fortsetzen lädt trotz neuerer Sicherung den gültigen Hauptstand")
	game.free()
	check.call(FileAccess.get_file_as_bytes(path) == original
		and FileAccess.get_file_as_bytes(path + ".bak") == future,
		"Beide Menüwege lassen Hauptdatei und neuere Sicherung unverändert")

	DirAccess.remove_absolute(path + ".bak")
	game = _open(path)
	start = game.menu.get_node("New")
	start.pressed.emit()
	check.call(game.menu.visible and start.text == "Spielstand ersetzen"
		and FileAccess.get_file_as_bytes(path) == original,
		"Neues Spiel fragt vor dem Ersetzen eines beschreibbaren Spielstands nach")
	start.pressed.emit()
	var saved := store.read()
	check.call(not game.menu.visible and saved != null and saved.inventory.gold == 30
		and FileAccess.get_file_as_bytes(path + ".bak") == original,
		"Erst die Bestätigung ersetzt den Spielstand und sichert die alte Reise")
	game.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")


func _open(path: String) -> Duel:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var game: Duel = scene.instantiate()
	game.store.path = path
	game.sound.levels.path = game.store.path + ".audio"
	game.sound.muted = true
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(game)
	return game
