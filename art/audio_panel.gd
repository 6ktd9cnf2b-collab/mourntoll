extends Control

signal changed
signal closed

const Levels = preload("res://audio/levels.gd")
const FRAME := Vector2(684, 456)
const GOLD := Color("e6c084")
const PAPER := Color("fff3dc")
const MINT := Color("74dfc9")
const EDGE := Color("544936")
const CHANNELS := {"master": "Gesamt", "music": "Musik", "effects": "Geräusche"}

var _levels: Levels
var _serif := SystemFont.new()
var _sliders: Dictionary[String, HSlider] = {}
var _mute: Button
var _back: Button
var _previous: Control


func _ready() -> void:
	hide()
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_serif.font_names = PackedStringArray(["Palatino", "Georgia", "DejaVu Serif"])
	var controls: Array[Control] = []
	for id: String in CHANNELS:
		var slider := _slider(id)
		_sliders[id] = slider
		controls.append(slider)
	_mute = _button("Mute", toggle_mute)
	_back = _button("Close", close)
	_back.text = "Zurück   [Esc]"
	controls.append(_mute)
	controls.append(_back)
	_mute.focus_neighbor_left = _mute.get_path_to(_back)
	_mute.focus_neighbor_right = _mute.focus_neighbor_left
	_back.focus_neighbor_left = _back.get_path_to(_mute)
	_back.focus_neighbor_right = _back.focus_neighbor_left
	for i in controls.size():
		var current := controls[i]
		var next := controls[(i + 1) % controls.size()]
		current.focus_next = current.get_path_to(next)
		next.focus_previous = next.get_path_to(current)
		current.focus_neighbor_bottom = current.focus_next
		next.focus_neighbor_top = next.focus_previous
	resized.connect(_layout)
	_layout()


func _slider(id: String) -> HSlider:
	var slider := HSlider.new()
	slider.name = id
	slider.accessibility_name = CHANNELS[id]
	slider.size = Vector2(342, 48)
	slider.max_value = 1.0
	slider.step = 0.0
	slider.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["slider", "grabber_area", "grabber_area_highlight"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("4c5f6b") if state == "slider" else MINT
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		style.set_corner_radius_all(3)
		slider.add_theme_stylebox_override(state, style)
	slider.value_changed.connect(_adjust.bind(id))
	slider.gui_input.connect(_key.bind(slider))
	slider.focus_entered.connect(queue_redraw)
	slider.focus_exited.connect(queue_redraw)
	add_child(slider)
	return slider


func _button(key: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = key
	button.size = Vector2(196, 50)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", PAPER)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("37281c") if state == "normal" else Color("59402a")
		style.border_color = GOLD
		style.set_border_width_all(1)
		if state == "focus":
			style.bg_color = Color.TRANSPARENT
			style.border_color = PAPER
			style.set_border_width_all(2)
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(action)
	add_child(button)
	return button


func open(levels: Levels) -> void:
	if not visible:
		_previous = get_viewport().gui_get_focus_owner()
	_levels = levels
	for id in _sliders:
		_sliders[id].set_value_no_signal(levels.get(id))
	_refresh()
	show()
	_sliders.master.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	_levels = null
	if is_instance_valid(_previous) and _previous.is_visible_in_tree():
		_previous.grab_focus()
	_previous = null
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _key(event: InputEvent, slider: HSlider) -> void:
	# Stufenloses Ziehen mit der Maus, ein Prozent je Pfeiltaste.
	var left := event.is_action_pressed("ui_left", true)
	if left or event.is_action_pressed("ui_right", true):
		slider.value += -0.01 if left else 0.01
		slider.accept_event()


func toggle_mute() -> void:
	_levels.muted = not _levels.muted
	_refresh()
	changed.emit()


func _adjust(value: float, id: String) -> void:
	_levels.set(id, value)
	_refresh()
	changed.emit()


func _refresh() -> void:
	_mute.text = "Ton einschalten" if _levels.muted else "Stummschalten"
	for slider in _sliders.values():
		slider.accessibility_description = "%d Prozent" % roundi(slider.value * 100)
	queue_redraw()


func _origin() -> Vector2:
	return ((size - FRAME) * 0.5).round()


func _layout() -> void:
	var origin := _origin()
	var y := 115
	for slider in _sliders.values():
		slider.position = origin + Vector2(196, y)
		y += 68
	_mute.position = origin + Vector2(44, 364)
	_back.position = origin + Vector2(444, 364)
	queue_redraw()


func _draw() -> void:
	if not _levels:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("03070bd9"))
	draw_set_transform(_origin())
	var bounds := Rect2(Vector2.ZERO, FRAME)
	draw_rect(bounds, Color("0d141a"))
	draw_rect(bounds, GOLD, false)
	draw_rect(bounds.grow(-8), EDGE, false)
	draw_string(_serif, Vector2(44, 72), "Lautstärke", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, GOLD)
	var state := "Stumm" if _levels.muted else "Ton an"
	var color := GOLD if _levels.muted else MINT
	_text(Vector2(478, 66), state, color, 90)
	var bars := [9, 18, 30, 14, 24, 11]
	for i in bars.size():
		var h: int = 3 if _levels.muted else bars[i]
		draw_rect(Rect2(585 + i * 10, 59 - h * 0.5, 5, h), color)
	draw_line(Vector2(44, 94), Vector2(640, 94), EDGE)
	for id in _sliders:
		var slider := _sliders[id]
		var y := slider.position.y - _origin().y
		var row := Rect2(36, y - 3, 612, 54)
		draw_rect(row, Color("18413e") if slider.has_focus() else Color("131e26"))
		if slider.has_focus():
			draw_rect(row, MINT, false, 2)
		_text(Vector2(51, y + 31), CHANNELS[id], PAPER)
		_text(Vector2(552, y + 31), "%d %%" % roundi(slider.value * 100), MINT, 80)
	draw_line(Vector2(44, 336), Vector2(640, 336), EDGE)


func _text(at: Vector2, text: String, color: Color, width := -1) -> void:
	var alignment := HORIZONTAL_ALIGNMENT_RIGHT if width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(ThemeDB.fallback_font, at, text, alignment, width, 20, color)
