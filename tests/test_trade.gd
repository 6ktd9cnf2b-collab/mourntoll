extends RefCounted

const Fighter := preload("res://game/fighter.gd")
const Inventory := preload("res://game/inventory.gd")
const Loot := preload("res://game/loot.gd")
const Shop := preload("res://game/shop.gd")
const ShopPanel := preload("res://art/shop_panel.gd")
const InventoryPanel := preload("res://art/inventory_panel.gd")


func run(check: Callable) -> void:
	_test_merchants(check)
	_test_limits(check)
	_test_consumption(check)
	_test_controls(check)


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
