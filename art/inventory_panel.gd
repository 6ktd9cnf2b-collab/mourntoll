extends "res://art/item_window.gd"

signal dropped(item: Loot)

const Fighter := preload("res://game/fighter.gd")
const GRID := Vector2(48, 173)
const CELL := 76
const SLOTS := {Loot.WEAPON: "Waffe", Loot.ARMOR: "Rüstung"}

var _hero: Fighter
var _allow_drop := true
var _selected: Loot
var _preview: Inventory
var _notice := ""
var _equip: Button
var _drop: Button


func _ready() -> void:
	super()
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
	_finish_layout()


func _slot_pos(slot: String) -> Vector2:
	return Vector2(48 if slot == Loot.WEAPON else 282, 543)


func open(inventory: Inventory, selected_item: Loot = null, hero: Fighter = null,
		allow_drop := true) -> void:
	_pack = inventory
	_hero = hero
	_allow_drop = allow_drop
	_present()
	_select(selected_item)
	if _equip.visible and not _equip.disabled:
		_equip.grab_focus()
	else:
		_back.grab_focus()


func close() -> void:
	_dismiss()
	_selected = null
	_preview = null
	_pack = null
	_hero = null
	closed.emit()


func _select(item: Loot, notice := "") -> void:
	_selected = item
	_preview = _pack.preview(item) if item else null
	_notice = notice
	_equip.visible = item != null
	_equip.disabled = _preview == null
	_drop.visible = item != null and _allow_drop
	_equip.text = "Anlegen" if _pack.bag.has(item) else "Ablegen"
	if item and item.slot == Loot.CONSUMABLE:
		_equip.text = "Verwenden"
		_equip.disabled = not _hero or _hero.hp <= 0 or _hero.hp >= _hero.max_hp
	queue_redraw()


func _choose_cell(cell: Vector2i) -> void:
	for item in _pack.bag:
		if Rect2i(_pack.bag[item], item.size).has_point(cell):
			_select(null if item == _selected else item)
			return
	if _selected and _pack.bag.has(_selected):
		var moved := _pack.move_item(_selected, cell)
		_select(_selected, "" if moved else "Hier ist zu wenig Platz.")
		if moved:
			changed.emit()


func _choose_slot(slot: String) -> void:
	if _selected and _pack.bag.has(_selected) and _selected.slot == slot:
		_change_gear()
		return
	var current: Loot = _pack.equipped.get(slot)
	_select(null if current == _selected else current)


func _change_gear() -> void:
	if _selected.slot == Loot.CONSUMABLE:
		if _pack.consume(_selected, _hero):
			_select(null, "Leben nach Heilung    %d / %d" % [_hero.hp, _hero.max_hp])
			_back.grab_focus()
			changed.emit()
		return
	var ok := _pack.equip(_selected) if _pack.bag.has(_selected) else _pack.unequip(_selected)
	if ok:
		changed.emit()
	_select(_selected, "" if ok else "Im Rucksack fehlt zusammenhängender Platz.")


func _drop_item() -> void:
	if _allow_drop and _pack.drop(_selected):
		var item := _selected
		_select(null)
		dropped.emit(item)
		changed.emit()
		_back.grab_focus()


func _draw() -> void:
	if not _pack:
		return
	_window("Inventar")
	_text(228, 76, "SPIEL PAUSIERT", 15, MUTED)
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
		var height := minf(area.size.y * 0.76, area.size.x * (2.1 if item.damage else 1.1))
		_icon(area.get_center(), item, height)
	var free := _pack.free_cells()
	_text(356, 155, "1 Feld frei" if free == 1 else "%d Felder frei" % free, 18, MUTED)
	_text(48, 525, "Angelegt", 24, PAPER, _serif)
	for slot in SLOTS:
		var p := _slot_pos(slot)
		var item: Loot = _pack.equipped.get(slot)
		_frame(Rect2(p, Vector2(222, 82)), item)
		if item:
			_icon(p + Vector2(33, 41), item, 54)
		if slot == Loot.WEAPON and not item:
			var id := _pack.weapon_id()
			var title: String = Loot.NAMES[id] if id else "Startklinge"
			_icons.draw(Loot.TEMPLATES[id].symbol if id else 0, _origin() + p + Vector2(33, 41), 54)
			draw_set_transform(_origin())
			_text(p.x + 65, p.y + 32, "Grundwaffe", 16, GOLD)
			_text(p.x + 65, p.y + 59, title, 17, PAPER)
			continue
		_text(p.x + 65, p.y + 32, SLOTS[slot], 16, GOLD)
		_text(p.x + 65, p.y + 59, item.title if item else "Frei", 17, PAPER)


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
		_text(578, 486, _notice, 19, MINT)
		return

	var in_bag := _pack.bag.has(_selected)
	var worn: Loot = _pack.equipped.get(_selected.slot)
	var quality := "Gewöhnlich"
	if _selected.rare:
		var trait_name := "Scharf" if _selected.slot == Loot.WEAPON else "Gefüttert"
		quality = "Selten  ·  %s +%d" % [trait_name, _selected.bonus]
	_text(578, 172, _selected.title, 33, GOLD, _serif)
	_text(578, 209, quality + "  ·  " + _footprint(_selected), 18, PAPER)
	if _selected.slot == Loot.CONSUMABLE:
		_text(578, 247, "Heilt bis zu %d Leben" % _selected.healing, 19, MINT)
		if _hero:
			var after := mini(_hero.max_hp, _hero.hp + _selected.healing)
			_text(578, 328, "Leben             %d  →  %d" % [_hero.hp, after], 22, PAPER)
		if _equip.disabled:
			_text(578, 386, "Nur bei Verwundung verwendbar.", 18, MUTED)
		_text(578, 615, _notice, 17, Color("ffbf76"))
		return
	var comparison := "Angelegt"
	if in_bag:
		comparison = "Ersetzt " + worn.title if worn else SLOTS[_selected.slot] + "  ·  Platz frei"
	_text(578, 247, comparison, 18, MUTED)
	var action := "Beim Anlegen" if in_bag else "Beim Ablegen"
	if not _preview:
		if _selected.slot == Loot.WEAPON:
			_comparison(287, action, _weapon_values(_selected if in_bag else null), Loot.WEAPON)
		_text(578, 440, "Im Rucksack fehlt Platz.", 23, GOLD, _serif)
		_text(578, 475, "Schaffe zusammenhängende freie Felder.", 18, PAPER)
		return
	var y := _comparison(287, action, _preview, _selected.slot)
	_row(y, "Max. Leben", _pack.max_hp(), _preview.max_hp())
	_row(y + 34, "Freie Felder", _pack.free_cells(), _preview.free_cells())
	if _notice:
		_text(578, 615, _notice, 17, Color("ffbf76"))
	elif in_bag:
		_text(578, 615, "Zum Verschieben ein freies Feld anklicken.", 18, MUTED)
	elif _selected.life > 0:
		_text(578, 615, "Vor dem nächsten Kampf füllt sich dein Leben.", 17, MUTED)
	else:
		_text(578, 615, "Beim Ablegen wandert der Fund in die Tasche.", 17, MUTED)
