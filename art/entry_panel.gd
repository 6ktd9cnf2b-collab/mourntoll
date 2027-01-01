extends "res://art/dialog.gd"

signal new_game
signal resume_game
signal enter_grove
signal enter_mill
signal study_requested(id: String)
signal stories_requested(who: String)

const Portrait = preload("res://art/portrait.gd")
const Spells = preload("res://game/spells.gd")
const TITLES := {"Odo": "Odo  ·  Laternenwart", "Jara": "Jara  ·  Müllerin", "Ivo": "Ivo  ·  Totengräber"}

var _shade := GradientTexture2D.new()
var _new: Button
var _resume: Button
var _cancel: Button
var _grove: Button
var _study: Button
var _mill: Button
var _stories: Button
var _offer_mill := false
var _lesson := ""
var _invited := false
var _status := ""
var _detail := ""
var _story := false
var _speaker := ""
var _lines: Array[String] = []
var _confirm := false
var _locked := false


func _ready() -> void:
	super()
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = [Color("07111bff"), Color("0b151ded"), Color("0b151d00")]
	_shade.gradient.offsets = PackedFloat32Array([0.0, 0.31, 0.63])
	_shade.fill_to = Vector2.RIGHT
	_new = _action("New", "", Vector2(322, 54), _begin)
	_resume = _action("Continue", "", Vector2(322, 54), func(): resume_game.emit())
	_cancel = _action("Back", "", Vector2(322, 54), close)
	_grove = _action("Grove", "Zum Nachtwald", Vector2(322, 54), func(): enter_grove.emit())
	_grove.hide()
	_study = _action("Study", "", Vector2(322, 54), func(): study_requested.emit(_lesson))
	_study.hide()
	_mill = _action("Mill", "Zum Schöpfwerk", Vector2(240, 54), enter_mill.emit)
	_mill.hide()
	_stories = _action("Stories", "Erzählungen [L]", Vector2(224, 50), read_stories)
	_stories.hide()
	resized.connect(_layout)


func show_title(detail: String, status: String, locked: bool) -> void:
	accessibility_description = (detail + " " + status).strip_edges()
	_detail = detail
	_status = status
	_locked = locked
	_story = false
	_confirm = false
	show()
	_layout()
	(_new if detail.is_empty() else _resume).grab_focus()


func talk(returned: bool, completed := false, invited := false, moth := false, spoke := false) -> void:
	var lines: Array[String] = ["„Am Mühlweg hängt eine Laterne.", "Zähl mal die Lichter in der Pfütze.“"]
	if completed:
		lines = ["„Mara, Veit, Ilse und Jon. Mein Vater konnte sie dir alle vier nennen.",
			"Ich hab immer nur nach dem Schuh gefragt.“"]
	elif returned:
		lines = ["„Früher stand über dem Schacht unser Gießerhaus.",
			"Die Glocke muss noch tiefer liegen. Folge ihrem Klang.",
			"Am Mühlweg hängt eine Laterne. Zähl mal die Lichter in der Pfütze.“"]
	if spoke and not returned and not completed:
		lines = ["„Seit hundert Jahren ist der Glockenstuhl leer. Heute hat es geläutet.",
			"Auf den Stufen im Brunnen liegt Bronzestaub.", ""]
	if spoke and not completed:
		lines[-1] = "Die Leiter am Pfosten? Gestern hab ich den Docht selbst angezündet.“"
	if moth:
		lines.append("Der Nachtpfau leuchtet mir jetzt den Heimweg durch den Nachtwald.")
	elif invited:
		lines.append("Hirsch und Uhu haben einen Pfad freigelegt. Folge meiner Laterne.")
	_speak("Odo", lines, invited)


