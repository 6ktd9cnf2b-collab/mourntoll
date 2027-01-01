extends "res://art/item_window.gd"

signal dropped(item: Loot)

const Fighter := preload("res://game/fighter.gd")
const Skills := preload("res://game/skills.gd")
const Weapon := preload("res://art/weapon.gd")
const GRID := Vector2(48, 173)
const CELL := 76
const SLOTS := {Loot.WEAPON: "Waffe", Loot.ARMOR: "Rüstung"}

var can_drop: Callable
var _hero: Fighter
var _skills: Skills
var _allow_drop := true
var _preview: Inventory
var _notice := ""
var _base: Button
var _empty: Button
var _placing := ""
var _tradeoff := ""
var _equip: Button
var _drop: Button
var _fitting: SubViewport
var _model: Portrait.Figure
var _switch_view: Button
var _show_model := false
var _pictures: Dictionary[String, SubViewport] = {}
var _picture: SubViewport


func _ready() -> void:
	_detail_offset = Vector2(160, 0)
	super()
	_navigation("Zurück   [I]", close)
	_equip = _button("Equip", "Anlegen", _detail_offset + Vector2(578, 510), Vector2(204, 54), _change_gear)
	_drop = _button("Drop", "Auf den Boden", _detail_offset + Vector2(794, 510), Vector2(206, 54), _drop_item)
	_switch_view = _button("SwitchView", "Anprobe", Vector2(539, 573), Vector2(154, 44), _toggle_view)
	_magnifier(Vector2(536, 160), Vector2(160, 406))
	for slot in SLOTS:
		var button := _button(slot, "", _slot_pos(slot), Vector2(222, 82), _choose_slot.bind(slot))
		button.accessibility_name = SLOTS[slot]
	for row in Inventory.GRID.y:
		for col in Inventory.GRID.x:
			var cell := Vector2i(col, row)
			var button := _button("Cell%d%d" % [col, row], "", GRID + Vector2(cell) * CELL,
				Vector2.ONE * CELL, _choose_cell.bind(cell))
			button.gui_input.connect(_cell_input.bind(cell))
	_base = _action("Base", "Grundwaffe", Vector2(192, 44), _prepare_slot.bind(Inventory.BASE))
	_empty = _action("Clear", "Leeren", Vector2(100, 44), _prepare_slot.bind("clear"))
	_empty.tooltip_text = "Dann den zu leerenden Platz anklicken oder die Ziffer drücken."
	_finish_layout()


func _layout() -> void:
	super()
	if _base:
		_base.position = Vector2(size.x * 0.5 - 478, size.y - 53)
		_empty.position = Vector2(size.x * 0.5 + 385, size.y - 53)


func _slot_pos(slot: String) -> Vector2:
	return Vector2(48 if slot == Loot.WEAPON else 282, 543)


func open(inventory: Inventory, selected_item: Loot = null, hero: Fighter = null,
		allow_drop := true, skills := Skills.new()) -> void:
	_pack = inventory
	_hero = hero
	_skills = skills
	_allow_drop = allow_drop
	_present()
	_select(selected_item)
	if _equip.visible and not _equip.disabled:
		_equip.grab_focus()
	else:
		_back.grab_focus()


func close() -> void:
	_dismiss()
	_show_selection(null)
	_preview = null
	_pack = null
	_hero = null
	_skills = null
	closed.emit()


func _select(item: Loot, notice := "") -> void:
	# Ohne Auswahl zeigt die Übersicht die getragene Waffe, auch die feste Grundwaffe der Klasse.
	var wielded: Loot = _pack.equipped.get(Loot.WEAPON)
	if not item and not wielded:
		wielded = Loot.make(_pack.weapon_id())
	if not item or item != _selected:
		_show_model = not item
	_show_selection(item, wielded)
	_update_view()
	_preview = _pack.preview(item) if item else null
	_placing = ""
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
	_fit_armor()
	queue_redraw()


