extends "res://art/item_window.gd"

signal conversation_requested(merchant: int)

const Shop := preload("res://game/shop.gd")
const NAMES := ["Schmied Raban", "Krämerin Enna"]
const ROWS := 6
enum Mode { BUY, SELL, GRIPS }

var _portrait: SubViewport
var _merchant: int
var _shop: Shop
var _mode := Mode.BUY
var _grips: Dictionary[String, Button] = {}
var _choice := ""
var _items: Array[Loot] = []
var _page := 0
var _receipt := ""
var _trade: Button
var _offers: Array[Button] = []


func _ready() -> void:
	super()
	_navigation("Zurück   [Esc]", close)
	_button("Conversation", "Gespräch", Vector2(434, 41), Vector2(168, 48),
		func(): conversation_requested.emit(_merchant))
	_magnifier(Vector2(572, 183), Vector2(126, 111))
	_button("Buy", "Kaufen", Vector2(48, 132), Vector2(222, 46), _browse.bind(Mode.BUY))
	_button("Sell", "Verkaufen", Vector2(282, 132), Vector2(222, 46), _browse.bind(Mode.SELL))
	_button("Grips", "Griffe", Vector2(360, 132), Vector2(144, 46), _browse.bind(Mode.GRIPS))
	for row in ROWS:
		_offers.append(_button("Offer%d" % row, "", Vector2(48, 196 + row * 66),
			Vector2(456, 61), _choose.bind(row)))
	_button("Prev", "Vorige Seite", Vector2(48, 605), Vector2(162, 44), _turn.bind(-1))
	_button("Next", "Nächste Seite", Vector2(342, 605), Vector2(162, 44), _turn.bind(1))
	for id: String in Loot.GRIPS:
		var pos := Vector2(578 + _grips.size() * 144, 269)
		_grips[id] = _button("Grip_" + id, Loot.GRIPS[id].name, pos, Vector2(136, 46), _preview.bind(id))
	_trade = _button("Trade", "Kaufen", Vector2(578, 514), Vector2(422, 54), _commit)
	_finish_layout()


func open(inventory: Inventory, merchant: int, returned := false, completed := false, layers := 0) -> void:
	_pack = inventory
	_merchant = merchant
	$Conversation.accessibility_name = "Gespräch mit " + NAMES[merchant]
	var role := Portrait.Resident.Role.SMITH if merchant == Shop.SMITH else Portrait.Resident.Role.MERCHANT
	_portrait = Portrait.resident(self, role)
	_shop = Shop.new(merchant, returned, completed, layers)
	$Grips.visible = merchant == Shop.SMITH
	$Grips.disabled = not _shop.grips_unlocked
	$Grips.tooltip_text = "Kostenlos nach der ersten Heimkehr" if $Grips.disabled else "Einhandwaffen ausbalancieren"
	var width := 144 if $Grips.visible else 222
	var sell := $Sell as Button
	$Buy.size.x = width
	sell.size.x = width
	_positions[sell] = Vector2(60 + width, 132)
	_layout()
	_present()
	_browse(Mode.BUY)
	_choose(0)
	_back.grab_focus()


func close() -> void:
	_dismiss()
	_show_selection(null)
	_pack = null
	_items.clear()
	_shop = null
	closed.emit()


func _browse(mode: Mode) -> void:
	if mode == Mode.GRIPS and not _shop.grips_unlocked:
		return
	_mode = mode
	_page = 0
	_receipt = ""
	_refresh()


func _turn(offset: int) -> void:
	_page += offset
	_receipt = ""
	_refresh()


func _refresh() -> void:
	_show_selection(null)
	_lens.hide()
	for button in _grips.values():
		button.hide()
	_items.assign(_shop.stock if _mode == Mode.BUY else _pack.bag.keys())
	if _mode == Mode.GRIPS:
		_items = _items.filter(func(item: Loot): return item.adjustable())
	_page = clampi(_page, 0, _pages() - 1)
	for row in ROWS:
		var index := _page * ROWS + row
		_offers[row].visible = index < _items.size()
		if _offers[row].visible:
			var item := _items[index]
			_offers[row].accessibility_name = item.description()
			if _mode == Mode.GRIPS:
				_offers[row].accessibility_name += " · " + _location(item)
	$Prev.visible = _page > 0
	$Next.visible = _page + 1 < _pages()
	_trade.visible = false
	queue_redraw()


