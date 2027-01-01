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

var _portrait: SubViewport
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
	_shade.gradient.colors = [Color("0c080cff"), Color("100d12ed"), Color("130d1700")]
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
	_stories = _action("Stories", "Erzählungen   [L]", Vector2(224, 50), read_stories)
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
	var lines: Array[String] = ["„Seit hundert Jahren ist der Glockenstuhl leer. Heute hat es geläutet.",
		"Auf den Stufen im Brunnen liegt Bronzestaub.",
		"Am Mühlweg hängt eine Laterne. Zähl mal die Lichter in der Pfütze.“"]
	if completed:
		lines = ["„Mara, Veit, Ilse und Jon. Mein Vater konnte sie dir alle vier nennen.",
			"Ich hab immer nur nach dem Schuh gefragt.“"]
	elif returned:
		lines = ["„Früher stand über dem Schacht unser Gießerhaus.",
			"Die Glocke muss noch tiefer liegen. Folge ihrem Klang.",
			"Am Mühlweg hängt eine Laterne. Zähl mal die Lichter in der Pfütze.“"]
	if spoke and not completed:
		lines[-1] = "Die Leiter am Pfosten? Gestern hab ich den Docht selbst angezündet.“"
	if moth:
		lines.append("Der Nachtpfau leuchtet mir jetzt den Heimweg durch den Nachtwald.")
	elif invited:
		lines.append("Hirsch und Uhu haben einen Pfad freigelegt. Folge meiner Laterne.")
	_portrait = Portrait.resident(self, Portrait.Resident.Role.ELDER)
	_speak("Odo", lines, invited)


func visit(mill: bool, completed: bool, freed := false, lesson := "", offer_mill := false) -> void:
	var role := Portrait.Resident.Role.MILLER if mill else Portrait.Resident.Role.SEXTON
	_portrait = Portrait.resident(self, role)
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
		_dismiss()
	elif _confirm:
		show_title(_detail, _status, _locked)


func _layout() -> void:
	if not visible:
		return
	var p := _title_center() - Vector2(_new.size.x * 0.5, 0)
	_resume.visible = not _story and not _confirm and not _detail.is_empty()
	_new.visible = not _story
	_cancel.visible = _story or _confirm
	_stories.visible = _story
	_grove.visible = _story and _invited
	_mill.visible = _story and _offer_mill
	_cancel.size.x = 322
	_study.size.x = 322
	_study.visible = _story and not _lesson.is_empty()
	_resume.text = "Fortsetzen"
	_new.text = "Neues Spiel" if not _locked else "Ohne Speichern spielen"
	_cancel.text = "Zurück   [Esc]"
	_resume.position = p + Vector2(0, 20)
	_new.position = p + Vector2(0, 137 if _resume.visible else 20)
	if _story:
		_stories.position = _story_box().position + Vector2(786, 33)
		var offset := 334 if _invited or _study.visible else 161
		_cancel.position = Vector2(size.x * 0.5 + 92 - offset, _story_box().end.y - 87)
		_grove.position = _cancel.position + Vector2(346, 0)
		_study.position = _grove.position
		if _mill.visible:
			_cancel.size.x = 172
			_study.size.x = 304
			_cancel.position.x = size.x * 0.5 - (286 if _study.visible else 122)
			_study.position = _cancel.position + Vector2(190, 0)
			_mill.position = _study.position + Vector2(322 if _study.visible else 0, 0)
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
	draw_circle(rose, 64, EDGE, false, 1, true)
	Tracery.rose(self, rose, 58, Color("883541"))
	Tracery.crest(self, rose)
	_title_line(-193, "D I E   N A M E N   I M   E R Z", 18, GOLD, _serif)
	_title_line(-94, "Mourntoll", 112, PAPER, _heading)
	Tracery.divider(self, p + Vector2.UP * 64, 199)
	_title_line(-17, "Ein Läuten unter dem Dorf.", 27, GOLD, _serif)
	if _resume.visible:
		_title_line(105, _detail, 18, GOLD, _serif)
	if not _status.is_empty():
		draw_multiline_string(ThemeDB.fallback_font, p + Vector2(-240, 235), _status,
			HORIZONTAL_ALIGNMENT_CENTER, 480, 18, 3, PAPER)


func _title_center() -> Vector2:
	return Vector2(size.x * 0.07 + 218, size.y * 0.5).round()


func _title_line(y: int, text: String, height: int, ink: Color, font: Font) -> void:
	var at := _title_center() + Vector2(-280, y)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 560, height, 5, BASE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 560, height, ink)


func _story_box() -> Rect2:
	# Unter dem Gespräch bleibt die Schnellauswahl sichtbar.
	var height := 308 + maxi(0, _lines.size() - 3) * 32
	return Rect2(Vector2(size.x * 0.5 - 530, size.y - 64 - height).round(), Vector2(1060, height))


func _dialogue() -> void:
	_draw_dialog(_story_box(), TITLES[_speaker], false, Color("03070b70"), 230)
	Portrait.draw(self, _portrait, Vector2(123, 154), 83.0)
	for i in _lines.size():
		var y := (131 if _lines.size() >= 3 else 151) + 32 * i
		_line(Vector2(230, y), _lines[i], 21, GOLD if i >= 2 else PAPER, _serif)


func _line(p: Vector2, text: String, height: int, color: Color, font: Font = ThemeDB.fallback_font) -> void:
	draw_string_outline(font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 4, Color("0c0d10"))
	draw_string(font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)
