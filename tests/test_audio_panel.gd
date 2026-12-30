extends RefCounted

const AudioPanel = preload("res://art/audio_panel.gd")
const Levels = preload("res://audio/levels.gd")


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var trigger := Button.new()
	tree.root.add_child(trigger)
	trigger.grab_focus()
	var panel := AudioPanel.new()
	tree.root.add_child(panel)
	var levels := Levels.new()
	levels.master = 0.65
	levels.music = 0.48
	levels.effects = 0.72
	levels.muted = false
	var changes := []
	panel.changed.connect(func(): changes.append(levels.muted))
	panel.open(levels)
	var master: HSlider = panel.get_node("master")
	var music: HSlider = panel.get_node("music")
	var effects: HSlider = panel.get_node("effects")
	var mute: Button = panel.get_node("Mute")
	var back: Button = panel.get_node("Close")
	check.call(changes.is_empty() and master.has_focus() and master.value == levels.master
		and music.value == levels.music and effects.value == levels.effects,
		"Öffnen liest alle Lautstärken ohne eine Änderung auszulösen")
	_key(tree.root, KEY_RIGHT)
	check.call(is_equal_approx(levels.master, 0.66) and changes.size() == 1,
		"Pfeiltasten regeln die Gesamtlautstärke um einen Prozentpunkt")
	_key(tree.root, KEY_TAB)
	_key(tree.root, KEY_LEFT)
	check.call(music.has_focus() and is_equal_approx(levels.music, 0.47) and levels.effects == 0.72,
		"Tab erreicht die Musik unabhängig von den Geräuschen")
	effects.value = 0.371
	check.call(is_equal_approx(levels.effects, 0.371), "Der Geräuschpegel lässt sich stufenlos ändern")
	check.call(effects.find_next_valid_focus() == mute and mute.find_next_valid_focus() == back
		and back.find_next_valid_focus() == master and master.find_prev_valid_focus() == back,
		"Die Tabfolge bleibt im Dialog")
	mute.grab_focus()
	_key(tree.root, KEY_ENTER)
	check.call(levels.muted and changes.size() == 4 and changes.back(),
		"Stummschalten meldet den neuen Zustand")
	_key(tree.root, KEY_RIGHT)
	check.call(back.has_focus(), "Die rechte Pfeiltaste erreicht Zurück")
	_key(tree.root, KEY_ESCAPE)
	check.call(not panel.visible and trigger.has_focus(), "Esc kehrt zum vorherigen Bedienelement zurück")
	panel.open(levels)
	check.call(changes.size() == 4 and is_equal_approx(effects.value, 0.371),
		"Erneutes Öffnen behält die exakten Werte bei")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = tree.root.get_final_transform() * effects.get_global_rect().get_center()
	click.pressed = true
	tree.root.push_input(click)
	click.pressed = false
	tree.root.push_input(click)
	check.call(absf(levels.effects - 0.5) < 0.01 and levels.muted and changes.size() == 5,
		"Ein Mausklick in die Reglermitte ändert den Pegel auch bei stummem Ton")
	mute.pressed.emit()
	check.call(not levels.muted and changes.size() == 6, "Ton lässt sich wieder einschalten")
	back.pressed.emit()
	check.call(not panel.visible, "Zurück schließt die Toneinstellungen")
	panel.free()
	trigger.free()


func _key(root: Window, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)
