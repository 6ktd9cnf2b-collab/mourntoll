extends "res://art/dialog.gd"

signal sound_requested
signal changed

const FRAME := Vector2(448, 414)
const Levels = preload("res://audio/levels.gd")

var _resume: Button
var _sound: Button
var _shake: Button
var _light: Button
var settings: Levels


func _ready() -> void:
	super()
	_resume = _action("Resume", "Fortsetzen   [Esc]", Vector2(320, 52), close)
	_sound = _action("Sound", "Lautstärke   [T]", Vector2(320, 52), func(): sound_requested.emit())
	_shake = _action("Shake", "", Vector2(320, 52), _toggle.bind("shake"))
	_light = _action("Light", "", Vector2(320, 52), _toggle.bind("bright"))
	var buttons := [_resume, _sound, _shake, _light]
	for i in buttons.size():
		buttons[i].focus_next = buttons[i].get_path_to(buttons[(i + 1) % buttons.size()])
		buttons[i].focus_previous = buttons[i].get_path_to(buttons[i - 1])
	resized.connect(_layout)
	_layout()


func _toggle(key: String) -> void:
	settings.set(key, not settings.get(key))
	_labels()
	changed.emit()


func _labels() -> void:
	_shake.text = "Kamerabeben   ·   " + ("An" if settings.shake else "Aus")
	_light.text = "Kampflicht   ·   " + ("Stark" if settings.bright else "Gedämpft")


func open() -> void:
	_labels()
	_present()
	_resume.grab_focus()


func close() -> void:
	_dismiss()


func _layout() -> void:
	_resume.position = ((size - FRAME) * 0.5).round() + Vector2(64, 142)
	_sound.position = _resume.position + Vector2(0, 62)
	_shake.position = _sound.position + Vector2(0, 62)
	_light.position = _shake.position + Vector2(0, 62)


func _draw() -> void:
	_draw_dialog(Rect2(((size - FRAME) * 0.5).round(), FRAME), "Pause", true)
