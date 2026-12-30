extends RefCounted

const Soundscape = preload("res://audio/soundscape.gd")


func run(check: Callable) -> void:
	var sound := Soundscape.new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(sound)
	var rings := []
	sound.bell.connect(func(): rings.append(true))
	sound.enter_room(Vector2(5, -5))
	sound.listen(Vector2.ZERO)
	sound._process(1.0)
	check.call(rings.size() == 1, "Die Glocke meldet den ersten Schlag")
	var bell := sound.get_node("bell") as AudioStreamPlayer3D
	var listener := sound.get_node("Listener") as AudioListener3D
	var distant := bell.volume_linear
	check.call(listener.to_local(bell.position).x > 0, "Die Glocke liegt rechts wie im Bild")
	sound.listen(Vector2(6, -6))
	check.call(listener.to_local(bell.position).x < 0 and bell.volume_linear > distant,
		"Nach dem Vorbeilaufen klingt die Glocke näher und von links")

	for cue in [&"step", &"attack", &"warn", &"hit", &"loot"]:
		for i in 12:
			sound.play(cue, Vector2.ZERO)
		check.call(sound.get_node(NodePath(cue)).playing, "Geräusch für %s" % cue)
	_check_mix(sound, check)
	for depth in [1, 2]:
		sound.enter_room(Vector2(5, -5), depth)
		sound.listen(Vector2.ZERO)
		sound._process(1.0)
		check.call(bell.volume_linear > distant, "Die Glocke rückt auf jeder Ebene näher")
		distant = bell.volume_linear
	rings.clear()

	sound.enter_room(Vector2(-4, 4))
	check.call(_playing(sound) == 1 and sound.get_node("room").playing,
		"Beim Wechsel bleibt nur die neue Raumkulisse")
	sound.muted = true
	sound.play(&"warn", Vector2.ONE)
	sound._process(1.0)
	check.call(rings.size() == 1 and _playing(sound) == 0, "Die stumme Glocke meldet sich weiterhin")
	sound.muted = false
	check.call(_playing(sound) == 1, "Ton einschalten startet keine alten Ereignisse")
	sound.stop()
	sound._process(30.0)
	check.call(rings.size() == 1 and _playing(sound) == 0, "Nach Verlassen verstummt der Raum")
	sound.enter_room(Vector2.INF, 2)
	sound._process(20)
	check.call(not bell.playing and rings.size() == 1, "In der Kammer gibt es kein periodisches Läuten")
	sound.strike(Vector2(1, -3))
	check.call(bell.playing and rings.size() == 2, "Ein Bossangriff gibt das akustische und sichtbare Signal")
	sound.muted = true
	sound.strike(Vector2(1, -3))
	check.call(not bell.playing and rings.size() == 3, "Auch ohne Ton ist der Angriff erkennbar")
	sound.stop()
	sound.free()


func _playing(sound: Soundscape) -> int:
	var count := 0
	for player in sound.get_children():
		if player is AudioStreamPlayer3D and player.playing:
			count += 1
	return count


func _check_mix(sound: Soundscape, check: Callable) -> void:
	var total := 0.0
	for player in sound.get_children():
		if not player is AudioStreamPlayer3D:
			continue
		var clip := player.stream as AudioStreamWAV
		var samples := clip.data
		var peak := 0
		for offset in range(0, samples.size(), 2):
			peak = maxi(peak, absi(samples.decode_s16(offset)))
		check.call(peak > 0 and player.max_polyphony == 1, "%s hat eine belegte Stimme" % player.name)
		total += peak / 32768.0
	check.call(total < 1.0, "Selbst gleichzeitige Spitzen aller Stimmen übersteuern nicht")
