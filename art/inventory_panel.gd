extends Control

signal closed
signal changed
signal dropped(item: Loot)

const Inventory := preload("res://game/inventory.gd")
const Loot := preload("res://game/loot.gd")
const GOLD := Color("e6c084")
const PAPER := Color("fff3dc")
const MINT := Color("74dfc9")
const MUTED := Color("b5bfc4")
const EDGE := Color("544936")
const FRAME := Vector2(1060, 680)
const GRID := Vector2(48, 173)
const CELL := 76
const SLOTS := {Loot.WEAPON: "Waffe", Loot.ARMOR: "Rüstung"}

var _pack: Inventory
var _selected: Loot
var _preview: Inventory
var _notice := ""
var _serif := SystemFont.new()
var _equip: Button
var _drop: Button
var _back: Button
var _positions: Dictionary[Button, Vector2] = {}


func _ready() -> void:
	hide()
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_serif.font_names = PackedStringArray(["Palatino", "Georgia", "DejaVu Serif"])
	_back = _button("Close", "Zurück   [I]", Vector2(840, 41), Vector2(172, 48), close)
	_equip = _button("Equip", "Anlegen", Vector2(578, 510), Vector2(204, 54), _change_gear)
	_drop = _button("Drop", "Auf den Boden", Vector2(794, 510), Vector2(206, 54), _drop_item)
	for slot in SLOTS:
		var button := _button(slot, "", _slot_pos(slot), Vector2(222, 82), _choose_slot.bind(slot))
		button.accessibility_name = SLOTS[slot]
	for row in Inventory.GRID.y:
		for col in Inventory.GRID.x:
			var cell := Vector2i(col, row)
			var button := _button("Cell%d%d" % [col, row], "", GRID + Vector2(cell) * CELL,
				Vector2.ONE * CELL, _choose_cell.bind(cell))
			button.accessibility_name = "Spalte %d, Reihe %d" % [col + 1, row + 1]
	var last: Button = get_child(-1)
	last.focus_next = last.get_path_to(_back)
	_back.focus_previous = _back.get_path_to(last)
	resized.connect(_layout)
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


func _slot_pos(slot: String) -> Vector2:
	return Vector2(48 if slot == Loot.WEAPON else 282, 543)


func open(inventory: Inventory, selected_item: Loot = null) -> void:
	_pack = inventory
	show()
	_select(selected_item)
	if _preview:
		_equip.grab_focus()
	else:
		_back.grab_focus()


func close() -> void:
	hide()
	_selected = null
	_preview = null
	_pack = null
	closed.emit()


func _select(item: Loot, notice := "") -> void:
	_selected = item
	_preview = _pack.preview(item) if item else null
	_notice = notice
	_equip.visible = item != null
	_equip.disabled = _preview == null
	_drop.visible = item != null
	_equip.text = "Anlegen" if _pack.bag.has(item) else "Ablegen"
	queue_redraw()


func _choose_cell(cell: Vector2i) -> void:
	for item in _pack.bag:
		if Rect2i(_pack.bag[item], item.size).has_point(cell):
			_select(null if item == _selected else item)
			return
	if _selected and _pack.bag.has(_selected):
		var moved := _pack.move_item(_selected, cell)
		_select(_selected, "" if moved else "Hier ist zu wenig Platz.")


func _choose_slot(slot: String) -> void:
	if _selected and _pack.bag.has(_selected) and _selected.slot == slot:
		_change_gear()
		return
	var current: Loot = _pack.equipped.get(slot)
	_select(null if current == _selected else current)


func _change_gear() -> void:
	var ok := _pack.equip(_selected) if _pack.bag.has(_selected) else _pack.unequip(_selected)
	if ok:
		changed.emit()
	_select(_selected, "" if ok else "Im Rucksack fehlt zusammenhängender Platz.")


func _drop_item() -> void:
	if _pack.drop(_selected):
		var item := _selected
		_select(null)
		changed.emit()
		dropped.emit(item)
		_back.grab_focus()


func _draw() -> void:
	if not _pack:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("03070bd9"))
	draw_set_transform(_origin())
	draw_rect(Rect2(Vector2.ZERO, FRAME), Color("0d141a"))
	draw_rect(Rect2(Vector2.ZERO, FRAME), GOLD, false, 1)
	draw_rect(Rect2(Vector2.ZERO, FRAME).grow(-8), EDGE, false, 1)
	_text(48, 78, "Inventar", 40, GOLD, _serif)
	_text(228, 76, "SPIEL PAUSIERT", 15, MUTED)
	draw_line(Vector2(48, 111), Vector2(1012, 111), EDGE)
	draw_line(Vector2(536, 142), Vector2(536, 625), EDGE)
	_draw_pack()
	_draw_details()


func _draw_pack() -> void:
	_text(48, 155, "Rucksack", 24, PAPER, _serif)
	for y in Inventory.GRID.y:
		for x in Inventory.GRID.x:
			var p := GRID + Vector2(x, y) * CELL
			draw_rect(Rect2(p, Vector2.ONE * CELL).grow(-1), Color("27343b"), false)
	for item in _pack.bag:
		var p := GRID + Vector2(_pack.bag[item]) * CELL
		var area := Rect2(p, Vector2(item.size) * CELL).grow(-3)
		_frame(area, item)
		_icon(area.get_center(), item, area.size.y * 0.76)
	var free := _pack.free_cells()
	_text(356, 155, "1 Feld frei" if free == 1 else "%d Felder frei" % free, 18, MUTED)
	_text(48, 525, "Angelegt", 24, PAPER, _serif)
	for slot in SLOTS:
		var p := _slot_pos(slot)
		var item: Loot = _pack.equipped.get(slot)
		_frame(Rect2(p, Vector2(222, 82)), item)
		if item:
			_icon(p + Vector2(33, 41), item, 54)
		_text(p.x + 65, p.y + 32, SLOTS[slot], 16, GOLD)
		_text(p.x + 65, p.y + 59, item.title if item else "Frei", 18, PAPER)