func _toggle_view() -> void:
	_show_model = not _show_model
	_update_view()
	queue_redraw()


func _update_view() -> void:
	_lens.visible = not _show_model
	var caption := "Angelegt"
	if _selected:
		caption = "Anprobe" if _selected.slot == Loot.ARMOR else "3D-Modell"
	_switch_view.text = ("Detailbild" if _selected else "Waffenbild") if _show_model else caption
	if not _show_model:
		return
	# Nur angeforderte Modelle rendern. Gleiche Griffe teilen sich die Aufnahme.
	var id := _selected.id if _selected else _pack.weapon_id()
	var grip := _selected.grip if _selected else _pack.weapon_grip()
	var key := id + ":" + grip
	if key not in _pictures:
		_pictures[key] = Portrait.item(self, id, grip, 1152)
	_picture = _pictures[key]


func _fit_armor() -> void:
	if _selected and _selected.slot != Loot.ARMOR:
		return
	if not _model:
		_model = Portrait.Figure.new(false)
		_model.reset(true)
		_fitting = Portrait.render(self, _model, Vector2i(344, 650), Color("9cd8ff"), 2.66, 1.02, 0.62)
		_fitting.name = "Fitting"
	var armor: Loot = _selected if _selected else _pack.equipped.get(Loot.ARMOR)
	var id := armor.id if armor else ""
	_model.set_calling(_pack.calling)
	_model.equip(_pack.weapon_id(), id, _pack.weapon_grip())
	_model.pose(0.0, false, -1.0, -1.0, false)
	# Bei Zweihändern hängt der Schild auf dem Rücken. Die Kamera blickt
	# an der Stange vorbei und lässt Platz für die Spitze über dem Helm.
	var both := Weapon.two_handed(_model.weapon_id)
	var back := id in Portrait.Figure.Armor.CLOAKS or (id in Portrait.Figure.Armor.SHIELDS and both)
	_model.rotation.y = (0.0 if back else PI) + (-0.82 if both else 0.76)
	var camera := _fitting.get_camera_3d()
	camera.size = 3.78 if _model.weapon_id in Weapon.POLES else 3.32 if both else 2.66
	camera.position.y = 1.64 + (camera.size - 2.66) * 0.5
	_fitting.render_target_update_mode = SubViewport.UPDATE_ONCE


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


func _prepare_slot(action: String) -> void:
	_select(null, "Platz zum Leeren wählen." if action == "clear" else "Platz für die Grundwaffe wählen.")
	_placing = action


func assign_quick(key: int) -> void:
	if _placing == "clear":
		_pack.clear_quick(key)
		_select(null, "Platz [%d] ist frei." % key)
	elif _placing == Inventory.BASE:
		_pack.bind_action(key, Inventory.BASE)
		_select(null, "Grundwaffe liegt jetzt auf [%d]." % key)
	elif _pack.assign_quick(key, _selected):
		_select(_selected, "%s liegt jetzt auf [%d]." % [_selected.title, key])
	else:
		_select(null, "Zuerst ein Stück oder „Leeren“ wählen.")
		return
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
	if not _allow_drop or not _selected:
		return
	if can_drop.is_valid() and not can_drop.call():
		_select(_selected, "Boden voll. Hebe auf dieser Ebene etwas auf.")
		return
	if _pack.drop(_selected):
		var item := _selected
		_select(null)
		dropped.emit(item)
		changed.emit()
		_back.grab_focus()