func visit(mill: bool, completed: bool, freed := false, lesson := "", offer_mill := false) -> void:
	var lines: Array[String] = []
	if mill:
		lines.append("„Vier Kornblumen im Mehl. Ich hab sie Odo ans Bett gestellt.“" if completed
			else "„Greif in den Sack. Zwischen den Körnern. Fühlst du die Zähne?“")
		if freed:
			lines.append("Der Moorhirsch frisst mir aus der Hand. Im Bruch kämpft sein Schatten.")
		lines.append("Unter der Mühle steht das Schöpfwerk still. Stell dort das Wehr." if offer_mill
			else "Der Hirsch zeigt den Weg in den Erlenbruch. Meide die Dornenkreise.")
		_speak("Jara", lines, false, lesson, offer_mill)
	else:
		lines.append("„Die Triebe stehen schon einen Finger breit vor. Morgen mess ich wieder.“"
			if completed else "„Vier Stümpfe am Dorn. Such die Schnittflächen. Ich finde keine.“")
		if freed:
			lines.append("Der Eisuhu wärmt das kleinste Grab. Sein Schatten blieb im Frostchor.")
		lines.append("Der Reifanker holt dich in Sicherheit." if lesson
			else "Drüben im Frostchor schützt dich der Schrein vor den Eisspuren.")
		_speak("Ivo", lines, false, lesson)


func read_stories() -> void:
	if visible and _story:
		stories_requested.emit(_speaker)


func _speak(speaker: String, lines: Array[String], invited := false, lesson := "", offer_mill := false) -> void:
	_offer_mill = offer_mill
	_lesson = lesson
	if lesson:
		_study.text = "%s lernen · gratis" % Spells.NAMES[lesson]
		_study.tooltip_text = Spells.HINTS[lesson]
		_study.accessibility_name = _study.text + ". " + _study.tooltip_text
	_invited = invited
	_story = true
	_speaker = speaker
	_lines = lines
	accessibility_description = TITLES[speaker] + ". " + " ".join(lines)
	_present()
	_layout()
	_stories.grab_focus()


func _begin() -> void:
	if not _locked and not _detail.is_empty() and not _confirm:
		_confirm = true
		_layout()
		_cancel.grab_focus()
		return
	new_game.emit()


func close() -> void:
	if _story:
		_dismiss()
	elif _confirm:
		show_title(_detail, _status, _locked)


func _layout() -> void:
	if not visible:
		return
	var p := _title_center() - Vector2(_new.size.x * 0.5, 0)
	_cancel.focus_next = NodePath()
	_cancel.focus_previous = NodePath()
	_cancel.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed"]:
		_cancel.get_theme_stylebox(state).content_margin_bottom = 0
	_cancel.size = Vector2(322, 54)
	_resume.visible = not _story and not _confirm and not _detail.is_empty()
	_new.visible = not _story
	_cancel.visible = _story or _confirm
	_stories.visible = _story
	_grove.visible = _story and _invited
	_mill.visible = _story and _offer_mill
	_study.visible = _story and not _lesson.is_empty()
	_resume.text = "Fortsetzen"
	_new.text = "Neues Spiel" if not _locked else "Ohne Speichern spielen"
	_cancel.text = "Zurück [Esc]"
	_resume.position = p + Vector2(0, 20)
	_new.position = p + Vector2(0, 137 if _resume.visible else 20)
	if _story:
		_layout_conversation()
	elif _confirm:
		_new.text = "Spielstand ersetzen"
		_cancel.position = (size * 0.5).round() + Vector2(-334, 47)
		_new.position = _cancel.position + Vector2(346, 0)
	queue_redraw()