func _frame(area: Rect2, item: Loot) -> void:
	var active := item and item == _selected
	draw_rect(area, Color("18413e") if active else Color("17242a"))
	draw_rect(area, MINT if active else EDGE, false, 3 if active else 1)
	if item and item.rare:
		_text(area.position.x + 7, area.position.y + 21, "◆", 16, GOLD)


func _draw_details() -> void:
	if not _selected:
		_text(578, 222, "Wähle einen Gegenstand", 30, GOLD, _serif)
		_text(578, 273, "Ein Klick zeigt dir, was sich beim Anlegen", 19, PAPER)
		_text(578, 304, "oder Ablegen ändert.", 19, PAPER)
		_text(578, 378, "Schaden", 19, MUTED)
		_text(836, 378, str(_pack.damage()), 20, PAPER)
		_text(578, 424, "Max. Leben", 19, MUTED)
		_text(836, 424, str(_pack.max_hp()), 20, PAPER)
		return

	var in_bag := _pack.bag.has(_selected)
	var worn: Loot = _pack.equipped.get(_selected.slot)
	var quality := "Gewöhnlich"
	if _selected.rare:
		var trait_name := "Scharf" if _selected.slot == Loot.WEAPON else "Gefüttert"
		quality = "Selten  ·  %s +%d" % [trait_name, _selected.bonus]
	_text(578, 172, _selected.title, 33, GOLD, _serif)
	_text(578, 209, "%s  ·  %d × %d Felder" % [quality, _selected.size.x, _selected.size.y], 18, PAPER)
	var comparison := "Angelegt"
	if in_bag:
		comparison = "Ersetzt " + worn.title if worn else SLOTS[_selected.slot] + "  ·  Platz frei"
	_text(578, 247, comparison, 18, MUTED)
	if not _preview:
		_text(578, 358, "Im Rucksack fehlt Platz.", 23, GOLD, _serif)
		_text(578, 398, "Schaffe zusammenhängende freie Felder.", 18, PAPER)
		return
	_text(578, 306, "Beim Anlegen" if in_bag else "Beim Ablegen", 19, GOLD)
	_text(774, 306, "Jetzt", 16, MUTED)
	_text(858, 306, "Dann", 16, MUTED)
	draw_line(Vector2(578, 320), Vector2(1000, 320), EDGE)
	_row(359, "Schaden", _pack.damage(), _preview.damage())
	_row(402, "Max. Leben", _pack.max_hp(), _preview.max_hp())
	_row(445, "Freie Felder", _pack.free_cells(), _preview.free_cells())
	if _notice:
		_text(578, 615, _notice, 17, Color("ffbf76"))
	elif in_bag:
		_text(578, 615, "Zum Verschieben ein freies Feld anklicken.", 18, MUTED)
	elif _selected.life > 0:
		_text(578, 615, "Vor dem nächsten Kampf füllt sich dein Leben.", 17, MUTED)
	else:
		_text(578, 615, "Beim Ablegen wandert der Fund in die Tasche.", 17, MUTED)


func _row(y: int, label: String, current: int, after: int) -> void:
	_text(578, y, label, 19, PAPER)
	_text(774, y, str(current), 19, MUTED)
	_text(858, y, str(after), 19, PAPER)
	var change := after - current
	if change:
		_text(944, y, "%+d" % change, 19, MINT if change > 0 else Color("ffae91"))


func _text(x: float, y: float, text: String, height: int, color: Color,
		font: Font = ThemeDB.fallback_font) -> void:
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _icon(p: Vector2, item: Loot, height: float) -> void:
	var scale_factor := height / 100.0
	draw_set_transform(_origin() + p, 0.0, Vector2.ONE * scale_factor)
	if item.slot == Loot.WEAPON:
		var blade := GOLD if item.id == "bronze" else Color("c2d5dd")
		draw_line(Vector2(0, 25), Vector2(0, 47), Color("ad663d"), 6)
		draw_circle(Vector2(0, 47), 4, GOLD)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -50), Vector2(8, -33),
			Vector2(6, 23), Vector2(-6, 23), Vector2(-8, -33)]), blade)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -50), Vector2(8, -33),
			Vector2(6, 23), Vector2(0, 23)]), blade.darkened(0.35))
		draw_polyline(PackedVector2Array([Vector2(-15, 27), Vector2(0, 22), Vector2(15, 27)]), GOLD, 5)
		draw_circle(Vector2(0, 23), 4, MINT)
	else:
		var steel := Color("7b93a4") if item.id == "mail" else Color("b58954")
		for side in [-1, 1]:
			var half := PackedVector2Array([Vector2(0, -28), Vector2(14, -46), Vector2(38, -35),
				Vector2(25, -12), Vector2(21, 36), Vector2(0, 48)])
			draw_colored_polygon(Transform2D.IDENTITY.scaled(Vector2(side, 1)) * half,
				steel if side < 0 else steel.darkened(0.25))
			draw_line(Vector2(side * 28, -29), Vector2(0, -6), GOLD, 4)
		draw_line(Vector2(-22, 23), Vector2(22, 23), Color("623923"), 10)
		draw_rect(Rect2(-6, 18, 12, 10), GOLD, false, 3)
	draw_set_transform(_origin())
