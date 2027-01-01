extends "res://art/dialog.gd"

const Inscription = preload("res://art/inscription.gd")
const TAB_SIZE := Vector2(264, 52)
const BODY_WIDTH := 714
const INK := Color("301f1b")

var _title := ""
var _pages: Dictionary
var _tabs: Array[Button] = []
var _back: Button
var _prev: Button
var _next: Button
@onready var _body := Label.new()
var _current := 0
var _height := 0
var _frame: Rect2
var _paper: Rect2


func _ready() -> void:
	super()
	name = "Reader"
	_back = _action("Back", "Zurück   [Esc]", Vector2(196, 50), close)
	_prev = _action("Previous", "◀", Vector2(56, 44), turn.bind(-1))
	_next = _action("Next", "▶", Vector2(56, 44), turn.bind(1))
	_prev.accessibility_name = "Vorige Seite · Pfeil links"
	_next.accessibility_name = "Nächste Seite · Pfeil rechts"
	_body.name = "Text"
	_body.add_theme_font_override("font", _serif)
	_body.add_theme_color_override("font_color", INK)
	_body.add_theme_constant_override("line_spacing", 3)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.tab_stops = PackedFloat32Array([251])
	_body.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_body)
	resized.connect(_layout)


func open(title: String, pages: Dictionary) -> void:
	if pages.is_empty():
		return
	_title = title
	_pages = pages
	_prepare_tabs()
	_measure()
	_present()
	_select(0)


func _prepare_tabs() -> void:
	# Wiederverwenden, damit auch bei häufigem Vergleichen kein Fokus auf
	# einer bereits geschlossenen Seite landet.
	while _tabs.size() < _pages.size() and _pages.size() > 1:
		var i := _tabs.size()
		_tabs.append(_action("Page%d" % (i + 1), "", TAB_SIZE, _select.bind(i)))
		_tabs[i].toggle_mode = true
	var focus: Array[Button] = [_back]
	var headings := _pages.keys()
	for i in _tabs.size():
		var tab := _tabs[i]
		tab.visible = _pages.size() > 1 and i < _pages.size()
		if tab.visible:
			tab.text = headings[i]
			tab.accessibility_description = _pages[tab.text]
			focus.append(tab)
	for button in [_prev, _next]:
		button.visible = _pages.size() > 1
		if button.visible:
			focus.append(button)
	for i in focus.size():
		var button := focus[i]
		button.focus_previous = button.get_path_to(focus[i - 1])
		button.focus_next = button.get_path_to(focus[(i + 1) % focus.size()])
		button.focus_neighbor_top = button.focus_previous
		button.focus_neighbor_bottom = button.focus_next


func _measure() -> void:
	# Die verfügbare Serifenschrift ist vom Rechner abhängig. Alle Seiten
	# eines Buchs teilen sich den Rahmen, damit beim Blättern kein Knopf springt.
	var single := _pages.size() == 1
	var font_size := 27 if single else 25
	_body.size.x = BODY_WIDTH
	_body.add_theme_font_size_override("font_size", font_size)
	_height = 358 if single else 227 + 61 * _pages.size()
	for text: String in _pages.values():
		_body.text = text
		while _body.get_minimum_size().y > 452 and font_size > 20:
			font_size -= 1
			_body.add_theme_font_size_override("font_size", font_size)
		_height = maxi(_height, ceili(_body.get_minimum_size().y) + 276)


func _select(index: int) -> void:
	_current = index
	var heading: String = _pages.keys()[index]
	_body.text = _pages[heading]
	accessibility_name = _title + " · " + heading
	accessibility_description = _body.text
	_back.accessibility_description = _body.text if _pages.size() == 1 else ""
	_layout()
	if _pages.size() == 1:
		_back.grab_focus()
	else:
		for i in _tabs.size():
			_tabs[i].set_pressed_no_signal(i == index)
		_tabs[index].grab_focus()


func turn(step: int) -> void:
	_select(posmod(_current + step, _pages.size()))


func close() -> void:
	_dismiss()


func _layout() -> void:
	if not visible or _pages.is_empty():
		return
	var single := _pages.size() == 1
	var wide := 874 if single else 1160
	_frame = Rect2(((size - Vector2(wide, _height)) * 0.5).round(), Vector2(wide, _height))
	_back.position = _frame.position + Vector2(wide - 241, 33)
	_prev.position = _frame.position + Vector2(49, _height - 85)
	_next.position = _frame.position + Vector2(257, _height - 85)
	for i in _tabs.size():
		_tabs[i].position = _frame.position + Vector2(49, 137 + 61 * i)
	_paper = Rect2(wide - 832, 130, 790, _height - 170)
	_body.size.y = _body.get_minimum_size().y
	_body.position = _frame.position + _paper.position + Vector2(38, 72)
	queue_redraw()


func _draw() -> void:
	_draw_dialog(_frame, _title)
	if _pages.size() > 1:
		Tracery.gem(self, Vector2(36, 163 + 61 * _current), 7, GOLD)
		draw_string(_serif, Vector2(49, _height - 56), "%d von %d" % [_current + 1, _pages.size()],
			HORIZONTAL_ALIGNMENT_CENTER, TAB_SIZE.x, 19, GOLD)
	Tracery.bevel(self, _paper, 12, Color("f5e1b5"), Color("d6b882"), BRASS, 2)
	Tracery.bevel(self, _paper.grow(-8), 8, Color.TRANSPARENT, Color.TRANSPARENT, Color("966c42"))
	var line := _paper.position + Vector2(38, 56)
	draw_line(line, line + Vector2.RIGHT * BODY_WIDTH, Color("946638"))
	var heading: String = _pages.keys()[_current]
	draw_string(_heading, line + Vector2.UP * 8, heading, HORIZONTAL_ALIGNMENT_LEFT, BODY_WIDTH, 34, Color("672525"))
	var seal := line + Vector2(BODY_WIDTH - 17, -23)
	for id: String in Inscription.CUTS:
		if heading == Inscription.nameplate(id):
			var cuts := PackedVector2Array()
			for cut: Vector2 in Inscription.CUTS[id]:
				cuts.append(seal + 3.8 * cut)
			draw_polyline(cuts, INK, 3, true)
			return
	Tracery.bell(self, seal, 17)
