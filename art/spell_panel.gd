extends "res://art/dialog.gd"

signal changed
signal closed
signal read_requested(title: String, pages: Dictionary)

const ItemLore = preload("res://art/item_lore.gd")
const Journey = preload("res://game/journey.gd")
const Spells = preload("res://game/spells.gd")
const FRAME := Vector2(1080, 682)

var _trip: Journey
var _choices: Dictionary[String, Button] = {}
var _keys: Dictionary[int, Button] = {}
var _back: Button
var _forms: Button
var _notes: Button
var _frost := preload("res://art/frost_panel.gd").new()
var _selected := ""
var _message := ""


func _ready() -> void:
	super()
	_back = _action("Back", "Zurück   [Esc]", Vector2(172, 46), close)
	for id: String in Spells.BOOKS + Spells.LESSONS.keys():
		_choices[id] = _action(id, "", Vector2(166, 46), _select.bind(id))
	for key: int in Spells.SLOTS:
		_keys[key] = _action("Place%d" % key, "", Vector2(240, 58), assign.bind(key))
	_forms = _action("Forms", "Frostformen", Vector2(168, 46), _open_forms)
	_notes = _action("Notes", "Randnotizen", Vector2(180, 46), _read_notes)
	_frost.name = "FrostPanel"
	add_child(_frost)
	_frost.closed.connect(_back_to_book)
	_frost.changed.connect(changed.emit)
	resized.connect(_layout)
	_layout()


func _origin() -> Vector2:
	return ((size - FRAME) * 0.5).round()


func _layout() -> void:
	var start := _origin()
	_back.position = start + Vector2(864, 38)
	_forms.position = start + Vector2(684, 38)
	_notes.position = start + Vector2(492, 38)
	var y := 161
	for id in _choices:
		_choices[id].position = start + Vector2(862, y)
		y += 62
	for key in _keys:
		_keys[key].position = start + Vector2(42 + Spells.SLOTS.find(key) * 252, 554)
	queue_redraw()


func open(trip: Journey, selected := "") -> void:
	_trip = trip
	_selected = ""
	_message = "Wähle einen gelernten Zauber und dann einen Platz mit der Maus oder den Tasten 7, 8, 9 und 0."
	if trip.run:
		_message = "Die Belegung lässt sich nach der Heimkehr im Dorf ohne offenes Tor ändern."
	elif trip.skills.spells == Spells.INITIAL:
		_message = "Lies die Bücher der Magier im Gewölbe oder befreie die Hüter für Unterricht im Dorf."
	_present()
	_refresh()
	if trip.run or trip.skills.spells == Spells.INITIAL:
		_back.grab_focus()
	elif selected:
		_select(selected)
	else:
		_back.find_next_valid_focus().grab_focus()


func _read_notes() -> void:
	read_requested.emit("Randnotizen", ItemLore.notes(_trip.skills.spells, _selected))


func _open_forms() -> void:
	if _trip.run or "frost" not in _trip.skills.spells:
		return
	_selected = ""
	for button in get_children():
		if button is Button:
			button.hide()
	_frost.open(_trip)
	queue_redraw()


func _back_to_book(place: String) -> void:
	for button in get_children():
		if button is Button:
			button.show()
	_message = "Aktive Frostform · " + Spells.FROST_FORMS[_trip.skills.frost_form]
	_refresh()
	if place:
		_select(place)
	else:
		_forms.grab_focus()


func close() -> void:
	if _frost.visible:
		_frost.close()
		return
	_dismiss()
	_trip = null
	closed.emit()


func _select(id: String) -> void:
	if _trip.run or id not in _trip.skills.spells:
		return
	_selected = id
	_message = "Wohin mit %s? Wähle einen Platz oder drücke die passende Ziffer." % Spells.NAMES[id]
	if _trip.skills.spell_key(id) < 0:
		_message = "Leiste voll · Wähle einen Platz für %s. Der bisherige Zauber bleibt gelernt." % Spells.NAMES[id]
	_refresh()
	_keys[7].grab_focus()


func assign(key: int) -> void:
	if not _selected or not _trip.assign_spell(key, _selected):
		return
	var id := _selected
	_message = "%s liegt jetzt auf [%d]." % [Spells.NAMES[id], key]
	_selected = ""
	_refresh()
	_choices[id].grab_focus()
	changed.emit()


func _refresh() -> void:
	var skills := _trip.skills
	var focus: Array[Button] = [_back]
	for id in _choices:
		var button := _choices[id]
		var key := skills.spell_key(id)
		var known := id in skills.spells
		button.disabled = not known or _trip.run != null
		button.text = "Buch fehlt" if not known else ("Gelernt" if key < 0 else "Platz [%d]" % key)
		if not known and id in Spells.LESSONS:
			button.text = "Bei " + Spells.LESSONS[id].teacher
		if id == _selected:
			button.text = "Ausgewählt"
		button.accessibility_name = "%s · %d Mana · %s · %s" % [
			Spells.NAMES[id], Spells.COST[id], button.text, Spells.HINTS[id]]
		if not button.disabled:
			focus.append(button)
	for key in _keys:
		var id := skills.spell_at(key)
		var button := _keys[key]
		button.text = "[%d]   %s" % [key, Spells.NAMES.get(id, "Frei")]
		button.disabled = _selected.is_empty()
		if not button.disabled:
			focus.append(button)
	_forms.visible = "frost" in skills.spells
	_forms.disabled = _trip.run != null
	_forms.accessibility_name = "Frostformen · " + Spells.FROST_FORMS[skills.frost_form]
	if _forms.visible and not _forms.disabled:
		focus.append(_forms)
	_notes.accessibility_name = "Randnotizen · " + Spells.NAMES[_selected] if _selected else (
		"Randnotizen der gelernten Zauber")
	focus.append(_notes)
	for i in focus.size():
		var button := focus[i]
		button.focus_next = button.get_path_to(focus[(i + 1) % focus.size()])
		button.focus_previous = button.get_path_to(focus[i - 1])
	queue_redraw()


func _draw() -> void:
	if not _trip or _frost.visible:
		return
	_draw_dialog(Rect2(_origin(), FRAME), "Kampfzauber")
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(44, 137), _message, HORIZONTAL_ALIGNMENT_LEFT, 992, 18, PAPER)
	var y := 155
	for id in _choices:
		var chosen := id == _selected
		var tint := MINT if chosen else (GOLD if id in _trip.skills.spells else MUTED)
		inset(self, Rect2(36, y, 1008, 58), chosen)
		draw_string(_heading, Vector2(54, y + 36), Spells.NAMES[id], HORIZONTAL_ALIGNMENT_LEFT, 193, 26, tint)
		var cost := "%d Mana" % Spells.COST[id]
		if id in Spells.LESSONS and id not in _trip.skills.spells:
			cost += "   ·   Nach der Rettung · " + Spells.LESSONS[id].guardian
		if id == "frost" and id in _trip.skills.spells:
			cost += "   ·   " + Spells.FROST_FORMS[_trip.skills.frost_form]
		draw_string(font, Vector2(252, y + 24), cost, HORIZONTAL_ALIGNMENT_LEFT, 580, 16, tint)
		draw_string(font, Vector2(252, y + 46), Spells.HINTS[id], HORIZONTAL_ALIGNMENT_LEFT, 592, 16, PAPER)
		y += 62
	draw_string(font, Vector2(44, 650), "Heilung [H] und Tor [P] behalten ihre Tasten. Beim Tauschen bleiben alle Zauber gelernt.",
		HORIZONTAL_ALIGNMENT_LEFT, 992, 17, MUTED)
