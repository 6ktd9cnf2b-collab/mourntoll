extends Control

signal closed
signal changed

const ItemIcon := preload("res://art/item_icon.gd")
const Inventory := preload("res://game/inventory.gd")
const Loot := preload("res://game/loot.gd")
const GOLD := Color("e6c084")
const PAPER := Color("fff3dc")
const MINT := Color("74dfc9")
const MUTED := Color("b5bfc4")
const EDGE := Color("544936")
const FRAME := Vector2(1060, 680)

var _pack: Inventory
var _icons := ItemIcon.new(self)
var _serif := SystemFont.new()
var _back: Button
var _positions: Dictionary[Button, Vector2] = {}


func _ready() -> void:
	hide()
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_serif.font_names = PackedStringArray(["Palatino", "Georgia", "DejaVu Serif"])
	resized.connect(_layout)


func _finish_layout() -> void:
	var last: Button = get_child(-1)
	last.focus_next = last.get_path_to(_back)
	_back.focus_previous = _back.get_path_to(last)
	_layout()


func _button(key: String, text: String, pos: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.name = key
	button.text = text
	button.size = dimensions
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", PAPER)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		if text.is_empty():
			style.bg_color = Color.TRANSPARENT if state == "normal" else Color("fff3dc18")
		else:
			style.bg_color = Color("37281c") if state == "normal" else Color("59402a")
			style.border_color = GOLD
			style.set_border_width_all(1)
		if state == "focus":
			style.bg_color = Color.TRANSPARENT
			style.border_color = PAPER
			style.set_border_width_all(2)
		button.add_theme_stylebox_override(state, style)
	add_child(button)
	button.pressed.connect(action)
	_positions[button] = pos
	return button


func _layout() -> void:
	for button in _positions:
		button.position = _origin() + _positions[button]
	queue_redraw()


func _origin() -> Vector2:
	return ((size - FRAME) * 0.5).round()


func _window(title: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("03070bd9"))
	draw_set_transform(_origin())
	draw_rect(Rect2(Vector2.ZERO, FRAME), Color("0d141a"))
	draw_rect(Rect2(Vector2.ZERO, FRAME), GOLD, false, 1)
	draw_rect(Rect2(Vector2.ZERO, FRAME).grow(-8), EDGE, false, 1)
	_text(48, 78, title, 36, GOLD, _serif)
	_text(634, 73, _coins(_pack.gold), 21, GOLD)
	draw_line(Vector2(48, 111), Vector2(1012, 111), EDGE)
	draw_line(Vector2(536, 142), Vector2(536, 625), EDGE)


func _text(x: float, y: float, text: String, height: int, color: Color,
		font: Font = ThemeDB.fallback_font) -> void:
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _icon(p: Vector2, item: Loot, height: float) -> void:
	_icons.draw(item.symbol, _origin() + p, height)
	draw_set_transform(_origin())


func _footprint(item: Loot) -> String:
	return "1 Feld" if item.size == Vector2i.ONE else "%d × %d Felder" % [item.size.x, item.size.y]


func _coins(amount: int) -> String:
	return "1 Münze" if amount == 1 else "%d Münzen" % amount
