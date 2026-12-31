extends "res://art/dialog.gd"

signal changed
signal closed(place: String)

const Journey = preload("res://game/journey.gd")
const Spells = preload("res://game/spells.gd")
const FRAME := Vector2(1080, 682)
const NOTES := {
	"base": ["Eisblitze unterbrechen Gegner und treffen jeden höchstens einmal.",
		"Kein Folgeangriff nötig. Die Grundwirkung bleibt in allen Formen erhalten."],
	"steel": ["Triff binnen 2 s ein markiertes Hauptziel direkt mit deiner Waffe.",
		"Du erhältst einmal bis zu 8 Mana zurück. Streiftreffer zählen nicht."],
	"steam": ["Triff binnen 2 s ein markiertes Ziel direkt mit dem Feuerball.",
		"Im Ring über 1,85 bis 4 m weichen Hetzer und Grubengnome bis zu 2 m",
		"zurück. Ausholende Gegner bleiben stehen. Kein zusätzlicher Schaden."],
}

var _trip: Journey
var _choices: Dictionary[String, Button] = {}
var _back: Button
var _place: Button
var _missing := ""


func _ready() -> void:
	super()
	_back = _action("Back", "Zurück   [Esc]", Vector2(172, 46), close.bind(""))
	for form: String in Spells.FROST_FORMS:
		_choices[form] = _action(form, "", Vector2(188, 50), _choose.bind(form))
	_place = _action("Place", "Leiste belegen", Vector2(188, 46), func(): close(_missing))
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var start := ((size - FRAME) * 0.5).round()
	_back.position = start + Vector2(864, 38)
	_place.position = start + Vector2(840, 596)
	var y := 202
	for form in _choices:
		_choices[form].position = start + Vector2(840, y)
		y += 134
	queue_redraw()


func open(trip: Journey) -> void:
	_trip = trip
	_present()
	_refresh()
	_choices[trip.skills.frost_form].grab_focus()


func close(place := "") -> void:
	_dismiss()
	_trip = null
	closed.emit(place)


func _choose(form: String) -> void:
	if form != _trip.skills.frost_form and _trip.choose_frost(form):
		_refresh()
		changed.emit()


func _refresh() -> void:
	var skills := _trip.skills
	_missing = ""
	for id in ["frost", "fireball"]:
		if id in skills.spells and id not in skills.spell_bar:
			_missing = id
			break
	_place.visible = not _missing.is_empty()
	_place.accessibility_name = "Leiste belegen · " + Spells.NAMES.get(_missing, "")
	var focus: Array[Button] = [_back]
	for form in _choices:
		var button := _choices[form]
		button.disabled = not skills.permits_frost(form)
		button.text = "Feuerball fehlt" if button.disabled else ("Aktiv" if form == skills.frost_form else "Wählen")
		button.accessibility_name = "%s · %s · %s" % [Spells.FROST_FORMS[form], button.text, " ".join(NOTES[form])]
		if not button.disabled:
			focus.append(button)
	if _place.visible:
		focus.append(_place)
	for i in focus.size():
		var button := focus[i]
		button.focus_next = button.get_path_to(focus[(i + 1) % focus.size()])
		button.focus_previous = button.get_path_to(focus[i - 1])
	queue_redraw()


func _draw() -> void:
	if not _trip:
		return
	_draw_dialog(Rect2(((size - FRAME) * 0.5).round(), FRAME), "Frostformen")
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(44, 138), "Eine Form ist aktiv. Im Dorf ohne offenes Tor wechselst du kostenlos.",
		HORIZONTAL_ALIGNMENT_LEFT, 992, 19, PAPER)
	var y := 156
	for form in _choices:
		var active := form == _trip.skills.frost_form
		draw_rect(Rect2(36, y, 1008, 126), Color("18413e") if active else Color("131e26"))
		draw_string(_serif, Vector2(54, y + 31), Spells.FROST_FORMS[form], HORIZONTAL_ALIGNMENT_LEFT,
			760, 23, MINT if active else GOLD)
		var line := y + 58
		for note: String in NOTES[form]:
			draw_string(font, Vector2(54, line), note, HORIZONTAL_ALIGNMENT_LEFT, 770, 18, PAPER)
			line += 25
		y += 134
	draw_string(font, Vector2(44, 583), "Die gebrochene Raute gilt ab dem ersten Frosttreffer 2 s für alle Ziele zusammen.",
		HORIZONTAL_ALIGNMENT_LEFT, 992, 18, PAPER)
	var hint := "Pro Frostschuss zählt nur ein Folgeangriff. Danach verschwinden alle Rauten."
	if _missing:
		hint = "%s fehlt auf der Leiste. Wähle dafür einen Platz." % Spells.NAMES[_missing]
	elif "fireball" not in _trip.skills.spells:
		hint = "Für Dampfschlag musst du zuerst das Feuerballbuch lesen."
	draw_string(font, Vector2(44, 624), hint, HORIZONTAL_ALIGNMENT_LEFT, 780, 18, GOLD)
