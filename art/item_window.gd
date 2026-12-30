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


func _weapon_values(weapon: Loot) -> Inventory:
	# Nur zum Vergleichen, auch wenn der Tausch gerade nicht ins Raster passt.
	var result := _pack.copy()
	if weapon:
		result.equipped[Loot.WEAPON] = weapon
	else:
		result.equipped.erase(Loot.WEAPON)
	return result


func _comparison(y: int, action: String, after: Inventory, slot: String) -> int:
	_text(578, y, action, 19, GOLD)
	_text(756, y, "Jetzt", 16, MUTED)
	_text(840, y, "Dann", 16, MUTED)
	draw_line(Vector2(578, y + 12), Vector2(1000, y + 12), EDGE)
	_row(y + 42, "Schaden", _pack.damage(), after.damage())
	if slot == Loot.WEAPON:
		_row(y + 76, "Reichweite", _pack.reach(), after.reach(), "m")
		_row(y + 110, "Schlagabstand", _pack.attack_time(), after.attack_time(), "s", true)
		return y + 144
	return y + 76


func _row(y: int, label: String, current: float, after: float,
		unit := "", lower_is_better := false) -> void:
	var pattern := "%d" if unit.is_empty() else "%.2f " + unit
	_text(578, y, label, 19, PAPER)
	_text(756, y, (pattern % current).replace(".", ","), 19, MUTED)
	_text(840, y, (pattern % after).replace(".", ","), 19, PAPER)
	if not is_equal_approx(current, after):
		var change := after - current
		var delta := "%+d" % change if unit.is_empty() else ("%+.2f" % change).replace(".", ",")
		var improved := change < 0 if lower_is_better else change > 0
		_text(930, y, delta, 19, MINT if improved else Color("ffae91"))


func _icon(p: Vector2, item: Loot, height: float) -> void:
	_icons.draw(item.symbol, _origin() + p, height)
	draw_set_transform(_origin())


func _footprint(item: Loot) -> String:
	return "1 Feld" if item.size == Vector2i.ONE else "%d × %d Felder" % [item.size.x, item.size.y]


func _coins(amount: int) -> String:
	return "1 Münze" if amount == 1 else "%d Münzen" % amount
