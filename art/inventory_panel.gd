extends "res://art/item_window.gd"

signal dropped(item: Loot)

const Fighter := preload("res://game/fighter.gd")
const Skills := preload("res://game/skills.gd")
const Portrait := preload("res://art/portrait.gd")
const GRID := Vector2(48, 173)
const CELL := 76
const SLOTS := {Loot.WEAPON: "Waffe", Loot.ARMOR: "Rüstung"}

var _hero: Fighter
var _skills: Skills
var _weapons: Dictionary[String, SubViewport] = {}
var _allow_drop := true
var _selected: Loot
var _preview: Inventory
var _notice := ""
var _tradeoff := ""
var _equip: Button
var _drop: Button


func _ready() -> void:
	_detail_offset = Vector2(160, 0)
	super()
	_back = _button("Close", "Zurück   [I]", _detail_offset + Vector2(840, 41), Vector2(172, 48), close)
	_equip = _button("Equip", "Anlegen", _detail_offset + Vector2(578, 510), Vector2(204, 54), _change_gear)
	_drop = _button("Drop", "Auf den Boden", _detail_offset + Vector2(794, 510), Vector2(206, 54), _drop_item)
	for slot in SLOTS:
		var button := _button(slot, "", _slot_pos(slot), Vector2(222, 82), _choose_slot.bind(slot))
		button.accessibility_name = SLOTS[slot]
	for row in Inventory.GRID.y:
		for col in Inventory.GRID.x:
			var cell := Vector2i(col, row)
			var button := _button("Cell%d%d" % [col, row], "", GRID + Vector2(cell) * CELL,
				Vector2.ONE * CELL, _choose_cell.bind(cell))
			button.gui_input.connect(_cell_input.bind(cell))
	_finish_layout()


func _slot_pos(slot: String) -> Vector2:
	return Vector2(48 if slot == Loot.WEAPON else 282, 543)


func open(inventory: Inventory, selected_item: Loot = null, hero: Fighter = null,
		allow_drop := true, skills := Skills.new()) -> void:
	_pack = inventory
	_hero = hero
	_skills = skills
	_allow_drop = allow_drop
	_prepare_weapon(Inventory.Calling.PROFILES[_pack.calling].weapon)
	_prepare_weapon(_pack.weapon_id(), _pack.weapon_grip())
	for item in _pack.bag:
		if item.slot == Loot.WEAPON:
			_prepare_weapon(item.id, item.grip)
	_present()
	_select(selected_item)
	if _equip.visible and not _equip.disabled:
		_equip.grab_focus()
	else:
		_back.grab_focus()


func _prepare_weapon(id: String, grip := "base") -> void:
	var key := id + ":" + grip
	if not _weapons.has(key):
		_weapons[key] = Portrait.weapon(self, id, grip)


func close() -> void:
	_dismiss()
	_selected = null
	_preview = null
	_pack = null
	_hero = null
	_skills = null
	closed.emit()


func _select(item: Loot, notice := "") -> void:
	_selected = item
	_preview = _pack.preview(item) if item else null
	_notice = notice
	_equip.visible = item != null
	_equip.disabled = _preview == null
	_tradeoff = ""
	if item and item.slot == Loot.WEAPON:
		var after := _preview if _preview else _weapon_values(item if _pack.bag.has(item) else null)
		_tradeoff = _weapon_changes(after)
	_equip.accessibility_description = _tradeoff
	if item and not _preview and item.slot != Loot.CONSUMABLE:
		_equip.accessibility_description += " Im Rucksack fehlt Platz."
	_drop.visible = item != null and _allow_drop
	_equip.text = "Anlegen" if _pack.bag.has(item) else "Ablegen"
	if item and item.slot == Loot.CONSUMABLE:
		_equip.text = "Verwenden"
		var full := _skills.mana >= Skills.MAX_MANA if item.mana else _hero and _hero.hp >= _hero.max_hp
		_equip.disabled = not _hero or _hero.hp <= 0 or full
	_describe_items()
	queue_redraw()


func _weapon_changes(after: Inventory) -> String:
	var changes := PackedStringArray()
	if after.damage() != _pack.damage():
		changes.append("mehr Schaden" if after.damage() > _pack.damage() else "weniger Schaden")
	if not is_equal_approx(after.reach(), _pack.reach()):
		changes.append("längere Reichweite" if after.reach() > _pack.reach() else "kürzere Reichweite")
	if not is_equal_approx(after.attack_time(), _pack.attack_time()):
		changes.append("schneller" if after.attack_time() < _pack.attack_time() else "langsamer")
	return " · ".join(changes)


func _describe_items() -> void:
	for row in Inventory.GRID.y:
		for col in Inventory.GRID.x:
			var button := get_node("Cell%d%d" % [col, row]) as Button
			var item := _at(Vector2i(col, row))
			var label := item.description() if item else "Frei"
			button.accessibility_name = "%s, Spalte %d, Reihe %d" % [label, col + 1, row + 1]
			button.tooltip_text = item.description() if item else ""
			button.accessibility_description = _equip.accessibility_description if item and item == _selected else ""
	for slot in SLOTS:
		var item: Loot = _pack.equipped.get(slot)
		var label := "Grundwaffe" if slot == Loot.WEAPON else "Frei"
		get_node(slot).accessibility_name = SLOTS[slot] + ", " + (item.description() if item else label)


