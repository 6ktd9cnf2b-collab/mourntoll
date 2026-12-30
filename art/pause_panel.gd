extends Control

signal sound_requested
signal changed

const GOLD := Color("e6c084")
const PAPER := Color("fff3dc")
const FRAME := Vector2(448, 414)
const Levels = preload("res://audio/levels.gd")

var _serif := SystemFont.new()
var _resume: Button
var _sound: Button
var _shake: Button
var _light: Button
var settings: Levels
var _previous: Control


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_serif.font_names = PackedStringArray(["Palatino", "Georgia", "DejaVu Serif"])
	_resume = _button("Resume", "Fortsetzen   [Esc]", close)
	_sound = _button("Sound", "Lautstärke   [T]", func(): sound_requested.emit())
	_shake = _button("Shake", "", _toggle.bind("shake"))
	_light = _button("Light", "", _toggle.bind("bright"))
	var buttons := [_resume, _sound, _shake, _light]
	for i in buttons.size():
		buttons[i].focus_next = buttons[i].get_path_to(buttons[(i + 1) % buttons.size()])
		buttons[i].focus_previous = buttons[i].get_path_to(buttons[i - 1])
	resized.connect(_layout)
	_layout()


func _button(key: String, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = key
	button.text = caption
	button.size = Vector2(320, 52)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", PAPER)
	for state in ["normal", "hover", "pressed", "focus"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("37281c") if state == "normal" else Color("59402a")
		panel.border_color = GOLD
		panel.set_border_width_all(1)
		if state == "focus":
			panel.bg_color = Color.TRANSPARENT
			panel.border_color = PAPER
			panel.set_border_width_all(2)
		button.add_theme_stylebox_override(state, panel)
	button.pressed.connect(action)
	add_child(button)
	return button


func _toggle(key: String) -> void:
	settings.set(key, not settings.get(key))
	_labels()
	changed.emit()


func _labels() -> void:
	_shake.text = "Kamerabeben   ·   " + ("An" if settings.shake else "Aus")
	_light.text = "Kampflicht   ·   " + ("Stark" if settings.bright else "Gedämpft")


func open() -> void:
	_labels()
	if not is_instance_valid(_previous):
		_previous = get_viewport().gui_get_focus_owner()
	show()
	_resume.grab_focus()


func close() -> void:
	hide()
	if is_instance_valid(_previous) and _previous.is_visible_in_tree():
		_previous.grab_focus()
	_previous = null


func _layout() -> void:
	_resume.position = ((size - FRAME) * 0.5).round() + Vector2(64, 142)
	_sound.position = _resume.position + Vector2(0, 62)
	_shake.position = _sound.position + Vector2(0, 62)
	_light.position = _shake.position + Vector2(0, 62)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("03070bc9"))
	draw_set_transform(((size - FRAME) * 0.5).round())
	var bounds := Rect2(Vector2.ZERO, FRAME)
	draw_rect(bounds, Color("0d141a"))
	draw_rect(bounds, GOLD, false)
	draw_rect(bounds.grow(-8), Color("544936"), false)
	draw_string(_serif, Vector2(0, 87), "Pause", HORIZONTAL_ALIGNMENT_CENTER, FRAME.x, 40, GOLD)
	draw_line(Vector2(64, 111), Vector2(384, 111), Color("544936"))