func _draw() -> void:
	if _story:
		_dialogue()
		return
	if _confirm:
		_draw_dialog(Rect2((size * 0.5).round() - Vector2(382, 144), Vector2(764, 288)), "Neue Reise")
		_line(Vector2(46, 151), "Das neue Spiel ersetzt deine bisherige Reise. Von vorn beginnen?", 19, PAPER)
		return
	draw_texture_rect(_shade, Rect2(Vector2.ZERO, size), false)
	var p := _title_center()
	var rose := p + Vector2.UP * 289
	Tracery.crest(self, rose + Vector2.DOWN * 34, 490)
	_title_line(-196, "D I E   N A M E N   I M   E R Z", 21, GOLD, INSCRIPTION)
	_title_line(-101, "MOURNTOLL", 98, PAPER, get_theme_font("title", "Mourntoll"))
	Tracery.divider(self, p + Vector2.UP * 64, 199)
	_title_line(-17, "Ein Läuten unter dem Dorf.", 27, GOLD, _serif)
	if _resume.visible:
		_title_line(105, _detail, 18, GOLD, _serif)
	if not _status.is_empty():
		draw_multiline_string(BODY, p + Vector2(-240, 235), _status,
			HORIZONTAL_ALIGNMENT_CENTER, 480, 18, 3, PAPER)


func _title_center() -> Vector2:
	return Vector2(size.x * 0.07 + 218, size.y * 0.5).round()


func _title_line(y: int, text: String, height: int, ink: Color, font: Font) -> void:
	var at := _title_center() + Vector2(-280, y)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 560, height, 5, BASE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 560, height, ink)


func _extra_actions() -> Array[Button]:
	var extra: Array[Button] = []
	for button in [_grove, _study, _mill]:
		if button.visible:
			extra.append(button)
	return extra


func _story_box() -> Rect2:
	# Die Unterkante bleibt auch bei weiteren Zeilen und Reisemöglichkeiten fest.
	var unit := Tracery.unit(size)
	var height := 293 + maxi(0, _lines.size() - 2) * 40 + (68 if _extra_actions() else 0)
	return Rect2(size.x * 0.5 - 793 * unit, size.y - (227 + height) * unit, 1586 * unit, height * unit)


func _layout_conversation() -> void:
	var box := _story_box()
	var unit := Tracery.unit(size)
	var extra := _extra_actions()
	var order: Array[Button] = [_stories, _cancel]
	order.append_array(extra)
	for i in order.size():
		var button := order[i]
		var y := 674 + 40 * maxi(0, _lines.size() - 2)
		var x := 590 if i == 0 else 992
		var width := 325 if i == 0 else 267
		if i >= 2:
			x = 550 + (i - 2) * 440
			width = 402
			y += 68
		button.add_theme_font_size_override("font_size", roundi(unit * (31 if i < 2 else 26)))
		button.add_theme_constant_override("outline_size", 1)
		for state in ["normal", "hover", "pressed"]:
			button.get_theme_stylebox(state).content_margin_bottom = 9 * unit
		button.size = Vector2(width, 57) * unit
		button.position = box.position + Vector2(x, y - 472) * unit
		button.focus_next = button.get_path_to(order[(i + 1) % order.size()])
		button.focus_previous = button.get_path_to(order[i - 1])


func _line_height() -> int:
	var height := 44
	for line in _lines:
		while _serif.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x > 944:
			height -= 1
	return height


func _dialogue() -> void:
	var box := _story_box()
	var unit := Tracery.unit(size)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, box.position.y)), Color("03132258"))
	Tracery.mist(self, Rect2(0, box.position.y, size.x, box.size.y), 99 * unit, Tracery.MIST_SPLIT)
	Tracery.hairline(self, Vector2(size.x * 0.5, box.end.y), 1430 * unit)
	draw_set_transform(box.position, 0, Vector2.ONE * unit)
	Tracery.hairline(self, Vector2(792, 0), 1520)
	Tracery.crest(self, Vector2(823, 0), 620)
	Portrait.draw_story(self, _speaker, box.size.y / unit)
	_line(Vector2(548, 60), TITLES[_speaker].to_upper().replace("  ·  ", " · "), 40, GOLD,
		get_theme_font("speaker", "Mourntoll"))
	var height := _line_height()
	for i in _lines.size():
		_line(Vector2(549, 119 + i * (49 if _lines.size() <= 2 else 40)), _lines[i], height, PAPER)


func _line(p: Vector2, text: String, height: int, color: Color, font: Font = BODY) -> void:
	draw_string_outline(font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 2, BASE)
	draw_string(font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)
