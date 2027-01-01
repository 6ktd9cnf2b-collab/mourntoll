extends "res://art/dialog.gd"

signal closed
signal changed
signal read_requested(title: String, pages: Dictionary, special: bool)

const ItemIcon := preload("res://art/item_icon.gd")
const ItemLore := preload("res://art/item_lore.gd")
const Portrait := preload("res://art/portrait.gd")
const Inventory := preload("res://game/inventory.gd")
const Loot := preload("res://game/loot.gd")
const FRAME := Vector2(1060, 680)

var _pack: Inventory
var _selected: Loot
var _icons := ItemIcon.new(self)
var _lens: Button
var _detail := preload("res://art/item_detail.gd").new()
var _back: Button
var _origin_button: Button
var _origin_item: Loot
var _positions: Dictionary[Button, Vector2] = {}
var _detail_offset := Vector2.ZERO


func _ready() -> void:
	super()
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(_layout)


func _navigation(caption: String, on_close: Callable) -> void:
	_back = _button("Close", caption, _detail_offset + Vector2(840, 41), Vector2(172, 48), on_close)
	_origin_button = _button("Origin", "Herkunft", _detail_offset + Vector2(883, 132), Vector2(129, 46), _read_origin)
	_origin_button.hide()


func _show_selection(item: Loot, fallback: Loot = null) -> void:
	_selected = item
	_origin_item = item if item else fallback
	_origin_button.visible = _origin_item != null
	_origin_button.accessibility_name = "Herkunft · " + _origin_item.description() if _origin_item else ""


func _read_origin() -> void:
	if _origin_item:
		read_requested.emit(_origin_item.title, ItemLore.origin(_origin_item), _origin_item.rare)


func _finish_layout() -> void:
	var last: Button = get_child(-1)
	last.focus_next = last.get_path_to(_back)
	_back.focus_previous = _back.get_path_to(last)
	# Die Schnellplätze liegen im Inventar über dem Dialog. Die Großansicht
	# bekommt eine eigene Ebene, damit auch Klicks auf die Leiste sie schließen.
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_detail)
	visibility_changed.connect(_detail.hide)
	_layout()


func _magnifier(at: Vector2, dimensions: Vector2) -> void:
	_lens = _button("Magnify", "", at, dimensions, func(): _detail.present(_lens, _origin_item))
	_lens.accessibility_name = "Gegenstand vergrößern"
	_lens.tooltip_text = "Bild vergrößern"
	_lens.draw.connect(_draw_lens)


func _draw_lens() -> void:
	var at := Vector2(_lens.size.x - 16, 15)
	_lens.draw_circle(at, 12, BASE, true, -1, true)
	_lens.draw_circle(at, 6, GOLD, false, 1.8, true)
	_lens.draw_line(at + Vector2(4, 4), at + Vector2(10, 10), GOLD, 3, true)
	_lens.draw_line(at + Vector2.LEFT * 3, at + Vector2.RIGHT * 3, PAPER, 1.4, true)
	_lens.draw_line(at + Vector2.UP * 3, at + Vector2.DOWN * 3, PAPER, 1.4, true)


func _button(key: String, text: String, pos: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := _action(key, text, dimensions, action, text.is_empty())
	_positions[button] = pos
	return button


func _layout() -> void:
	for button in _positions:
		button.position = _origin() + _positions[button]
	queue_redraw()


func _origin() -> Vector2:
	return _panel_origin(FRAME + _detail_offset)


func _window(title: String, title_x := 46) -> void:
	_draw_dialog(Rect2(_origin(), FRAME + _detail_offset), title, false, SHADE, title_x)
	var coin := Vector2(640 + _detail_offset.x, 66)
	draw_circle(coin, 10, GOLD, true, -1, true)
	draw_circle(coin, 8, EDGE, true, -1, true)
	Tracery.gem(self, coin, 6, GOLD)
	_text(658 + _detail_offset.x, 73, "%d Gold" % _pack.gold, 21, GOLD, _serif)


func _text(x: float, y: float, text: String, height: int, color: Color,
		font: Font = BODY) -> void:
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _weapon_values(weapon: Loot) -> Inventory:
	# Nur zum Vergleichen, auch wenn der Tausch gerade nicht ins Raster passt.
	var result := _pack.copy()
	if weapon:
		result.equipped[Loot.WEAPON] = weapon
	else:
		result.equipped.erase(Loot.WEAPON)
	return result


func _effects(y: int, weapon: Loot) -> void:
	var worn: Loot = _pack.equipped.get(Loot.WEAPON)
	if weapon and worn and weapon.affix == worn.affix:
		if weapon.effect():
			_text(578, y, "Bleibt · " + weapon.effect(), 17, PAPER)
		return
	if weapon and weapon.effect():
		_text(578, y, "Neu · " + weapon.effect(), 17, MINT)
		y += 28
	if worn and worn.effect():
		_text(578, y, "Entfällt · " + worn.effect(), 17, Color("ffae91"))


func _comparison(y: int, action: String, after: Inventory, slot: String) -> int:
	_text(578, y, action, 21, GOLD, _serif)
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
	var fine := unit == "s" and (not is_equal_approx(current, snappedf(current, 0.01))
		or not is_equal_approx(after, snappedf(after, 0.01)))
	var pattern := "%d" if unit.is_empty() else ("%.4f " if fine else "%.2f ") + unit
	var height := 17 if fine else 19
	_text(578, y, label, 19, PAPER)
	_text(750, y, (pattern % current).replace(".", ","), height, MUTED)
	_text(840, y, (pattern % after).replace(".", ","), height, PAPER)
	if not is_equal_approx(current, after):
		var change := after - current
		var delta := "%+d" % change if unit.is_empty() else (("%+.4f" if fine else "%+.2f") % change).replace(".", ",")
		var improved := change < 0 if lower_is_better else change > 0
		var ink := MINT if improved else Color("ffae91")
		var at := Vector2(728, y - 6)
		var up := Vector2.UP * (7 if improved else -7)
		var side := Vector2.RIGHT * 6
		draw_colored_polygon(PackedVector2Array([at + up, at - up * 0.6 - side, at - up * 0.6 + side]), ink)
		_text(930, y, delta, height, ink)


func _footprint(item: Loot) -> String:
	return "1 Feld" if item.size == Vector2i.ONE else "%d × %d Felder" % [item.size.x, item.size.y]