func _at(cell: Vector2i) -> Loot:
	for item in _pack.bag:
		if Rect2i(_pack.bag[item], item.size).has_point(cell):
			return item
	return null


func _cell_input(event: InputEvent, cell: Vector2i) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if not event.pressed or not event.double_click:
		return
	var item := _at(cell)
	if item and item.slot != Loot.CONSUMABLE:
		# Der zweite Klick darf nach dem Tausch nicht das frei gewordene Feld bedienen.
		accept_event()
		_select(item)
		_change_gear()


func _choose_cell(cell: Vector2i) -> void:
	var item := _at(cell)
	if item:
		_select(null if item == _selected else item)
		return
	if _selected and _pack.bag.has(_selected):
		var moved := _pack.move_item(_selected, cell)
		_select(_selected, "" if moved else "Hier ist zu wenig Platz.")
		if moved:
			changed.emit()


func assign_quick(key: int) -> void:
	if key not in Inventory.GEAR_KEYS:
		return
	if not _pack.assign_quick(key, _selected):
		_select(_selected, "Wähle zuerst eine Waffe oder Rüstung.")
		return
	_select(_selected, "%s liegt jetzt auf Taste %d." % [_selected.title, key])
	changed.emit()


func _choose_slot(slot: String) -> void:
	if _selected and _pack.bag.has(_selected) and _selected.slot == slot:
		_change_gear()
		return
	var current: Loot = _pack.equipped.get(slot)
	_select(null if current == _selected else current)


func _change_gear() -> void:
	if _selected.slot == Loot.CONSUMABLE:
		if _pack.consume(_selected, _hero, _skills):
			var result := "Mana    %d / %d" % [_skills.mana, Skills.MAX_MANA] if _selected.mana else (
				"Leben nach Heilung    %d / %d" % [_hero.hp, _hero.max_hp])
			_select(null, result)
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
	_text(432, 73, "Heiltrank  × %d" % _pack.tonics().size(), 18, PAPER)
	_text(628, 73, "Mana  %d / %d" % [_skills.mana, Skills.MAX_MANA], 18, Color("abceff"))
	_draw_pack()
	_showcase()
	draw_set_transform(_origin() + _detail_offset)
	_draw_details()
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, size.y - 59, size.x, 59), BASE)
	_text(size.x * 0.5 - 240, size.y - 24, "Schnellauswahl", 18, GOLD, _serif)


func _weapon(id: String, grip: String, center: Vector2, area: Vector2) -> void:
	var texture := _weapons[id + ":" + grip].get_texture()
	var extent := texture.get_size()
	extent *= minf(area.x / extent.x, area.y / extent.y)
	var rect := Rect2(center - extent * 0.5, extent)
	draw_texture_rect(texture, Rect2(rect.position + Vector2(2, 3), extent), false, Color("00000080"))
	draw_texture_rect(texture, rect, false)


func _showcase() -> void:
	var center := Vector2(620, 381)
	for i in 12:
		draw_circle(center, 100 - 7 * i, Color("74dfc909"))
	for radius in [83, 91]:
		draw_circle(center, radius, Color("ae845060"), false, 1, true)
	for i in 36:
		var ray := Vector2.RIGHT.rotated(TAU * i / 36)
		draw_line(center + ray * 84, center + ray * (98 if i % 3 == 0 else 91), BRASS, 1, true)
	for side: int in [-1, 1]:
		var ray := Vector2.DOWN * side
		draw_line(center + ray * 91, center + ray * 243, EDGE)
		_gem(self, center + ray * 243, 4, GOLD)
	if _selected and _selected.slot != Loot.WEAPON:
		_icon(center, _selected, 156)
	else:
		var id := _selected.id if _selected else _pack.weapon_id()
		var grip := _selected.grip if _selected else _pack.weapon_grip()
		_weapon(id, grip, center, Vector2(178, 432))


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
		if item.slot == Loot.WEAPON:
			_weapon(item.id, item.grip, area.get_center(), area.size * 0.9)
		else:
			_icon(area.get_center(), item, minf(area.size.y * 0.76, area.size.x * 1.1))
	var free := _pack.free_cells()
	_text(356, 155, "1 Feld frei" if free == 1 else "%d Felder frei" % free, 18, MUTED)
	_text(48, 525, "Angelegt", 24, PAPER, _serif)
	for slot in SLOTS:
		var p := _slot_pos(slot)
		var item: Loot = _pack.equipped.get(slot)
		_frame(Rect2(p, Vector2(222, 82)), item)
		if slot == Loot.WEAPON:
			_weapon(_pack.weapon_id(), _pack.weapon_grip(), p + Vector2(33, 41), Vector2(46, 68))
		elif item:
			_icon(p + Vector2(33, 41), item, 54)
		if slot == Loot.WEAPON and not item:
			var id := _pack.weapon_id()
			var title: String = Loot.NAMES[id] if id else "Startklinge"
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
		_icons.crown(area.position + Vector2(15, 15))
	if item and _pack.quick_key(item):
		var at := area.end - Vector2(23, 23)
		draw_rect(Rect2(at, Vector2(21, 21)), BASE)
		_text(at.x + 6, at.y + 16, str(_pack.quick_key(item)), 14, GOLD)


