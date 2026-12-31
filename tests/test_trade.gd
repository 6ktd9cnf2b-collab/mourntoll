extends RefCounted

const Fighter := preload("res://game/fighter.gd")
const Inventory := preload("res://game/inventory.gd")
const Loot := preload("res://game/loot.gd")
const Shop := preload("res://game/shop.gd")
const ShopPanel := preload("res://art/shop_panel.gd")
const InventoryPanel := preload("res://art/inventory_panel.gd")


class InventoryProbe extends InventoryPanel:
	var captions: Array[String] = []
	var overlaps_actions := false

	func _text(x: float, y: float, text: String, height: int, color: Color,
			font: Font = ThemeDB.fallback_font) -> void:
		captions.append(text)
		if text.begins_with("Entfällt ·") or text.begins_with("Neu ·"):
			overlaps_actions = overlaps_actions or y + 5 >= _positions[_equip].y
		super._text(x, y, text, height, color, font)


class ShopProbe extends ShopPanel:
	var captions: Array[String] = []

	func _text(x: float, y: float, text: String, height: int, color: Color,
			font: Font = ThemeDB.fallback_font) -> void:
		captions.append(text)
		super._text(x, y, text, height, color, font)


func run(check: Callable) -> void:
	_test_merchants(check)
	_test_grips(check)
	await _grip_controls(check)
	_test_limits(check)
	_test_consumption(check)
	_test_controls(check)
	await _test_weapon_preview(check)
	await _effect_preview(check)