func _pages() -> int:
	return maxi(1, ceili(float(_items.size()) / ROWS))


func _choose(row: int) -> void:
	_show_selection(_items[_page * ROWS + row])
	_lens.visible = _mode != Mode.GRIPS
	_receipt = ""
	if _mode == Mode.GRIPS:
		_preview(_selected.grip)
		return
	_trade.accessibility_name = ""
	_trade.text = ("Verkaufen" if _mode == Mode.SELL else "Kaufen") + " für %d Gold" % _price(_selected)
	_trade.show()
	_trade.disabled = not _problem().is_empty()
	queue_redraw()


func _location(item: Loot) -> String:
	var cell := _pack.bag[item]
	var key := _pack.quick_key(item)
	var place := "Spalte %d · Reihe %d" % [cell.x + 1, cell.y + 1]
	return place + (" · [%d]" % key if key >= 0 else "")


func _preview(choice: String) -> void:
	if not _selected or _mode != Mode.GRIPS:
		return
	_choice = choice
	for id in _grips:
		var button := _grips[id]
		button.show()
		button.accessibility_name = Loot.GRIPS[id].name + (" · ausgewählt" if id == choice else "")
	var next := Loot.strike_for(_selected.id, choice)
	_trade.disabled = choice == _selected.grip
	_trade.text = "Bereits eingestellt" if _trade.disabled else "Kostenlos bestätigen"
	_trade.accessibility_name = ("%s · %s · %.2f auf %.2f m · %.4f auf %.4f s · %s" % [
		_selected.title, Loot.GRIPS[choice].name, _selected.reach(), next.reach,
		_selected.attack_time(), next.windup + next.recovery, _trade.text]).replace(".", ",")
	_trade.show()
	queue_redraw()


func _price(item: Loot) -> int:
	return item.resale if _mode == Mode.SELL else item.price


func _problem() -> String:
	if _mode == Mode.SELL:
		return "Die Geldbörse ist voll." if _pack.gold + _selected.resale > Inventory.MAX_GOLD else ""
	if _pack.gold < _selected.price:
		return "Du hast zu wenig Gold."
	if not _pack.copy().pickup(_selected):
		return "Im Rucksack fehlt Platz."
	return ""


func _commit() -> void:
	if not _selected:
		return
	if _mode == Mode.GRIPS:
		if _shop.adjust(_pack, _selected, _choice):
			_receipt = "%s · %s · 0 Gold" % [_selected.title, Loot.GRIPS[_choice].name]
			_refresh()
			$Grips.grab_focus()
			changed.emit()
		return
	var ok := _shop.sell(_pack, _selected) if _mode == Mode.SELL else _shop.buy(_pack, _selected)
	if not ok:
		return
	var action := "verkauft" if _mode == Mode.SELL else "gekauft"
	_receipt = "%s für %d Gold %s." % [_selected.title, _price(_selected), action]
	_refresh()
	_back.grab_focus()
	changed.emit()


func _draw() -> void:
	if not _pack:
		return
	_window(NAMES[_merchant], 133)
	draw_line(Vector2(536, 142), Vector2(536, 625), EDGE)
	Portrait.draw(self, _portrait, Vector2(78, 61), 33.0)
	var tab: Button = [$Buy, $Sell, $Grips][_mode]
	var x := _positions[tab].x
	draw_line(Vector2(x, 183), Vector2(x + tab.size.x, 183), MINT, 3)
	if _items.is_empty():
		var empty := "Keine passende Waffe im Rucksack." if _mode == Mode.GRIPS else "Dein Rucksack ist leer."
		_text(48, 247, empty, 22, PAPER)
	for row in ROWS:
		if not _offers[row].visible:
			break
		var item := _items[_page * ROWS + row]
		var area := Rect2(Vector2(48, 196 + row * 66), Vector2(456, 61))
		inset(self, area, item == _selected)
		var y := area.get_center().y
		_icons.draw(item.id, _origin() + Vector2(86, y), 49)
		draw_set_transform(_origin())
		if _mode == Mode.GRIPS:
			_text(128, y - 4, item.title, 19, PAPER)
			_text(128, y + 19, _location(item), 16, MUTED)
			_text(365, y + 6, Loot.GRIPS[item.grip].name, 17, GOLD)
		else:
			var title := item.description() + ("  ◆" if item.rare else "")
			_text(128, y + 6, title, 17 if item.grip != "base" else 19, PAPER)
			_text(391, y + 6, "%d Gold" % _price(item), 17, GOLD)
	if _pages() > 1:
		_text(251, 634, "%d / %d" % [_page + 1, _pages()], 18, PAPER)
	if _mode == Mode.GRIPS:
		_grip_details()
	else:
		_details()
		if _merchant == Shop.SMITH and not _shop.grips_unlocked:
			_text(578, 615, "Griffe gibt es nach deiner ersten Heimkehr.", 17, MUTED)


