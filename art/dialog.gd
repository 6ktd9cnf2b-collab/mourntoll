extends Control

const GOLD := Color("e6c084")
const PAPER := Color("fff3dc")
const MINT := Color("74dfc9")
const MUTED := Color("b5bfc4")
const EDGE := Color("705a3e")
const SHADE := Color("03070bc9")
const BASE := Color("0d141a")
const HEADER := Color("192b31")
const BRASS := Color("ae8450")

var _serif := SystemFont.new()
var _previous: Control


func _ready() -> void:
	hide()
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_serif.font_names = PackedStringArray(["Palatino", "Georgia", "DejaVu Serif"])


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
	button.add_theme_font_size_override("font_size", 18)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, PAPER)
	button.add_theme_color_override("font_disabled_color", MUTED)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var panel := StyleBoxFlat.new()
		panel.set_border_width_all(1)
		panel.set_corner_radius_all(2)
		panel.bg_color = Color("37281c")
		panel.border_color = BRASS
		match state:
			"hover":
				panel.bg_color = Color("59402a")
				panel.border_color = GOLD
			"pressed":
				panel.bg_color = Color("18413e")
				panel.border_color = MINT
			"disabled":
				panel.bg_color = Color("151e25")
				panel.border_color = EDGE
			"focus":
				panel.bg_color = Color.TRANSPARENT
				panel.border_color = PAPER
				panel.set_border_width_all(2)
		if overlay and state != "focus":
			panel.set_border_width_all(0)
			panel.bg_color = Color.TRANSPARENT if state == "normal" else Color("fff3dc18")
		button.add_theme_stylebox_override(state, panel)


func _draw_dialog(bounds: Rect2, heading: String, centered := false, dim := SHADE,
		title_x := 46) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), dim)
	draw_set_transform(bounds.position)
	frame(self, Rect2(Vector2.ZERO, bounds.size))
	var x := 0 if centered else title_x
	var align := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(_serif, Vector2(x, 78), heading, align, bounds.size.x, 36, GOLD)
	draw_line(Vector2(44, 104), Vector2(bounds.size.x - 44, 104), EDGE)


static func frame(canvas: Control, bounds: Rect2) -> void:
	canvas.draw_rect(bounds.grow(5), Color("00000066"))
	canvas.draw_rect(bounds, BASE)
	var top := bounds.position
	var across := Vector2.RIGHT * bounds.size.x
	var down := Vector2.DOWN * 128
	canvas.draw_polygon(PackedVector2Array([top, top + across, top + across + down, top + down]),
		PackedColorArray([HEADER, HEADER, BASE, BASE]))
	canvas.draw_rect(bounds.grow(-1), BRASS, false)
	canvas.draw_rect(bounds.grow(-9), EDGE, false)
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			var corner := bounds.get_center() + bounds.size * Vector2(x, y) * 0.5
			var notch := corner - Vector2(x, y) * 10
			canvas.draw_line(notch - Vector2(26 * x, 0), notch - Vector2(0, 26 * y), GOLD, 1, true)
			_gem(canvas, notch, 4, GOLD)
	seal(canvas, bounds.get_center() - Vector2(0, bounds.size.y * 0.5 - 9))


static func cloth(canvas: Control, bounds: Rect2) -> void:
	var a := bounds.position
	var across := Vector2.RIGHT * bounds.size.x
	var down := Vector2.DOWN * bounds.size.y
	canvas.draw_polygon(PackedVector2Array([a, a + across, a + across + down, a + down]),
		PackedColorArray([HEADER, BASE, HEADER, BASE]))
	canvas.draw_rect(bounds, EDGE, false)
	for i in 2:
		var seam := a + down * i + Vector2.DOWN * (4 if i == 0 else -4)
		canvas.draw_dashed_line(seam, seam + across, EDGE, 1, 6)
		for edge in [seam + Vector2.RIGHT * 5, seam + across - Vector2.RIGHT * 5]:
			_gem(canvas, edge, 4, GOLD)


static func seal(canvas: Control, at: Vector2) -> void:
	for side: int in [-1, 1]:
		canvas.draw_line(at + Vector2(21 * side, 0), at + Vector2(80 * side, 0), GOLD)
		_gem(canvas, at + Vector2(33 * side, 0), 4, GOLD)
	_gem(canvas, at, 25, BRASS)
	_gem(canvas, at, 23, BASE)
	canvas.draw_circle(at, 13, EDGE, false, 1, true)
	canvas.draw_circle(at + Vector2.UP * 8, 2, GOLD, false, 1, true)
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 5), at + Vector2(-5, 1),
		at + Vector2(-4, -4), at + Vector2(0, -7), at + Vector2(4, -4), at + Vector2(5, 1),
		at + Vector2(7, 5)]), GOLD)
	canvas.draw_circle(at + Vector2.DOWN * 7.5, 1.6, MINT, true, -1, true)


static func _gem(canvas: Control, at: Vector2, radius: float, ink: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2.UP * radius, at + Vector2.RIGHT * radius,
		at + Vector2.DOWN * radius, at + Vector2.LEFT * radius]), ink)
