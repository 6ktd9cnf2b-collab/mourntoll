extends Control

const Tracery = preload("res://art/tracery.gd")
const INTERFACE = preload("res://art/interface.tres")
const SURFACES = preload("res://art/surfaces.png")
const GOLD := Tracery.GOLD
const PAPER := Color("fff0d6")
const MINT := Tracery.GLASS
const MUTED := Color("c5b9ab")
const EDGE := Tracery.EDGE
const SHADE := Color("060509ce")
const BASE := Tracery.BASE
const HEADER := Tracery.IRON
const BRASS := Tracery.BRASS

var _serif: Font
var _heading: Font
var _previous: Control


func _ready() -> void:
	hide()
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = INTERFACE
	_serif = get_theme_font("font", "Button")
	_heading = get_theme_font("heading", "Gothic")


func _present() -> void:
	if not visible and not is_instance_valid(_previous):
		_previous = get_viewport().gui_get_focus_owner()
	show()


func _dismiss() -> void:
	hide()
	if is_instance_valid(_previous) and _previous.is_visible_in_tree() and not _previous.is_queued_for_deletion():
		_previous.grab_focus()
	_previous = null


func _action(key: String, caption: String, extent: Vector2, action: Callable, overlay := false) -> Button:
	var button := Button.new()
	button.name = key
	button.text = caption
	button.size = extent
	style_button(button, overlay)
	button.pressed.connect(action)
	add_child(button)
	return button


static func style_button(button: Button, overlay := false) -> void:
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 19)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, PAPER)
	button.add_theme_color_override("font_disabled_color", MUTED)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var panel := StyleBoxFlat.new()
		panel.set_border_width_all(1)
		panel.set_corner_radius_all(4)
		panel.corner_detail = 1
		panel.bg_color = Color("292328")
		panel.border_color = BRASS
		match state:
			"hover":
				panel.bg_color = Color("5b3232")
				panel.border_color = GOLD
			"pressed":
				panel.bg_color = Color("29121a")
				panel.border_color = GOLD
			"disabled":
				panel.bg_color = Color("211e22")
				panel.border_color = EDGE
			"focus":
				panel.bg_color = Color.TRANSPARENT
				panel.border_color = PAPER
				panel.set_border_width_all(2)
		if overlay and state != "focus":
			panel.set_border_width_all(0)
			panel.bg_color = Color.TRANSPARENT if state == "normal" else Color("fff0d61f")
		button.add_theme_stylebox_override(state, panel)
	if not overlay and button.size.x >= 70:
		button.draw.connect(_button_trim.bind(button))


static func _button_trim(button: Button) -> void:
	var box := Rect2(Vector2.ZERO, button.size).grow(-3)
	var rim := GOLD if button.has_focus() or button.is_hovered() else BRASS
	if button.disabled:
		rim = EDGE
	Tracery.bevel(button, box, 5, Color.TRANSPARENT, Color.TRANSPARENT, Color(rim, 0.5))
	var top := box.position + Vector2(6, 2)
	var end := box.end - Vector2(6, 2)
	button.draw_line(top, Vector2(end.x, top.y), Color(GOLD, 0.2), 2)
	button.draw_line(Vector2(top.x, end.y), end, Color(BASE, 0.5), 2)
	if button.size.x < 148 or button.get_theme_stylebox("normal").content_margin_left > 0:
		return
	# Bei langen Beschriftungen bleibt die volle Breite für den Text frei.
	var width := button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT,
		-1, button.get_theme_font_size("font_size")).x
	if width + 40 > button.size.x:
		return
	for side: int in [-1, 1]:
		var at := box.get_center() + Vector2.RIGHT * side * (box.size.x * 0.5 - 9)
		Tracery.gem(button, at, 4, rim)


func _draw_dialog(bounds: Rect2, heading: String, centered := false, dim := SHADE,
		title_x := 46) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), dim)
	draw_set_transform(bounds.position)
	frame(self, Rect2(Vector2.ZERO, bounds.size))
	var x := 0 if centered else title_x
	var align := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(_heading, Vector2(x, 78), heading, align, bounds.size.x, 46, 4, BASE)
	draw_string(_heading, Vector2(x, 78), heading, align, bounds.size.x, 46, GOLD)
	Tracery.divider(self, Vector2(bounds.size.x * 0.5, 104), bounds.size.x * 0.5 - 39)


static func frame(canvas: Control, bounds: Rect2) -> void:
	var clear := Color.TRANSPARENT
	Tracery.bevel(canvas, bounds.grow(5), 24, Color("050306cc"), Color("050306cc"), clear)
	Tracery.bevel(canvas, bounds, 20, Color("181518"), Color("09090e"), BRASS, 2)
	# Die untere linke Viertelkachel zeigt das Eisen der Gewölbe.
	canvas.draw_texture_rect_region(SURFACES, bounds.grow(-11), Rect2(16, 644, 594, 594),
		Color("ada8ab4a"))
	Tracery.bevel(canvas, Rect2(bounds.position, Vector2(bounds.size.x, 146)).grow(-4),
		16, Tracery.WINE, Color(Tracery.WINE, 0), clear)
	Tracery.bevel(canvas, bounds.grow(-6), 16, clear, clear, EDGE)
	Tracery.bevel(canvas, bounds.grow(-12), 21, clear, clear, EDGE)
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var corner := bounds.get_center() + bounds.size * Vector2(x, y) * 0.5
			var across := Vector2.LEFT * x
			var down := Vector2.UP * y
			var pivot := corner + (across + down) * 10
			for axis in [across, down]:
				canvas.draw_line(pivot + axis * 13, pivot + axis * 72, BRASS)
				Tracery.gem(canvas, pivot + axis * 48, 4, GOLD)
			Tracery.rose(canvas, corner + (across + down) * 22, 14, Tracery.WINE)
	Tracery.crest(canvas, Vector2(bounds.get_center().x, bounds.position.y + 10))


static func inset(canvas: Control, bounds: Rect2, active := false) -> void:
	var top := Color("26403e") if active else Color("2c2627")
	var bottom := Color("162727") if active else Color("19171b")
	Tracery.bevel(canvas, bounds, 8, top, bottom, MINT if active else EDGE, 2 if active else 1)
	if active:
		for x: float in [bounds.position.x, bounds.end.x]:
			Tracery.gem(canvas, Vector2(x, bounds.get_center().y), 5, MINT)
