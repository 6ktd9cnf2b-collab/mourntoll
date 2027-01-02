extends RefCounted

const Checkpoint = preload("res://game/checkpoint.gd")
const Fighter = preload("res://game/fighter.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Shop = preload("res://game/shop.gd")
const QuickSlot = preload("res://art/quick_slot.gd")
const IDS := ["tonic", "mana", "tonic_large", "mana_large"]


func run(check: Callable) -> void:
	var offered := Shop.new(Shop.GROCER).stock.map(func(item): return item.id)
	check.call(offered == IDS, "Enna verkauft die vier Tränke, zuerst die beiden kleinen")
	for old in ["salve", "elixir", "nectar", "balm", "resin"]:
		check.call(not Loot.make(old), "Nur die Migration kennt " + old)
	_legacy(check)
	_old_drops(check)
	if offered != IDS:
		return
	_portions(check)
	_gather(check)


func _portions(check: Callable) -> void:
	var trip := Journey.new(42)
	var pack := trip.inventory
	for i in IDS.size():
		var item := Loot.make(IDS[i])
		check.call(item.size == Vector2i.ONE and pack.pickup(item) and pack.assign_quick(5 + i, item),
			"Jede Flasche belegt ein Feld und einen eigenen Platz")
	var loaded := Checkpoint.decode(Checkpoint.encode(trip))
	check.call(loaded and loaded.inventory.actions == pack.actions, "Alle vier Belegungen bleiben erhalten")
	if not loaded:
		return
	var hero := Fighter.new(Fighter.HERO)
	for i in IDS.size():
		var item := loaded.inventory.tonics(IDS[i])[0]
		var amount: int = [24, 45, 72, 90][i]
		var mana := i % 2 == 1
		var slot := QuickSlot.new(5 + i)
		slot.refresh(loaded, 0)
		var effect := "%d Mana" % amount if mana else "%d Leben" % amount
		check.call(effect in slot.accessibility_name and item.title in slot.accessibility_name,
			"Schnellplatz nennt Größe, Vorrat und Wirkung von " + item.title)
		slot.free()
		loaded.skills.mana = 100
		hero.hp = hero.max_hp
		check.call(not loaded.inventory.consume(item, hero, loaded.skills), "Bei vollem Vorrat bleibt " + item.title)
		loaded.skills.mana = 1
		hero.hp = 1
		check.call(loaded.inventory.consume(item, hero, loaded.skills)
			and loaded.skills.mana == (1 + amount if mana else 1)
			and hero.hp == (1 if mana else 1 + amount)
			and loaded.inventory.bag.size() == 3 - i, "Genau eine passende Portion von " + item.title)


func _legacy(check: Callable) -> void:
	var trip := Journey.new(42)
	trip.depart()
	var data := Checkpoint.encode(trip)
	data.version = 25
	data.quick_bar = ["base", "salve", "elixir", "portal", "tonic", "mana", "resin", "balm", "", ""]
	var names := ["salve", "tonic", "elixir", "nectar", "balm", "resin"]
	for i in names.size():
		data.items.append({"id": names[i], "place": "bag", "x": i if i < 5 else 0,
			"y": 0 if i < 5 else 1, "affix": "", "bonus": 0})
	var row: Dictionary = data.items.back().duplicate()
	row.place = "entry"
	row.x = -4
	row.y = -2
	data.level.floors[0].ground.append(row)
	var before := data.duplicate(true)
	var restored := Checkpoint.decode(data)
	check.call(restored and restored.inventory.tonics().size() == 2
		and restored.inventory.tonics("tonic_large").size() == 4
		and restored.inventory.actions == ["base", "", "tonic_large", "portal", "tonic", "mana", "", "", "", ""]
		and restored.run.ground().keys().any(func(item): return item.id == "tonic_large")
		and data == before, "Alte Vorräte, Bodenfunde und zusammenfallende Tasten ohne Datenverlust laden")
	if restored:
		var upgraded := Checkpoint.encode(restored)
		check.call(upgraded.version == Checkpoint.VERSION and Checkpoint.decode(upgraded) != null,
			"Die Migration lässt sich im neuen Format erneut laden")
	data.version = 26
	check.call(not Checkpoint.decode(data), "Alte IDs sind im neuen Format ungültig")
	data.version = 25
	data.quick_bar[6] = "elixir"
	check.call(not Checkpoint.decode(data), "Doppelte alte Belegungen bleiben ungültig")


func _old_drops(check: Callable) -> void:
	for shaft in [true, false]:
		var trip := Journey.new(42)
		if shaft:
			trip.returned = true
			trip.completed = true
			trip.enter_shaft()
		else:
			trip.enter_arena(2, true)
		trip.run.ground()[Loot.make("tonic_large")] = trip.run.game.hero_pos
		var data := Checkpoint.encode(trip)
		data.version = 25
		var drops: Array = data.shaft.floors[0].ground if shaft else data.arena.ground
		drops.back().id = "balm"
		var loaded := Checkpoint.decode(data)
		check.call(loaded and loaded.run.ground().keys().any(func(item): return item.id == "tonic_large"),
			"Altes Heilmittel am Boden übernehmen · " + ("Schacht" if shaft else "Arena"))


func _gather(check: Callable) -> void:
	var trip := Journey.new(1873)
	trip.depart()
	var run := trip.run
	var at := run.game.hero_pos
	for i in IDS.size():
		run.ground()[Loot.make(IDS[i])] = at + Vector2.RIGHT * (0.5 + 0.5 * i)
	run.move_to(at + Vector2.RIGHT * 3)
	run.advance(1.0)
	check.call(trip.inventory.bag.size() == 4 and run.ground().is_empty(),
		"Die Sammelhilfe nimmt beide Größen beider Sorten mit")
