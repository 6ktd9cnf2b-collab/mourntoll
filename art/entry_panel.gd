extends Control

signal new_game
signal resume_game

const GOLD := Color("e6c084")
const PAPER := Color("fff3dc")
var _serif := SystemFont.new()
var _shade := GradientTexture2D.new()
var _new: Button
var _resume: Button
var _cancel: Button
var _status := ""
var _detail := ""
var _story := false
var _returned := false
var _completed := false
var _confirm := false
var _locked := false


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_serif.font_names = PackedStringArray(["Palatino", "Georgia", "DejaVu Serif"])
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = [Color("080b11ff"), Color("090e15e8"), Color("0d0f1700")]
	_shade.gradient.offsets = PackedFloat32Array([0.0, 0.26, 0.68])
	_shade.fill_to = Vector2.RIGHT
	_new = _button("New", _begin)
	_resume = _button("Continue", func(): resume_game.emit())
	_cancel = _button("Back", close)
	resized.connect(_layout)


func _button(key: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = key
	button.size = Vector2(322, 56)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 21)
	button.add_theme_color_override("font_color", PAPER)
	for state in ["normal", "hover", "pressed", "focus"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("30261bef") if state == "normal" else Color("624425")
		panel.border_color = PAPER if state == "focus" else GOLD
		panel.set_border_width_all(2 if state == "focus" else 1)
		if state == "focus":
			panel.bg_color = Color.TRANSPARENT
		button.add_theme_stylebox_override(state, panel)
	button.pressed.connect(action)
	add_child(button)
	return button


func show_title(detail: String, status: String, locked: bool) -> void:
	_detail = detail
	_status = status
	_locked = locked
	_story = false
	_confirm = false
	show()
	_layout()
	(_new if detail.is_empty() else _resume).grab_focus()


func talk(returned: bool, completed := false) -> void:
	_completed = completed
	_story = true
	_returned = returned
	show()
	_layout()
	_cancel.grab_focus()


func _begin() -> void:
	if not _locked and not _detail.is_empty() and not _confirm:
		_confirm = true
		_layout()
		_cancel.grab_focus()
		return
	new_game.emit()


func close() -> void:
	if _story:
		hide()
	elif _confirm:
		show_title(_detail, _status, _locked)


func _layout() -> void:
	if not visible:
		return
	var p := Vector2(size.x * 0.07, size.y * 0.5)
	_resume.visible = not _story and not _confirm and not _detail.is_empty()
	_new.visible = not _story
	_cancel.visible = _story or _confirm
	_resume.text = "Fortsetzen"
	_new.text = "Neues Spiel" if not _locked else "Ohne Speichern spielen"
	_cancel.text = "Zurück   [Esc]"
	_resume.position = p + Vector2(0, 20)
	_new.position = p + Vector2(0, 137 if _resume.visible else 20)
	if _story:
		_cancel.position = Vector2(size.x * 0.5 - 161, size.y - 113)
	elif _confirm:
		_new.text = "Spielstand ersetzen"
		_new.position = p + Vector2(0, 103)
		_cancel.position = p + Vector2(0, 174)
	queue_redraw()


func _draw() -> void:
	if _story:
		_dialogue()
		return
	draw_texture_rect(_shade, Rect2(Vector2.ZERO, size), false)
	var p := Vector2(size.x * 0.07, size.y * 0.5)
	_line(p + Vector2(4, -182), "D I E   N A M E N   I M   E R Z", 18, GOLD)
	_line(p + Vector2(-2, -105), "MOURNTOLL", 66, PAPER, _serif)
	draw_line(p + Vector2(0, -80), p + Vector2(435, -80), GOLD)
	_line(p + Vector2(1, -35), "Ein Läuten unter dem Dorf.", 28, GOLD, _serif)
	if _confirm:
		_line(p + Vector2(0, 29), "Ein neues Spiel ersetzt deine bisherige Reise.", 19, PAPER)
		_line(p + Vector2(0, 62), "Möchtest du von vorn beginnen?", 19, PAPER)
	else:
		if _resume.visible:
			_line(p + Vector2(0, 105), _detail, 17, GOLD)
		if not _status.is_empty():
			draw_multiline_string(ThemeDB.fallback_font, p + Vector2(0, 235), _status,
				HORIZONTAL_ALIGNMENT_LEFT, 475, 18, 3, PAPER)


func _dialogue() -> void:
	var p := Vector2(size.x * 0.5, size.y - 176)
	var box := Rect2(p - Vector2(448, 120), Vector2(896, 270))
	draw_rect(box, Color("0b1017fc"))
	draw_rect(box, GOLD, false)
	_line(p + Vector2(-395, -62), "Odo  ·  Laternenwart", 29, GOLD, _serif)
	var lines := ["„Seit hundert Jahren ist der Glockenstuhl leer. Heute hat es geläutet.",
		"Der Brunnen ist aufgesprungen. Auf den Stufen liegt Bronzestaub.“"]
	if _completed:
		lines = ["„Mara, Veit, Ilse und Jon. Mein Vater kannte ihre Namen noch.",
			"Jetzt stehen sie wieder am Brunnen. Der Glöckner darf ruhen.“"]
	elif _returned:
		lines = ["„Du hast den Schacht gesehen? Früher stand dort unser Gießerhaus.",
			"Die Glocke muss noch tiefer liegen. Folge ihrem Klang.“"]
	for i in lines.size():
		_line(p + Vector2(-395, -15 + 34 * i), lines[i], 20, PAPER)


func _line(p: Vector2, text: String, height: int, color: Color, font: Font = ThemeDB.fallback_font) -> void:
	draw_string_outline(font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 4, Color("0c0d10"))
	draw_string(font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)