func _grip_details() -> void:
	_text(578, 165, "Waffengriff ändern", 30, GOLD, _heading)
	if not _selected:
		_text(578, 224, _receipt, 18, MINT)
		_text(578, 300, "Wähle eine gewöhnliche Einhandwaffe", 19, PAPER)
		_text(578, 328, "aus dem Rucksack. Lege sie vorher ab.", 19, PAPER)
		_text(578, 391, "Auch das Zurücksetzen ist kostenlos.", 18, MUTED)
		return
	_text(578, 207, _selected.title + " · " + _location(_selected), 18, PAPER)
	_text(578, 245, "Vorschau · " + Loot.GRIPS[_choice].name, 19, MINT)
	var choice := _grips[_choice]
	var x := _positions[choice].x
	draw_line(Vector2(x, 320), Vector2(x + choice.size.x, 320), MINT, 3)
	var next := Loot.strike_for(_selected.id, _choice)
	_text(750, 354, "Jetzt", 16, MUTED)
	_text(840, 354, "Dann", 16, MUTED)
	draw_line(Vector2(578, 366), Vector2(1000, 366), EDGE)
	_row(398, "Reichweite", _selected.reach(), next.reach, "m")
	_row(435, "Schlagabstand", _selected.attack_time(), next.windup + next.recovery, "s", true)
	_text(578, 485, "Schaden und Ausholen bleiben gleich.", 18, MUTED)
	_text(578, 617, "[Esc]  Ohne Änderung zurück ins Dorf.", 17, MUTED)


func _details() -> void:
	var section := "Waffen und Rüstung" if _merchant == Shop.SMITH else "Heil- und Manatränke"
	_text(578, 165, "Dein Rucksack" if _mode == Mode.SELL else section, 30, GOLD, _heading)
	if not _selected:
		_text(578, 263, _receipt, 18, MINT)
		if not _items.is_empty():
			_text(578, 334, "Wähle einen Gegenstand aus der Liste.", 19, PAPER)
		if _mode == Mode.SELL:
			_text(578, 386, "Angelegte Ausrüstung ist geschützt.", 18, MUTED)
		elif not _receipt.is_empty():
			_text(578, 386, "Dein Kauf liegt im Rucksack. Öffne ihn mit I.", 17, MUTED)
		return
	var item := _selected
	_icons.paint(item.id, Vector2(633, 237), Vector2(110, 96))
	_text(708, 225, item.title, 31, PAPER, _heading)
	if item.slot == Loot.WEAPON:
		_text(708, 265, _footprint(item) + "  ·  +%d Schaden" % item.damage, 18, MUTED)
		_comparison(314, "Beim Anlegen", _weapon_values(item), item.slot)
		if _mode == Mode.SELL and item.effect():
			_text(578, 594, item.effect(), 17, MINT)
		elif _mode == Mode.BUY:
			_effects(594, item)
	else:
		_text(708, 265, _footprint(item), 18, MUTED)
		var effect := "Heilt bis zu %d Leben" % item.healing
		if item.mana:
			effect = "Füllt bis zu %d Mana auf" % item.mana
		elif item.slot == Loot.ARMOR:
			effect = "Max. Leben  +%d" % item.life
		_text(578, 370, effect, 24, MINT)
	draw_line(Vector2(578, 444), Vector2(1000, 444), EDGE)
	var problem := _problem()
	if not problem.is_empty():
		_text(578, 482, problem, 21, Color("ffbf76"))
	else:
		var balance := _pack.gold + (item.resale if _mode == Mode.SELL else -item.price)
		_text(578, 482, "Danach hast du %d Gold." % balance, 20, PAPER)