func _draw() -> void:
	if not _pack:
		return
	_window("Inventar")
	_text(222, 73, "Spiel pausiert", 18, MUTED, _serif)
	var x := 364
	for id in ["tonic", "tonic_large", "mana", "mana_large"]:
		_icons.paint(id, Vector2(x, 66), Vector2(32, 38))
		_text(x + 18, 73, "×%d" % _pack.tonics(id).size(), 19, PAPER, _serif)
		x += 69
	_text(634, 73, "Mana  %d / %d" % [_skills.mana, Skills.MAX_MANA], 19, Color("b2d7ff"), _serif)
	_draw_pack()
	_showcase()
	draw_set_transform(_origin() + _detail_offset)
	_draw_details()
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, size.y - 59, size.x, 59), BASE)
	var rail := Vector2(roundf(size.x * 0.5) - 496, size.y - 59)
	draw_texture_rect_region(preload("res://art/quick_bar.png"), Rect2(rail, Vector2(992, 59)),
		Rect2(0, 205, 4960, 295))


func _showcase() -> void:
	var center := Vector2(616, 370)
	var area := Vector2(165, 386)
	Tracery.window(self, Rect2(525, 127, 182, 504), Color("4a8684"))
	Tracery.divider(self, Vector2(616, 641), 91)
	if not _show_model:
		_icons.paint(_selected.id if _selected else _pack.weapon_id(), center, area)
		return
	if not _selected or _selected.slot == Loot.ARMOR:
		draw_texture_rect(_fitting.get_texture(), Rect2(530, 245, 172, 325), false)
		center = Vector2(616, 208)
		area = Vector2(110, 82)
	var texture := _picture.get_texture()
	var extent := texture.get_size()
	extent *= minf(area.x / extent.x, area.y / extent.y)
	draw_texture_rect(texture, Rect2(center - extent * 0.5, extent), false)


func _draw_pack() -> void:
	_text(48, 155, "Rucksack", 31, GOLD, _heading)
	Tracery.divider(self, Vector2(270, 147), 74)
	var pack := Rect2(GRID, Vector2(Inventory.GRID) * CELL)
	draw_rect(pack.grow(3), BASE)
	Tracery.bevel(self, pack.grow(5), 6, Color.TRANSPARENT, Color.TRANSPARENT, EDGE)
	for y in Inventory.GRID.y:
		for x in Inventory.GRID.x:
			var p := GRID + Vector2(x, y) * CELL
			var socket := Rect2(p, Vector2.ONE * CELL).grow(-2)
			Tracery.bevel(self, socket, 6, Color("0d0c0f"), Color("211e22"), Color("483c32"))
			Tracery.gem(self, socket.get_center(), 3, Color("4c4034"))
	for item in _pack.bag:
		var p := GRID + Vector2(_pack.bag[item]) * CELL
		var area := Rect2(p, Vector2(item.size) * CELL).grow(-3)
		_frame(area, item)
		_icons.paint(item.id, area.get_center(), area.size * 0.9)
	var free := _pack.free_cells()
	_text(356, 155, "1 Feld frei" if free == 1 else "%d Felder frei" % free, 18, MUTED)
	_text(48, 525, "Angelegt", 31, GOLD, _heading)
	Tracery.divider(self, Vector2(347, 517), 157)
	for slot in SLOTS:
		var p := _slot_pos(slot)
		var item: Loot = _pack.equipped.get(slot)
		_frame(Rect2(p, Vector2(222, 82)), item)
		if slot == Loot.WEAPON:
			_icons.paint(_pack.weapon_id(), p + Vector2(33, 41), Vector2(46, 68))
		elif item:
			_icons.paint(item.id, p + Vector2(33, 41), Vector2(54, 68))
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
	var rare := item and item.rare
	var rim := MINT if active else (GOLD if rare else BRASS)
	var tint := Color("244f4c") if active else (Tracery.WINE if rare else Color("38302c"))
	draw_rect(area, BASE)
	Tracery.bevel(self, area, 7, tint, BASE, rim, 3 if active else 1)
	if active:
		Tracery.bevel(self, area.grow(-5), 5, Color.TRANSPARENT, Color.TRANSPARENT, rim)
	if rare:
		_icons.crown(area.position + Vector2(15, 15))
	if item and _pack.quick_key(item) >= 0:
		var at := area.end - Vector2(23, 23)
		draw_rect(Rect2(at, Vector2(21, 21)), BASE)
		_text(at.x + 6, at.y + 16, str(_pack.quick_key(item)), 14, GOLD)


