extends RefCounted

const Soundscape = preload("res://audio/soundscape.gd")


func run(check: Callable) -> void:
	var sound := Soundscape.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(sound)
	var rooms := []
	var songs := []
	for place in range(-1, 4):
		sound.enter_room(Vector2.ZERO, place)
		sound._process(2.0)
		var room: AudioStreamPlayer3D = sound.get_node("room")
		var music: AudioStreamPlayer = sound.score.current
		check.call(room.playing and room.stream not in rooms, "Eigene Kulisse für Ort %d" % place)
		check.call(music.playing and music.stream.loop and music.stream not in songs
			and absf(music.stream.get_length() - 24) < 0.1, "Musikschleife für Ort %d" % place)
		rooms.append(room.stream)
		songs.append(music.stream)
		sound.enter_room(Vector2.LEFT, place)
		check.call(sound.score.current == music, "Innerhalb einer Ebene läuft die Musik weiter")
	sound.suspend(true)
	check.call(sound.score.current.stream_paused and not sound.is_processing(), "Musik pausiert im Inventar")
	sound.suspend(false)
	check.call(not sound.score.current.stream_paused, "Musik setzt am alten Punkt fort")
	sound.levels.music = 0.0
	sound.apply_levels()
	sound.play(&"warn", Vector2.ZERO)
	var warn: AudioStreamPlayer3D = sound.get_node("warn")
	check.call(sound.score.current.volume_linear < 0.0001 and warn.volume_linear > 0.4,
		"Nur Geräusche, die Warnung bleibt verständlich")
	sound.levels.effects = 0.0
	sound.levels.music = 1.0
	sound.apply_levels()
	check.call(warn.volume_linear < 0.0001 and sound.score.current.volume_linear > 0.01,
		"Nur Musik ohne Geräusche")
	sound.levels.master = 0.0
	sound.apply_levels()
	check.call(sound.score.current.volume_linear < 0.0001, "Gesamtregler senkt auch die Musik ab")
	sound.muted = true
	sound.levels.master = 1.0
	sound.apply_levels()
	check.call(sound.score.current.volume_linear < 0.0001 and not warn.playing,
		"Stumm bleibt unabhängig von den Reglern")
	sound.muted = false
	sound.defeat(Vector2.ZERO)
	check.call(not sound.score.current.playing, "Keine alte Musik bei Niederlage")
	sound.enter_room(Vector2.ZERO, 3)
	check.call(sound.score.current.playing, "Neue Musik beim Neustart")
	sound.stop()
	sound.queue_free()
	await tree.process_frame
