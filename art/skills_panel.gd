extends "res://art/dialog.gd"

signal changed
signal closed

const Skills = preload("res://game/skills.gd")
const FRAME := Vector2(1080, 682)

var _skills: Skills
var _choices: Dictionary[String, Button] = {}
var _back: Button


func _ready() -> void:
	super()
	_back = _action("Close", "Zurück   [K]", Vector2(160, 46), close)
	for id: String in Skills.ACTIONS:
		var choice := _action(id, "", Vector2(160, 46), _choose.bind(id))
		_choices[id] = choice
	resized.connect(_layout)
	_layout()


func _origin() -> Vector2:
	return ((size - FRAME) * 0.5).round()


func _row(id: String) -> float:
	return 158.0 + (Skills.ACTIONS[id].level - 1) * 76.0


func _layout() -> void:
	_back.position = _origin() + Vector2(876, 38)
	for id in _choices:
		_choices[id].position = _origin() + Vector2(876, _row(id) + 12)
	queue_redraw()


func open(skills: Skills) -> void:
	_skills = skills
	_present()
	_refresh()
	_choices[skills.active].grab_focus()


func close() -> void:
	_dismiss()
	_skills = null
	closed.emit()


func _choose(id: String) -> void:
	if id != _skills.active and _skills.select(id):
		_refresh()
		changed.emit()


func _refresh() -> void:
	var last := _back
	for id in _choices:
		var button := _choices[id]
		button.visible = Skills.available(id, _skills.calling)
		if not button.visible:
			continue
		button.disabled = not Skills.valid_selection(_skills.xp, id, _skills.calling)
		button.mouse_default_cursor_shape = CURSOR_ARROW if button.disabled else CURSOR_POINTING_HAND
		if button.disabled:
			button.text = "Ab Stufe %d" % Skills.ACTIONS[id].level
		else:
			button.text = "Aktiv   [Q]" if id == _skills.active else "Wählen"
			last.focus_next = last.get_path_to(button)
			button.focus_previous = button.get_path_to(last)
			last = button
		button.accessibility_name = "%s. %s %s. %s" % [
			Skills.NAMES[id], Skills.effect(id), Skills.details(id), button.text]
	last.focus_next = last.get_path_to(_back)
	_back.focus_previous = _back.get_path_to(last)
	queue_redraw()


func _draw() -> void:
	if not _skills:
		return
	_draw_dialog(Rect2(_origin(), FRAME), "Fähigkeiten")
	var rank := _skills.level()
	var progress := "Höchste Stufe" if _skills.xp == Skills.MAX_XP else (
		"%d / %d EP" % [_skills.xp, rank * Skills.XP_STEP])
	_text(320, 70, "%s   ·   Stufe %d   ·   %s" % [Skills.Calling.NAMES[_skills.calling], rank, progress], 21, PAPER)
	_text(44, 136, "Wähle eine Fähigkeit für Q. Dein normaler Angriff bleibt verfügbar.", 18, PAPER)
	for id in _choices:
		if _choices[id].visible:
			_draw_skill(id)
	_text(44, 646, "Du gewinnst %d Kraft pro Sekunde. Alle Fähigkeiten teilen die Wartezeit."
		% Skills.REGEN, 17, MUTED)


func _draw_skill(id: String) -> void:
	var y := _row(id)
	var selected := _skills.active == id
	var color := MINT if selected else (MUTED if _choices[id].disabled else GOLD)
	var row := Rect2(36, y, 1008, 70)
	draw_rect(row, Color("18413e") if selected else Color("131e26"))
	if selected:
		draw_rect(row, MINT, false)
	var center := Vector2(75, y + 35)
	var diamond := PackedVector2Array([Vector2(0, -22), Vector2(22, 0), Vector2(0, 22),
		Vector2(-22, 0), Vector2(0, -22)])
	draw_polyline(Transform2D(0.0, center) * diamond, color, 1.5, true)
	_text(69, y + 42, str(Skills.ACTIONS[id].level), 20, color, _serif)
	_text(116, y + 28, Skills.NAMES[id], 23, color, _serif)
	_text(116, y + 54, Skills.effect(id), 17, PAPER)
	_text(646, y + 28, Skills.details(id), 18, color)


func _text(x: float, y: float, text: String, height: int, color: Color,
		font: Font = ThemeDB.fallback_font) -> void:
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)
