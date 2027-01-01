extends Control

const Equipment = preload("res://game/loot.gd")
const Tracery = preload("res://art/tracery.gd")
const INTERFACE = preload("res://art/interface.tres")
const BODY = preload("res://art/fonts/Mourntoll-Glockenguss.ttf")
const INSCRIPTION = preload("res://art/fonts/Mourntoll-Nachtdorn.ttf")
const GOLD := Tracery.GOLD
const PAPER := Color("f0ede6")
const MINT := Tracery.GLASS
const MUTED := Color("bfced6")
const EDGE := Tracery.EDGE
const SHADE := Color("040b11cf")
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
	_heading = BODY
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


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
		panel.bg_color = Color(BASE, 0.0)
		panel.border_color = EDGE
		if overlay and state in ["hover", "pressed"]:
			# Angebote und Inventarplätze zeichnen Text und Bilder hinter der Taste.
			panel.border_color = MINT
			panel.border_width_left = 3
			panel.border_width_right = 3 if state == "pressed" else 0
		elif state == "hover":
			panel.bg_color = Color(HEADER, 0.5)
		elif state == "pressed":
			panel.bg_color = Color(HEADER, 0.85)
		elif state == "focus":
			panel.border_color = MINT
			if overlay:
				panel.set_border_width_all(2)
			else:
				panel.border_width_bottom = 2
				panel.expand_margin_left = -6
				panel.expand_margin_right = -6
				panel.content_margin_bottom = 0
		button.add_theme_stylebox_override(state, panel)
	if not overlay:
		button.draw.connect(_button_trim.bind(button))


static func _button_trim(button: Button) -> void:
	button.draw_set_transform(Vector2.ZERO)
	var focused := button.has_focus()
	var hover := button.is_hovered() and not button.disabled
	var ink := EDGE if button.disabled else (MINT if focused else GOLD)
	var width := button.size.x - 12
	var at := Vector2(button.size.x * 0.5, button.size.y - 2)
	if focused:
		for i in [3, 7, 12]:
			Tracery.hairline(button, at, width, Color(MINT, 0.08), i)
		Tracery.hairline(button, Vector2(at.x, 1), width * 0.92, MINT)
	else:
		button.draw_line(at - Vector2.RIGHT * width * 0.5, at + Vector2.RIGHT * width * 0.5, ink, 1, true)
	for side: int in [-1, 1]:
		var end := at + Vector2.RIGHT * width * side * 0.5
		Tracery.gem(button, end, 6 if focused else 4, GOLD if focused else ink)
		Tracery.gem(button, end, 3 if focused else 2, EDGE)
		if hover:
			Tracery.gem(button, Vector2(end.x, at.y * 0.5), 4, MINT)


# Unter hohen Fenstern bleiben die zehn Plätze samt Auswahlraute sichtbar.
func _panel_origin(extent: Vector2) -> Vector2:
	var origin := ((size - extent) * 0.5).round()
	origin.y = minf(origin.y, size.y - extent.y - 96)
	return origin


func _draw_dialog(bounds: Rect2, heading: String, centered := false, dim := SHADE,
		title_x := 46) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), dim)
	draw_set_transform(bounds.position)
	frame(self, Rect2(Vector2.ZERO, bounds.size))
	var x := 0 if centered else title_x
	var align := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(_heading, Vector2(x, 78), heading, align, bounds.size.x, 39, 2, BASE)
	draw_string(_heading, Vector2(x, 78), heading, align, bounds.size.x, 39, GOLD)
	Tracery.divider(self, Vector2(bounds.size.x * 0.5, 104), bounds.size.x * 0.5 - 39)


static func frame(canvas: Control, bounds: Rect2) -> void:
	canvas.draw_texture_rect(Tracery.MIST, bounds, false)
	canvas.draw_rect(bounds, Color(BASE, 0.44))
	var center := Vector2(bounds.get_center().x, bounds.position.y)
	Tracery.hairline(canvas, center, bounds.size.x)
	Tracery.crest(canvas, center, minf(205 if bounds.size.y >= 680 else 315, bounds.size.x * 0.65))
	Tracery.hairline(canvas, center + Vector2.DOWN * bounds.size.y, bounds.size.x)


static func inset(canvas: Control, bounds: Rect2, active := false) -> void:
	var ink := MINT if active else EDGE
	canvas.draw_rect(bounds, Color(HEADER, 0.68 if active else 0.22))
	canvas.draw_line(Vector2(bounds.position.x, bounds.end.y), bounds.end, ink, 1, true)
	if active:
		canvas.draw_line(bounds.position, Vector2(bounds.end.x, bounds.position.y), ink, 2, true)
		for x: float in [bounds.position.x, bounds.end.x]:
			Tracery.gem(canvas, Vector2(x, bounds.get_center().y), 5, MINT)


func _item_line(at: Vector2, item: Equipment, suffix: String, height: int, ink: Color) -> void:
	var font := item_font(item)
	draw_string(font, at, item.title, HORIZONTAL_ALIGNMENT_LEFT, -1, height, ink)
	at.x += font.get_string_size(item.title, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(BODY, at, suffix, HORIZONTAL_ALIGNMENT_LEFT, -1, height, ink)


static func item_font(item: Equipment) -> Font:
	return INSCRIPTION if item and item.rare else BODY
