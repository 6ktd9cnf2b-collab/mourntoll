extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const SaveStore = preload("res://game/save_store.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Dungeon = preload("res://game/dungeon.gd")


func run(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.spoke = true
	trip.inventory.gold = 81
	var sword := Loot.make("bronze", "sharp", 3)
	trip.inventory.pickup(sword)
	trip.inventory.equip(sword)
	var potion := Loot.make("tonic")
	trip.inventory.pickup(potion)
	trip.inventory.move_item(potion, Vector2i(3, 1))
	var data := Checkpoint.encode(trip)
	var restored := Checkpoint.decode(data)
	check.call(restored.run == null and restored.seed_value == 42 and restored.spoke
		and restored.inventory.damage() == 23 and restored.inventory.gold == 81,
		"Dorf mit Gespräch, seltenem Schwert und Geld wiederhergestellt")
	check.call(restored.inventory.bag.values() == [Vector2i(3, 1)]
		and restored.inventory.bag.keys()[0].id == "tonic", "Gegenstand und Rasterposition bleiben erhalten")
	_bad_records(data, check)
	_files(data, check)
	_journey(trip, check)


func _journey(trip: Journey, check: Callable) -> void:
	trip.depart()
	var run := trip.run
	var spawn := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(spawn.run.guarded() and spawn.run.game.hero.damage == 23, "Bewachter Eingang beim Laden")
	run.game.warden_pos = run.game.hero_pos + Vector2.UP
	run.game.warden.hp = 1
	check.call(run.cast().is_empty() and not run.guarded(), "Aktive Fähigkeit kann einen Kampf gewinnen")
	for i in 30:
		run.advance(1.0 / 60)
	check.call(run.skills.xp == 100 and run.inventory.gold == 89 and run.ground().size() == 1,
		"Auch der letzte Treffer mit Q löst genau einen Wurf und eine Belohnung aus")
	var record := Checkpoint.encode(trip)
	var replay := Checkpoint.decode(record)
	check.call(not replay.run.guarded() and replay.run.ground().size() == 1
		and replay.skills.xp == 100 and replay.inventory.gold == 89,
		"Laden vervielfacht weder Funde noch Erfahrung oder Geld")
	replay.run.collect(replay.run.ground().keys()[0])
	_wait(replay)
	replay.run.travel(Dungeon.HUB)
	_wait(replay)
	var hub := Checkpoint.decode(Checkpoint.encode(replay))
	check.call(hub.run.current == Dungeon.HUB and hub.inventory.bag.size() == 2,
		"Raumwechsel erhält den Fund")
	hub.run.travel(Dungeon.ENTRY)
	_wait(hub)
	check.call(not hub.run.guarded() and hub.run.ground().is_empty()
		and hub.inventory.gold == 89, "Wiederbesuch ohne neue Belohnung")
	record.level.room = "elsewhere"
	check.call(Checkpoint.decode(record) == null, "Unbekannter Raum wird abgewiesen")


func _wait(trip: Journey) -> void:
	for i in 360:
		trip.run.advance(1.0 / 60)


func _bad_records(data: Dictionary, check: Callable) -> void:
	for pair in [["gold", -1], ["gold", 2.5], ["gold", "30"], ["xp", 9999999],
			["active", "unknown"], ["seed", true], ["version", 20], ["quest", "other"]]:
		var broken := data.duplicate(true)
		broken[pair[0]] = pair[1]
		check.call(Checkpoint.decode(broken) == null, "Ungültiges Feld %s zurückgewiesen" % pair[0])
	var overlap := data.duplicate(true)
	overlap.items.append(overlap.items.back())
	check.call(Checkpoint.decode(overlap) == null, "Doppelt belegter Platz ist ungültig")
	var unknown := data.duplicate(true)
	unknown.items[0].id = "bogus"
	check.call(Checkpoint.decode(unknown) == null, "Unbekannte Gegenstände verhindern Teilladen")
	var old := data.duplicate(true)
	old.version = 1
	old.erase("active")
	old.erase("spoke")
	var migrated := Checkpoint.decode(old)
	check.call(migrated.skills.active == "smash" and not migrated.spoke
		and migrated.inventory.gold == data.gold, "Version 1 wird ohne Geldverlust migriert")


func _files(data: Dictionary, check: Callable) -> void:
	var path := "user://test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := SaveStore.new(path)
	check.call(store.read() == null and store.message.is_empty(), "Leerer Testordner ohne Fehler")
	check.call(store.write(data), "Erster Speicherpunkt")
	# Ein Verzeichnis am temporären Pfad simuliert einen fehlgeschlagenen Schreibzugriff.
	DirAccess.make_dir_absolute(path + ".tmp")
	check.call(not store.write(data) and not store.message.is_empty()
		and store.read().inventory.gold == 81, "Bei Schreibfehler bleibt der letzte Stand lesbar")
	DirAccess.remove_absolute(path + ".tmp")
	_write(path + ".tmp", "{")
	check.call(SaveStore.new(path).read().inventory.gold == 81, "Abgebrochene Datei wird ignoriert")
	var second := data.duplicate(true)
	second.gold = 90
	check.call(store.write(second) and SaveStore.new(path).read().inventory.gold == 90, "Zweiter Speicherpunkt")
	_write(path, "{")
	var recovered := store.read()
	check.call(recovered.inventory.gold == 81 and not store.message.is_empty(),
		"Beschädigte Datei lädt die vorige Sicherung mit Hinweis")
	check.call(store.write(second) and store.read().inventory.gold == 90, "Sichern nach Wiederherstellung")
	var future := '{"version":99,"future":true}'
	_write(path + ".bak", future)
	store.read()
	check.call(store.locked and not store.message.is_empty()
		and not store.write(data) and FileAccess.get_file_as_string(path + ".bak") == future,
		"Neuere Sicherung ist schon im Startmenü geschützt")
	_write(path + ".bak", JSON.stringify(data))
	var newer_plan := '{"version":2,"level":{"generator":42}}'
	_write(path, newer_plan)
	store.read()
	check.call(store.locked and not store.write(data) and FileAccess.get_file_as_string(path) == newer_plan,
		"Neuere Generatorversion wird auch bei gültiger Sicherung geschützt")
	_write(path, future)
	check.call(store.read() == null and store.locked and not store.write(data)
		and FileAccess.get_file_as_string(path) == future, "Neuere Fassung wird niemals überschrieben")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
