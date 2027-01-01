extends Node

# Externer Autoload in der temporären Kopie von measure_macos.py.
const Duel = preload("res://game/duel.gd")
const SAMPLE_US := 4_000_000


func _ready() -> void:
	await get_tree().process_frame
	if not OS.has_feature("release") or not OS.get_user_data_dir().begins_with("/private/tmp/mourntoll-"):
		get_tree().quit(1)
		return
	var scene: Duel = get_tree().current_scene
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	printerr("Auflösung ", get_window().size, "  Seed ", scene.journey.seed_value,
		"  FPS-Limit ", Engine.max_fps)
	await _measure("Titel")
	scene._begin()
	await _measure("Dorf")
	scene.journey.depart()
	scene._start()
	await _measure("Halle")
	scene.descent.attack()
	await _measure("Kampf")
	if scene._paused() or not scene.descent or scene.descent.finished() or not scene.descent.fighting():
		printerr("Der Kampf wurde unterbrochen.")
		get_tree().quit(1)
		return
	scene._open_pause()
	if not scene.pause_menu.visible:
		printerr("Das Pausenmenü wurde nicht geöffnet.")
		get_tree().quit(1)
		return
	await _measure("Pause")
	scene.queue_free()
	await get_tree().create_timer(0.55).timeout
	get_tree().quit()


func _measure(place: String) -> void:
	# Gleicher Vorlauf in Echtzeit, auch bei unterschiedlicher Bildrate.
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var viewport := get_viewport().get_viewport_rid()
	var gpu_ms := 0.0
	var intervals := PackedInt32Array()
	var late := 0
	# stderr liefert die Zeitmarken auch im Release ohne gepufferte Ausgabe.
	printerr("BEGIN ", place)
	var start := Time.get_ticks_usec()
	var elapsed := 0
	while elapsed < SAMPLE_US:
		await RenderingServer.frame_post_draw
		var previous := elapsed
		elapsed = Time.get_ticks_usec() - start
		intervals.append(elapsed - previous)
		if elapsed - previous > 20_000:
			late += 1
		gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	# Lange Einzelbilder bleiben im Mittelwert fast unsichtbar.
	intervals.sort()
	var frames := intervals.size()
	var p95 := intervals[ceili(0.95 * frames) - 1] / 1000.0
	printerr("END %s  %.1f FPS  %.2f GPU-ms/Bild  p95 %.2f ms  >20 ms %d/%d" % [
		place, frames * 1e6 / elapsed, gpu_ms / frames, p95, late, frames])
