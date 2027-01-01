extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const InventoryPanel = preload("res://art/inventory_panel.gd")
const ItemLore = preload("res://art/item_lore.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Shop = preload("res://game/shop.gd")
const ShopPanel = preload("res://art/shop_panel.gd")
const SkillsPanel = preload("res://art/skills_panel.gd")
const Spells = preload("res://game/spells.gd")

var _title := ""
var _special := false
var _pages := {}


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	_origins(check)
	_inventory(tree.root, check)
	_shop(tree.root, check)
	_spells(tree.root, check)


func _origins(check: Callable) -> void:
	var lines := []
	for id: String in Loot.TEMPLATES:
		var line: String = ItemLore.origin(Loot.make(id)).Herkunft
		check.call(not line.is_empty() and line not in lines, "Eigene Herkunft für " + Loot.NAMES[id])
		lines.append(line)
	for id in ["fork", "shroud", "halberd"]:
		var place: String = {"fork": "Erlenbruch", "shroud": "Frostchor", "halberd": "Nachtwald"}[id]
		var pages := ItemLore.origin(Loot.make(id))
		check.call(place in " ".join(pages.keys()) and pages.Herkunft == ItemLore.ORIGINS[id],
			"Spur und Nebenpfad bleiben am selben Fund lesbar · " + id)
	var bench := ItemLore.origin(Loot.make("hatchet", "bloodcast"))
	check.call("Werkbank" in " ".join(bench.values()), "Blutguss bewahrt die Szene in der Werkstatt")
	for id: String in Loot.AFFIXES.keys() + Loot.TRAITS.keys():
		if Loot.TRAITS.get(id, {}).has("base"):
			continue
		var template := "shroud" if id == "lined" else "dirk"
		var item := Loot.make(template, id, Loot.AFFIXES.get(id, {}).get("min", 0))
		var pages := ItemLore.origin(item)
		var plain := ItemLore.origin(Loot.make(template))
		var extra: String = pages.values().back() if pages.size() == plain.size() + 1 else ""
		check.call(pages.Herkunft == plain.Herkunft
			and not extra.is_empty() and extra not in lines,
			"Zusatz als eigene Seite neben der Herkunft für " + id)
		lines.append(extra)


func _read(title: String, pages: Dictionary, special := false) -> void:
	_special = special
	_title = title
	_pages = pages


func _inventory(root: Window, check: Callable) -> void:
	var trip := Journey.new(1873)
	var bag := trip.inventory
	var plain := Loot.make("dirk")
	var unique := Loot.make("dirk", "echo")
	var shroud := Loot.make("shroud", "lined", 6)
	bag.pickup(plain)
	bag.equip(plain)
	bag.pickup(shroud)
	bag.equip(shroud)
	bag.pickup(unique)
	for i in bag.free_cells():
		bag.pickup(Loot.make("tonic"))
	var before := Checkpoint.encode(trip)
	var panel := InventoryPanel.new()
	root.add_child(panel)
	panel.read_requested.connect(_read)
	panel.open(bag, unique)
	var origin := panel.get_node("Origin") as Button
	var available: float = panel._positions[origin].x - panel._detail_offset.x - 578.0
	var items: Array[Loot] = [unique, shroud, Loot.make("hatchet", "bloodcast")]
	for id in Loot.TEMPLATES:
		items.append(Loot.make(id))
	for item in items:
		var name := item.title
		var font := panel.item_font(item)
		check.call(font.get_font_name() == ("Mourntoll Nachtdorn" if item.rare else "Mourntoll Glockenguss"),
			"Schrift für " + name)
		var size := panel._title_size(name, font)
		var width: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		check.call(size >= 28 and width + 8.0 <= available, "Die Herkunft lässt den Namen der Ausrüstung frei · " + name)
	check.call(_pages.is_empty() and origin.visible and unique.title in origin.accessibility_name,
		"Die Fundvorschau öffnet die Lektüre nur auf Wunsch")
	_click(origin)
	check.call(_special and _title == unique.title and "Schützen" in _pages.get("Herkunft", "")
		and "Fischhütte" not in str(_pages), "Stollenecho verdrängt die Herkunft des Grabdolchs")
	_click(panel.get_node("Cell00"))
	_click(origin)
	check.call(origin.visible and _title == plain.title and not panel.get_node("Equip").visible,
		"Die Übersicht zeigt die Herkunft der getragenen Waffe")
	_click(panel.get_node("weapon"))
	_pages.clear()
	_click(origin)
	check.call(_title == plain.title and "Fischhütte" in _pages.get("Herkunft", "")
		and Checkpoint.encode(trip) == before, "Auch am Körper ist der gewöhnliche Dolch ohne Tausch lesbar")
	_click(panel.get_node("armor"))
	_click(origin)
	check.call(panel.get_node("Equip").disabled and "Schulter" in _pages.Herkunft
		and "Winterwolle" in _pages.get("Gefüttert", "") and Checkpoint.encode(trip) == before,
		"Bei vollem Beutel bleiben Naht und Futter der angelegten Rüstung lesbar")
	panel.close()
	for item: Loot in [unique, Loot.make("hatchet", "bloodcast")]:
		var armed := Journey.new(1873)
		armed.inventory.pickup(item)
		armed.inventory.equip(item)
		panel.open(armed.inventory)
		_click(origin)
		check.call(panel._detail_title() == item.title
			and _title == item.title and _title in origin.accessibility_name,
			"Übersicht, Vorlesetext und Herkunft nennen dieselbe angelegte Waffe · " + item.title)
		panel.close()
	var starter := Journey.new(1874)
	panel.open(starter.inventory)
	check.call(not origin.visible, "Die Startklinge hat keine Vorlage")
	panel.close()
	starter.choose_calling(Journey.Calling.SENTINEL)
	panel.open(starter.inventory)
	_key(root, KEY_TAB)
	_key(root, KEY_ENTER)
	check.call(origin.has_focus() and "Türpfosten" in _pages.Herkunft
		and starter.inventory.equipped.is_empty() and not panel.get_node("Equip").visible,
		"Die Grundwaffe der Eisenwacht lässt sich lesen und bleibt Teil der Klasse")
	panel.free()


func _shop(root: Window, check: Callable) -> void:
	var trip := Journey.new(1874)
	trip.returned = true
	trip.inventory.gold = 0
	trip.inventory.pickup(Loot.make("hatchet", "bloodcast"))
	trip.inventory.pickup(Loot.make("hatchet"))
	var before := Checkpoint.encode(trip)
	var shop := ShopPanel.new()
	root.add_child(shop)
	var speakers := []
	shop.conversation_requested.connect(func(merchant: int): speakers.append(merchant))
	shop.read_requested.connect(_read)
	shop.open(trip.inventory, Shop.SMITH, true)
	var origin := shop.get_node("Origin") as Button
	for name in ["Waffen und Rüstung", "Heil- und Manatränke", "Dein Rucksack", "Waffengriff ändern"]:
		var width: float = shop._heading.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		check.call(width + 8.0 <= shop._positions[origin].x - 578.0, "Platz für die Herkunft im Handel · " + name)
	_key(root, KEY_TAB)
	_key(root, KEY_ENTER)
	check.call(origin.has_focus() and "Fischhütte" in _pages.Herkunft,
		"Die Herkunft im Handel ist per Tab und Eingabe erreichbar")
	_key(root, KEY_TAB)
	_key(root, KEY_ENTER)
	_click(shop.get_node("Offer1"))
	_click(origin)
	check.call(shop.get_node("Trade").disabled and "Gießerhaus" in _pages.get("Herkunft", ""),
		"Auch ohne Gold ist die Herkunft des Handbeils lesbar")
	_click(shop.get_node("Sell"))
	check.call(not origin.visible, "Kein veralteter Hinweis nach dem Wechsel zur Verkaufsliste")
	_click(shop.get_node("Offer0"))
	_click(origin)
	check.call(_title == "Blutguss" and "Herzschlag" in _pages.get("Herkunft", "")
		and "Gießerhaus" not in str(_pages), "Beim Verkauf trägt Blutguss seine eigene Geschichte")
	_click(shop.get_node("Grips"))
	_click(shop.get_node("Offer0"))
	_click(shop.get_node("Grip_long"))
	_click(origin)
	check.call("Gießerhaus" in _pages.get("Herkunft", "") and shop.get_node("Trade").visible,
		"Der Griffwechsel bleibt in der Vorschau und zeigt die gewöhnliche Herkunft")
	shop.close()
	shop.open(trip.inventory, Shop.GROCER)
	_click(shop.get_node("Conversation"))
	check.call(not shop.get_node("Next").visible, "Alle vier Flaschen stehen auf einer Seite")
	_click(shop.get_node("Offer3"))
	_click(origin)
	check.call(_title == "Großer Manatrank" and speakers == [Shop.SMITH, Shop.GROCER]
		and Checkpoint.encode(trip) == before, "Gespräch und Auswahl ohne Kauf, Verkauf oder Griffwechsel")
	shop.free()


func _spells(root: Window, check: Callable) -> void:
	var trip := Journey.new(1873)
	var panel := SkillsPanel.new()
	root.add_child(panel)
	panel.read_requested.connect(_read)
	panel.open(trip.skills, trip)
	panel.open_book()
	var notes := panel.book.get_node("Notes") as Button
	_click(notes)
	check.call(_pages.keys() == ["Heilung", "Tor ins Dorf"], "Zu Beginn sieht man nur die Notizen zu Heilung und Tor")
	panel.close()
	panel.close()
	trip.returned = true
	trip.freed.assign(["fen", "frost"])
	for id in Spells.BOOKS:
		trip.skills.learn(id)
	trip.study("lure")
	trip.study("anchor")
	trip.choose_calling(Journey.Calling.SENTINEL)
	trip = Checkpoint.decode(Checkpoint.encode(trip))
	var before := Checkpoint.encode(trip)
	panel.open(trip.skills, trip)
	panel.open_book("anchor")
	_click(notes)
	check.call(_pages.size() == 8 and _pages.keys()[0] == "Reifanker"
		and "Absatz" in _pages["Reifanker"] and "Schornstein" in _pages["Feuerball"]
		and Checkpoint.encode(trip) == before,
		"Volle Leiste, Klassenwechsel und Laden bewahren das Buch und den Unterricht ohne Neubelegung")
	for title: String in Spells.NAMES.values():
		check.call(_pages.get(title, "").begins_with("„") and "“" in _pages[title],
			"Randnotiz zu " + title)
	panel.close()
	panel.close()
	trip.depart()
	panel.open(trip.skills, trip)
	panel.open_book()
	var actions := trip.inventory.actions.duplicate()
	for i in Spells.NAMES.size():
		_key(root, KEY_TAB)
	check.call(notes.has_focus(), "Unterwegs führt Tab über alle gelernten Zauber zu den Randnotizen")
	_key(root, KEY_ENTER)
	check.call(notes.has_focus() and _pages.size() == 8 and _pages.keys()[0] == "Feuerball"
		and trip.inventory.actions == actions, "Lesen mit der Tastatur ändert die Belegung unterwegs nicht")
	panel.free()


func _click(button: Button) -> void:
	var root := button.get_window()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = root.get_final_transform() * button.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _key(root: Window, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)
