extends "res://art/item_window.gd"

const Portrait = preload("res://art/portrait.gd")
const Shop := preload("res://game/shop.gd")
const NAMES := ["Schmied Raban", "Krämerin Enna"]
const ROWS := 6

var _portrait: SubViewport
var _merchant: int
var _shop: Shop
var _selling := false
var _items: Array[Loot] = []
var _selected: Loot
var _page := 0
var _receipt := ""
var _trade: Button
var _offers: Array[Button] = []


func _ready() -> void:
	super()
	_back = _button("Close", "Zurück   [Esc]", Vector2(840, 41), Vector2(172, 48), close)
	_button("Buy", "Kaufen", Vector2(48, 132), Vector2(222, 46), _browse.bind(false))
	_button("Sell", "Verkaufen", Vector2(282, 132), Vector2(222, 46), _browse.bind(true))
	for row in ROWS:
		_offers.append(_button("Offer%d" % row, "", Vector2(48, 196 + row * 66),
			Vector2(456, 61), _choose.bind(row)))
	_button("Prev", "Vorige Seite", Vector2(48, 605), Vector2(162, 44), _turn.bind(-1))
	_button("Next", "Nächste Seite", Vector2(342, 605), Vector2(162, 44), _turn.bind(1))
	_trade = _button("Trade", "Kaufen", Vector2(578, 514), Vector2(422, 54), _commit)
	_finish_layout()


func open(inventory: Inventory, merchant: int) -> void:
	_pack = inventory
	_merchant = merchant
	var role := Portrait.Resident.Role.SMITH if merchant == Shop.SMITH else Portrait.Resident.Role.MERCHANT
	_portrait = Portrait.resident(self, role)
	_shop = Shop.new(merchant)
	_present()
	_browse(false)
	_choose(0)
	_back.grab_focus()


func close() -> void:
	_dismiss()
	_selected = null
	_pack = null
	_items.clear()
	_shop = null
	closed.emit()


func _browse(selling: bool) -> void:
	_selling = selling
	_page = 0
	_receipt = ""
	_refresh()


func _turn(offset: int) -> void:
	_page += offset
	_receipt = ""
	_refresh()


func _refresh() -> void:
	_selected = null
	_items.assign(_pack.bag.keys() if _selling else _shop.stock)
	_page = clampi(_page, 0, _pages() - 1)
	for row in ROWS:
		var index := _page * ROWS + row
		_offers[row].visible = index < _items.size()
		if _offers[row].visible:
			_offers[row].accessibility_name = _items[index].title
	$Prev.visible = _page > 0
	$Next.visible = _page + 1 < _pages()
	_trade.visible = false
	queue_redraw()


func _pages() -> int:
	return maxi(1, ceili(float(_items.size()) / ROWS))


func _choose(row: int) -> void:
	_selected = _items[_page * ROWS + row]
	_receipt = ""
	_trade.text = ("Verkaufen" if _selling else "Kaufen") + " für %d Gold" % _price(_selected)
	_trade.show()
	_trade.disabled = not _problem().is_empty()
	queue_redraw()


func _price(item: Loot) -> int:
	return item.resale if _selling else item.price


func _problem() -> String:
	if _selling:
		return "Die Geldbörse ist voll." if _pack.gold + _selected.resale > Inventory.MAX_GOLD else ""
	if _pack.gold < _selected.price:
		return "Du hast zu wenig Gold."
	if not _pack.copy().pickup(_selected):
		return "Im Rucksack fehlt Platz."
	return ""


func _commit() -> void:
	if not _selected:
		return
	var ok := _shop.sell(_pack, _selected) if _selling else _shop.buy(_pack, _selected)
	if not ok:
		return
	var action := "verkauft" if _selling else "gekauft"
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
	var x := 282 if _selling else 48
	draw_line(Vector2(x, 183), Vector2(x + 222, 183), MINT, 3)
	if _items.is_empty():
		_text(48, 247, "Dein Rucksack ist leer.", 22, PAPER)
	for row in ROWS:
		if not _offers[row].visible:
			break
		var item := _items[_page * ROWS + row]
		var area := Rect2(Vector2(48, 196 + row * 66), Vector2(456, 61))
		draw_rect(area, Color("18413e") if item == _selected else Color("17242a"))
		if item == _selected:
			draw_rect(area, MINT, false, 2)
		var y := area.get_center().y
		_icon(Vector2(86, y), item, 48)
		_text(128, y + 6, item.title + ("  ◆" if item.rare else ""), 19, PAPER)
		_text(380, y + 6, "%d Gold" % _price(item), 17, GOLD)
	if _pages() > 1:
		_text(251, 634, "%d / %d" % [_page + 1, _pages()], 18, PAPER)
	_details()


func _details() -> void:
	var section := "Waffen und Rüstung" if _merchant == Shop.SMITH else "Tränke und Heilmittel"
	_text(578, 165, "Dein Rucksack" if _selling else section, 23, GOLD, _serif)
	if not _selected:
		_text(578, 263, _receipt, 18, MINT)
		if not _items.is_empty():
			_text(578, 334, "Wähle einen Gegenstand aus der Liste.", 19, PAPER)
		if _selling:
			_text(578, 386, "Angelegte Ausrüstung ist geschützt.", 18, MUTED)
		elif not _receipt.is_empty():
			_text(578, 386, "Dein Kauf liegt im Rucksack. Öffne ihn mit I.", 17, MUTED)
		return
	var item := _selected
	_icon(Vector2(633, 237), item, 96)
	_text(708, 225, item.title, 28, PAPER, _serif)
	if item.slot == Loot.WEAPON:
		_text(708, 265, _footprint(item) + "  ·  +%d Schaden" % item.damage, 18, MUTED)
		_comparison(314, "Beim Anlegen", _weapon_values(item), item.slot)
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
		var balance := _pack.gold + (item.resale if _selling else -item.price)
		_text(578, 482, "Danach hast du %d Gold." % balance, 20, PAPER)