func _draw_details() -> void:
	if not _selected:
		var id := _pack.weapon_id()
		_text(578, 172, Loot.NAMES[id] if id else "Startklinge", 33, GOLD, _serif)
		var grip := _pack.weapon_grip()
		_text(578, 209, "Angelegt" if grip == "base" else "Angelegt · " + Loot.GRIPS[grip].name, 18, MUTED)
		_text(578, 265, "Schaden", 19, MUTED)
		_text(836, 265, str(_pack.damage()), 20, PAPER)
		_text(578, 304, "Max. Leben", 19, MUTED)
		_text(836, 304, str(_pack.max_hp()), 20, PAPER)
		draw_line(Vector2(578, 335), Vector2(1000, 335), EDGE)
		_text(578, 385, "Ausrüstung wechseln", 24, GOLD, _serif)
		_text(578, 423, "Ein Klick vergleicht die Werte.", 18, PAPER)
		_text(578, 455, "Doppelklick legt Waffen und Rüstung an.", 18, PAPER)
		_text(578, 510, "Wähle ein Teil und drücke 2, 3 oder 4,", 18, PAPER)
		_text(578, 542, "um es in die Schnellauswahl zu legen.", 18, PAPER)
		_text(578, 585, "[1] Grundwaffe    [5] Heiltrank    [6] Manatrank", 16, MINT)
		_text(578, 628, _notice, 17, MINT)
		return

	var in_bag := _pack.bag.has(_selected)
	var worn: Loot = _pack.equipped.get(_selected.slot)
	var quality := "Gewöhnlich"
	if _selected.grip != "base":
		quality += " · " + Loot.GRIPS[_selected.grip].name
	elif _selected.affix in Loot.TRAITS:
		var rule: Dictionary = Loot.TRAITS[_selected.affix]
		quality = "Einzelstück · " + Loot.NAMES[_selected.id] if rule.has("base") else "Selten · " + rule.name
	elif _selected.rare:
		var trait_name := "Scharf" if _selected.slot == Loot.WEAPON else "Gefüttert"
		quality = "Selten  ·  %s +%d" % [trait_name, _selected.bonus]
	_text(578, 172, _selected.title, 33, GOLD, _serif)
	_text(578, 209, quality + "  ·  " + _footprint(_selected), 18, PAPER)
	if _selected.mana:
		_text(578, 247, "Füllt bis zu %d Mana auf" % _selected.mana, 19, MINT)
		var after := mini(Skills.MAX_MANA, _skills.mana + _selected.mana)
		_text(578, 328, "Mana             %d  →  %d" % [_skills.mana, after], 22, PAPER)
		_text(578, 386, "Mana ist voll." if _equip.disabled else "Auch im Spiel mit Taste 6.", 18, MUTED)
		_text(578, 615, _notice, 17, Color("ffbf76"))
		return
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
		comparison = "Ersetzt " + worn.description() if worn else SLOTS[_selected.slot] + "  ·  Platz frei"
	_text(578, 247, comparison, 18, MUTED)
	var action := "Beim Anlegen" if in_bag else "Beim Ablegen"
	cloth(self, Rect2(565, 260, 451, 243))
	if _tradeoff:
		_text(578, 588, _tradeoff, 16, PAPER)
	if _selected.slot == Loot.WEAPON:
		_effects(462, _selected if in_bag else null)
	_text(578, 642, "Schnellauswahl belegen   [2]   [3]   [4]", 17, GOLD)
	if not _preview:
		if _selected.slot == Loot.WEAPON:
			_comparison(287, action, _weapon_values(_selected if in_bag else null), Loot.WEAPON)
		_text(578, 432, "Im Rucksack fehlt Platz.", 23, GOLD, _serif)
		_text(578, 615, "Schaffe zusammenhängende freie Felder.", 18, PAPER)
		return
	var y := _comparison(287, action, _preview, _selected.slot)
	if _selected.slot == Loot.ARMOR:
		_row(y, "Max. Leben", _pack.max_hp(), _preview.max_hp())
		y += 34
	_row(y, "Freie Felder", _pack.free_cells(), _preview.free_cells())
	if _notice:
		_text(578, 615, _notice, 17, Color("ffbf76"))
	elif in_bag:
		_text(578, 616, "Doppelklick legt an. Zum Verschieben Feld wählen.", 17, MUTED)
	elif _selected.life > 0:
		_text(578, 615, "Vor dem nächsten Kampf füllt sich dein Leben.", 17, MUTED)
	else:
		_text(578, 615, "Beim Ablegen wandert der Fund in die Tasche.", 17, MUTED)