func _detail_title() -> String:
	return _origin_item.title if _origin_item else "Startklinge"


func _title_size(title: String) -> int:
	var space := _positions[_origin_button].x - _detail_offset.x - 578.0 - 8.0
	for height in [40, 36, 32, 28]:
		if _heading.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x <= space:
			return height
	return 26


func _draw_details() -> void:
	var title := _detail_title()
	_text(578, 172, title, _title_size(title), GOLD, _heading)
	if not _selected:
		var grip := _pack.weapon_grip()
		_text(578, 209, "Angelegt" if grip == "base" else "Angelegt · " + Loot.GRIPS[grip].name, 18, MUTED)
		inset(self, Rect2(565, 230, 451, 94))
		_text(578, 265, "Schaden", 19, MUTED)
		_text(836, 265, str(_pack.damage()), 20, PAPER)
		_text(578, 304, "Max. Leben", 19, MUTED)
		_text(836, 304, str(_pack.max_hp()), 20, PAPER)
		_text(578, 385, "Ausrüstung wechseln", 30, GOLD, _heading)
		_text(578, 423, "Ein Klick vergleicht die Werte.", 20, PAPER, _serif)
		_text(578, 455, "Doppelklick legt Waffen und Rüstung an.", 20, PAPER, _serif)
		Tracery.divider(self, Vector2(789, 481), 208)
		_text(578, 520, "Wähle ein Stück und drücke 1 bis 0", 20, PAPER, _serif)
		_text(578, 549, "oder klicke unten auf einen Platz.", 20, PAPER, _serif)
		_text(578, 585, "Leeren → Platz wählen   ·   Zauber unter [K]", 16, MINT)
		_text(578, 628, _notice, 17, MINT)
		return

	_text(578, 642, "Schnellzugriff · Platz anklicken oder 1 bis 0 drücken", 16, GOLD)
	var in_bag := _pack.bag.has(_selected)
	var worn: Loot = _pack.equipped.get(_selected.slot)
	var quality := "Gewöhnlich"
	if _selected.grip != "base":
		quality += " · " + Loot.GRIPS[_selected.grip].name
	elif _selected.id in Loot.HEIRLOOMS:
		var hands := "Zweihändig" if Weapon.two_handed(_selected.id) else "Einhändig"
		quality = ("Sagenwaffe" if _selected.id in Loot.SAGAS else "Erbstück") + " · " + hands
	elif _selected.affix in Loot.TRAITS:
		var rule: Dictionary = Loot.TRAITS[_selected.affix]
		quality = "Einzelstück · " + Loot.NAMES[_selected.id] if rule.has("base") else "Selten · " + rule.name
	elif _selected.rare:
		var trait_name: String = ItemLore.AFFIX_NAMES[_selected.affix]
		quality = "Selten  ·  %s +%d" % [trait_name, _selected.bonus]
	_text(578, 209, quality + "  ·  " + _footprint(_selected), 18, PAPER)
	if _selected.mana:
		_text(578, 247, "Füllt bis zu %d Mana auf" % _selected.mana, 19, MINT)
		var after := mini(Skills.MAX_MANA, _skills.mana + _selected.mana)
		_text(578, 328, "Mana             %d  →  %d" % [_skills.mana, after], 22, PAPER)
		if _equip.disabled:
			_text(578, 386, "Mana ist voll.", 18, MUTED)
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
	inset(self, Rect2(565, 260, 451, 243))
	if _tradeoff:
		_text(578, 588, _tradeoff, 16, PAPER)
	if _selected.slot == Loot.WEAPON:
		_effects(462, _selected if in_bag else null)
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