func _effect_preview(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var pack := Inventory.new()
	var old := Loot.make("maul", "resolve")
	var gift := Loot.make("dirk", "echo")
	if not old or not gift:
		check.call(false, "Vorschau der Waffeneigenschaften")
		return
	pack.pickup(old)
	pack.equip(old)
	pack.pickup(gift)
	var shop := ShopProbe.new()
	tree.root.add_child(shop)
	shop.open(pack, Shop.SMITH)
	await tree.process_frame
	check.call(shop.captions.has("Entfällt · Bannschlag gibt 20 Kraft zurück")
		and shop.captions.has("14 Gold"), "Verlorene Wirkung und Preis beim Kauf")
	shop.captions.clear()
	_click(shop.get_node("Sell"))
	_click(shop.get_node("Offer0"))
	await tree.process_frame
	check.call(shop.captions.has("Klingenwurf springt 1× bis 3 m weiter")
		and shop.captions.has("%d Gold" % gift.resale), "Wirkung und Preis beim Verkauf")
	shop.free()
	var panel := InventoryProbe.new()
	tree.root.add_child(panel)
	for i in 23:
		pack.pickup(Loot.make("tonic"))
	var before := pack.bag.duplicate()
	panel.open(pack, gift)
	await tree.process_frame
	check.call(panel.captions.has("Neu · Klingenwurf springt 1× bis 3 m weiter")
		and panel.captions.has("Entfällt · Bannschlag gibt 20 Kraft zurück")
		and not panel.overlaps_actions and panel.get_node("Equip").disabled and not pack.equip(gift)
		and pack.bag == before and pack.equipped.weapon == old, "Blockierter Tausch zeigt Gewinn und Verlust")
	panel.free()


func _test_weapon_preview(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var pack := Inventory.new()
	var weapon := Loot.make("maul", "sharp", 3)
	pack.pickup(weapon)
	var equipped := pack.preview(weapon)
	var base := pack.copy()
	var inventory := InventoryProbe.new()
	tree.root.add_child(inventory)
	inventory.open(pack, weapon)
	await tree.process_frame
	await tree.process_frame
	check.call(inventory.captions.has("Beim Anlegen") and _compares(inventory.captions, base, equipped),
		"Vor dem Anlegen stehen Grundwerte und Werte des seltenen Hammers im Vergleich")
	inventory.captions.clear()
	_click(inventory.get_node("Equip"))
	await tree.process_frame
	check.call(inventory.captions.has("Beim Ablegen") and _compares(inventory.captions, equipped, base),
		"Beim Ablegen führt die Vorschau wieder zu den Grundwerten")
	inventory.free()

	var shop := ShopProbe.new()
	tree.root.add_child(shop)
	var gold := pack.gold
	shop.open(pack, Shop.SMITH)
	await tree.process_frame
	var offer := shop._selected
	var bought := pack.copy()
	bought.pickup(offer)
	var swapped := bought.preview(offer)
	check.call(shop.captions.has("Beim Anlegen") and _compares(shop.captions, equipped, swapped),
		"Der Schmied vergleicht den angebotenen Dolch mit dem angelegten Hammer")
	check.call(pack.gold == gold and pack.bag.is_empty() and pack.equipped.get(Loot.WEAPON) == weapon,
		"Der Vergleich beim Schmied lässt Rucksack, Münzen und Ausrüstung unverändert")
	_click(shop.get_node("Trade"))
	shop.free()
	inventory = InventoryProbe.new()
	tree.root.add_child(inventory)
	inventory.open(pack, offer)
	await tree.process_frame
	check.call(_compares(inventory.captions, equipped, swapped),
		"Nach dem Kauf zeigt das Inventar denselben Tausch wie der Schmied")
	for i in 23:
		pack.pickup(Loot.make("tonic"))
	inventory.captions.clear()
	inventory.open(pack, offer)
	await tree.process_frame
	check.call(inventory.get_node("Equip").disabled and _compares(inventory.captions, equipped, swapped)
		and inventory.captions.has("Im Rucksack fehlt Platz."), "Auch ein blockierter Tausch zeigt die Werte")
	inventory.free()


func _compares(captions: Array[String], before: Inventory, after: Inventory) -> bool:
	var rows := [
		["Schaden", str(before.damage()), str(after.damage())],
		["Reichweite", "%.2f m" % before.reach(), "%.2f m" % after.reach()],
		["Schlagabstand", "%.2f s" % before.attack_time(), "%.2f s" % after.attack_time()],
	]
	for row in rows:
		var start := captions.find(row[0])
		var expected := [row[0], row[1].replace(".", ","), row[2].replace(".", ",")]
		if start < 0 or captions.slice(start, start + 3) != expected:
			return false
	return true


func _test_merchants(check: Callable) -> void:
	for merchant in [Shop.SMITH, Shop.GROCER]:
		var shop := Shop.new(merchant)
		var pack := Inventory.new()
		var initial := pack.gold
		check.call(not shop.stock.is_empty(), "Die Auslage ist bestückt")
		for item in shop.stock.duplicate():
			check.call((item.slot == Loot.CONSUMABLE) == (merchant == Shop.GROCER),
				"%s liegt beim richtigen Händler" % item.title)
			pack.gold = initial
			check.call(shop.buy(pack, item) and pack.bag.has(item) and pack.gold == initial - item.price,
				"Kauf von %s" % item.title)
			var paid := pack.gold
			check.call(not shop.buy(pack, item) and pack.gold == paid and pack.bag.size() == 1,
				"Doppelklick kauft nur einmal")
			check.call(shop.sell(pack, item) and pack.bag.is_empty()
				and pack.gold == paid + item.resale and pack.gold < initial, "Verkauf mit Abschlag")
			var sold := pack.gold
			check.call(not shop.sell(pack, item) and pack.gold == sold, "Kein doppelter Erlös")
			check.call(pack.copy().gold == sold, "Münzen bleiben im nächsten Abstieg erhalten")


func _test_limits(check: Callable) -> void:
	var pack := Inventory.new()
	var shop := Shop.new(Shop.SMITH)
	var offer := shop.stock[0]
	pack.gold = offer.price - 1
	check.call(not shop.buy(pack, offer) and pack.gold == offer.price - 1 and pack.bag.is_empty(),
		"Zu wenig Münzen lässt beide Seiten unverändert")
	pack.gold += 1
	for i in 12:
		pack.pickup(Loot.make("bronze"))
	check.call(not shop.buy(pack, offer) and pack.gold == offer.price and pack.bag.size() == 12,
		"Keine Abbuchung bei voller Tasche")
	var blade: Loot = pack.bag.keys()[0]
	pack.gold = Inventory.MAX_GOLD
	check.call(not shop.sell(pack, blade) and pack.bag.has(blade) and pack.gold == Inventory.MAX_GOLD,
		"Kein Verlust bei voller Geldbörse")
	pack.gold = 0
	pack.equip(blade)
	check.call(not shop.sell(pack, blade) and pack.equipped.has(Loot.WEAPON),
		"Angelegte Ausrüstung ist vor Verkauf geschützt")


func _test_consumption(check: Callable) -> void:
	var pack := Inventory.new()
	var hero := Fighter.new(Fighter.HERO)
	var potion := Loot.make("tonic")
	pack.pickup(potion)
	check.call(not pack.equip(potion) and pack.bag.has(potion), "Heiltrank ist keine Ausrüstung")
	check.call(not pack.consume(potion, hero) and pack.bag.has(potion), "Kein Verbrauch bei voller Gesundheit")
	hero.hp = 0
	check.call(not pack.consume(potion, hero), "Kein Wiederbeleben im Inventar")
	hero.hp = hero.max_hp - 1
	check.call(pack.consume(potion, hero) and hero.hp == hero.max_hp and pack.bag.is_empty(),
		"Heilung bleibt am Maximum und verbraucht eine Portion")
	hero.hp = 1
	check.call(not pack.consume(potion, hero) and hero.hp == 1, "Ein Trank heilt nur einmal")


func _test_controls(check: Callable) -> void:
	var pack := Inventory.new()
	var tree: SceneTree = Engine.get_main_loop()
	var panel := ShopPanel.new()
	tree.root.add_child(panel)
	var initial := pack.gold
	var changes := []
	panel.changed.connect(func(): changes.append(true))
	panel.open(pack, Shop.GROCER)
	_click(panel.get_node("Offer0"))
	_click(panel.get_node("Close"))
	check.call(changes.is_empty() and not panel.visible and pack.gold == initial, "Abbruch ohne Kauf")
	panel.open(pack, Shop.GROCER)
	_click(panel.get_node("Offer0"))
	_click(panel.get_node("Trade"))
	_click(panel.get_node("Trade"))
	check.call(changes.size() == 1 and pack.bag.size() == 1, "Doppelklick meldet genau einen Kauf")
	_click(panel.get_node("Sell"))
	_click(panel.get_node("Offer0"))
	_click(panel.get_node("Trade"))
	check.call(changes.size() == 2 and pack.bag.is_empty(), "Verkauf über denselben Bildschirm")
	for i in 7:
		pack.pickup(Loot.make("tonic"))
	_click(panel.get_node("Sell"))
	_click(panel.get_node("Next"))
	_click(panel.get_node("Offer0"))
	_click(panel.get_node("Trade"))
	check.call(pack.bag.size() == 6 and not panel.get_node("Prev").visible,
		"Nach dem letzten Verkauf einer Seite bleibt die vorherige erreichbar")
	_click(panel.get_node("Buy"))
	pack.gold = 0
	_click(panel.get_node("Offer0"))
	check.call(panel.get_node("Trade").disabled, "Fehlende Münzen sperren die Bestätigung")
	panel.free()

	pack = Inventory.new()
	var inventory := InventoryPanel.new()
	tree.root.add_child(inventory)
	var hero := Fighter.new(Fighter.HERO)
	hero.hp = 1
	var tonic := Loot.make("tonic")
	pack.pickup(tonic)
	inventory.open(pack, tonic, hero, false)
	check.call(not inventory.get_node("Drop").visible, "Im Dorf bleibt Abwerfen verborgen")
	_click(inventory.get_node("Equip"))
	check.call(pack.bag.is_empty() and hero.hp == 1 + tonic.healing, "Inventarklick verwendet Heilmittel")
	var sequence := []
	inventory.changed.connect(func(): sequence.append("changed"))
	inventory.dropped.connect(func(_item): sequence.append("dropped"))
	pack.pickup(tonic)
	inventory.open(pack, tonic, hero)
	_click(inventory.get_node("Cell31"))
	_click(inventory.get_node("Drop"))
	check.call(sequence == ["changed", "dropped", "changed"],
		"Verschieben und vollständige Übergabe an den Boden melden den Zustand zum Speichern")
	inventory.free()


func _click(button: Button) -> void:
	var window := button.get_window()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = window.get_final_transform() * button.get_global_rect().get_center()
	event.pressed = true
	window.push_input(event)
	event.pressed = false
	window.push_input(event)


func _test_grips(check: Callable) -> void:
	var smith := Shop.new(Shop.SMITH)
	var pack := Inventory.new()
	var item := Loot.make("cleaver")
	pack.pickup(item)
	var twin := Loot.make("cleaver")
	pack.pickup(twin)
	check.call(not smith.adjust(pack, item, "long"), "Vor der ersten Heimkehr bleibt der Griff unverändert")
	smith = Shop.new(Shop.SMITH, true)
	check.call(not Shop.new(Shop.GROCER, true).adjust(pack, item, "long")
		and not smith.adjust(pack, smith.stock[0], "long") and not smith.adjust(pack, item, "invalid"),
		"Nur Raban bearbeitet vorhandene Waffen mit bekannten Griffen")
	var bought := smith.stock[0]
	check.call(smith.buy(pack, bought) and smith.adjust(pack, bought, "long")
		and smith.stock[0].grip == "base", "Auch der gekaufte Grabdolch ist einzeln einstellbar")
	for other in [Loot.make("dirk", "sharp", 3), Loot.make("pike"), Loot.make("tonic"), Loot.make("cap")]:
		check.call(pack.pickup(other) and not smith.adjust(pack, other, "long"),
			"Seltene Stücke, Zweihänder, Tränke und Rüstung bleiben unverändert")
	pack.gold = 0
	var cell := pack.bag[item]
	check.call(smith.adjust(pack, item, "long") and not smith.adjust(pack, item, "long")
		and is_equal_approx(item.reach(), 1.70) and is_equal_approx(item.attack_time(), 0.8825)
		and item.size == twin.size and item.damage == twin.damage and item.price == twin.price
		and twin.grip == "base" and pack.bag[item] == cell and pack.shortcuts[2] == item,
		"Ein langer Griff ändert nur Reichweite und Erholung des ersten Spalters")
	check.call(pack.equip(item) and not smith.adjust(pack, item, "short")
		and is_equal_approx(pack.strike().windup, 0.25) and pack.unequip(item),
		"Angelegte Waffen sind geschützt, das Ausholen bleibt gleich")
	check.call(smith.adjust(pack, item, "short") and is_equal_approx(item.reach(), 1.25)
		and is_equal_approx(item.attack_time(), 0.7175)
		and smith.adjust(pack, item, "base") and is_equal_approx(item.reach(), 1.45)
		and is_equal_approx(item.attack_time(), 0.80) and pack.gold == 0,
		"Kurzer Griff und Rücksetzung rechnen kostenlos von der Vorlage aus")
	check.call(smith.adjust(pack, item, "long") and smith.sell(pack, item)
		and pack.gold == twin.resale and not pack.shortcuts.has(2) and pack.shortcuts[3] == twin,
		"Beim Verkauf bleiben Preis und zweiter Spalter unverändert")


func _grip_controls(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var panel := ShopProbe.new()
	tree.root.add_child(panel)
	var pack := Inventory.new()
	for item in [Loot.make("tonic"), Loot.make("cleaver"), Loot.make("cleaver"), Loot.make("maul")]:
		pack.pickup(item)
	var changes := []
	panel.changed.connect(func(): changes.append(true))
	panel.open(pack, Shop.SMITH)
	check.call(panel.get_node("Grips").disabled, "Vor der ersten Heimkehr bleiben die Griffe gesperrt")
	panel.close()
	panel.open(pack, Shop.GROCER, true)
	check.call(not panel.get_node("Grips").visible, "Enna bietet keine Griffe an")
	panel.close()
	for confirm in [false, true]:
		panel.open(pack, Shop.SMITH, true)
		_click(panel.get_node("Grips"))
		_click(panel.get_node("Offer1"))
		_click(panel.get_node("Grip_long"))
		panel.captions.clear()
		await tree.process_frame
		await tree.process_frame
		check.call(not panel.get_node("Offer2").visible and panel.captions.has("1,45 m")
			and panel.captions.has("1,70 m") and panel.captions.has("0,8000 s")
			and panel.captions.has("0,8825 s") and pack.shortcuts[3].grip == "base",
			"Vorschau zeigt beide Wertepaare vor der Bestätigung und überspringt ungeeignete Stücke")
		if confirm:
			_click(panel.get_node("Trade"))
			_click(panel.get_node("Trade"))
			check.call(changes.size() == 1 and pack.shortcuts[2].grip == "base"
				and pack.shortcuts[3].grip == "long", "Doppelklick ändert genau den zweiten Spalter einmal")
		_click(panel.get_node("Close"))
		if not confirm:
			check.call(changes.is_empty() and pack.shortcuts[3].grip == "base", "Abbruch ohne Umbau")
	panel.free()
