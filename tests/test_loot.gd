extends RefCounted

const Loot := preload("res://game/loot.gd")
const ItemIcon := preload("res://art/item_icon.gd")
const Inventory := preload("res://game/inventory.gd")
const Skills := preload("res://game/skills.gd")
const Encounter := preload("res://game/encounter.gd")


func run(check: Callable) -> void:
	_test_catalog(check)
	_artwork(check)
	_effects(check)
	_echo(check)
	_combinations(check)
	check.call(Loot.roll(5, "", []) == null, "Eine leere Beutetabelle liefert keinen Fund")
	check.call(Loot.roll(7, Loot.WEAPON, ["mail"]) == null, "Keine Waffe in reiner Rüstungstabelle")
	check.call(Loot.make("bronze", "lined", 6) == null, "Kein Rüstungszusatz auf Waffen")
	check.call(Loot.make("mail", "sharp", 3) == null, "Keine Schneide auf Rüstung")
	check.call(Loot.make("bronze", "sharp", 1) == null and Loot.make("mail", "lined", 13) == null,
		"Werte außerhalb der Grenzen sind ungültig")
	var blade := Loot.make("bronze")
	var mail := Loot.make("mail")
	check.call(Loot.make("bronze", "sharp", 2).damage == blade.damage + 2
		and Loot.make("bronze", "sharp", 4).damage == blade.damage + 4, "Schadensgrenzen")
	check.call(Loot.make("mail", "lined", 6).life == mail.life + 6
		and Loot.make("mail", "lined", 12).life == mail.life + 12, "Lebensgrenzen")

	var counts := {"leer": 0, "selten": 0, "gewöhnlich": 0}
	var same := true
	var guaranteed := true
	for seed_value in 100:
		var weapon := Loot.roll(seed_value, Loot.WEAPON)
		var armor := Loot.roll(seed_value, Loot.ARMOR)
		guaranteed = guaranteed and weapon.slot == Loot.WEAPON and weapon.damage > 0
		guaranteed = guaranteed and armor.slot == Loot.ARMOR and armor.life > 0
		var a := Loot.roll(seed_value)
		var b := Loot.roll(seed_value)
		if not a:
			counts.leer += 1
			same = same and not b
			continue
		counts["selten" if a.rare else "gewöhnlich"] += 1
		same = same and a != b and a.id == b.id and a.damage == b.damage and a.life == b.life
	check.call(guaranteed, "Garantierte Funde verbessern den Angriff oder das maximale Leben")
	check.call(same, "Derselbe Seed reproduziert Werte und Vorlage in einer neuen Instanz")
	check.call(not counts.values().has(0), "Leerwürfe und beide Seltenheiten kommen vor")


func _test_catalog(check: Callable) -> void:
	var ids := {}
	var symbols := {}
	for key in Loot.TEMPLATES:
		var item := Loot.make(key)
		check.call(not ids.has(item.id) and item.id == key and not item.title.is_empty(),
			"Stabile eindeutige Vorlage %s" % key)
		ids[item.id] = true
		check.call(ItemIcon.has_symbol(item.symbol) and not symbols.has(item.symbol),
			"Eigenes Symbol für %s" % key)
		symbols[item.symbol] = true
		check.call(item.price > item.resale and item.resale > 0 and item.size.x in range(1, 7)
			and item.size.y in range(1, 5), "Gültiger Preis und Platzbedarf für %s" % key)
		check.call((item.damage > 0) == (item.slot == Loot.WEAPON)
			and (item.life > 0) == (item.slot == Loot.ARMOR)
			and (item.healing > 0 or item.mana > 0) == (item.slot == Loot.CONSUMABLE)
			and (item.mana > 0) == (item.id in ["mana", "mana_large"]) and item.mana * item.healing == 0,
			"Wirkung passt zu %s" % key)
	check.call(ids.size() == 51, "35 Waffen, zwölf Rüstungen und vier Tränke")
	check.call(Loot.make("tonic", "sharp", 3) == null, "Heilmittel erhalten keine Waffenzusätze")
	check.call(Loot.make("bronze", "sharp", 3).affix == "sharp", "Zusatz behält seine ID")


func _artwork(check: Callable) -> void:
	var ids := [""] + Loot.TEMPLATES.keys()
	for spell in Loot.Spells.BOOKS:
		ids.append("book_" + spell)
	var regions := {}
	for id in ids:
		check.call(id in ItemIcon.PIECES, "Eigenes Detailbild für " + id)
		if id not in ItemIcon.PIECES:
			continue
		var sheet: Texture2D = ItemIcon.PIECES[id][0]
		var box: Rect2 = ItemIcon.PIECES[id][1]
		check.call(Rect2(Vector2.ZERO, sheet.get_size()).encloses(box) and box.size.x > 0
			and maxf(box.size.x, box.size.y) >= 320, "Vollständiger Bildausschnitt für " + id)
		if sheet not in regions:
			regions[sheet] = []
		for other: Rect2 in regions[sheet]:
			check.call(not box.intersects(other), "Getrennter Bildausschnitt für " + id)
		regions[sheet].append(box)


func _effects(check: Callable) -> void:
	var pack := Inventory.new()
	for item in [Loot.make("maul"), Loot.make("dirk", "resolve"), Loot.make("hatchet", "bloodcast")]:
		if not item:
			check.call(false, "Dolch und Beil besitzen taktische Varianten")
			continue
		pack.pickup(item)
		pack.equip(item)
		var game := Encounter.new()
		pack.apply_to(game.hero)
		game.warden_pos = game.hero_pos + Vector2.RIGHT
		var skills := Skills.new()
		skills.gain(500)
		skills.select("banish")
		skills.energy = 75
		check.call(not skills.use(game).is_empty() and skills.energy == 75,
			"Ein zu früher Bannschlag gibt keine Kraft")
		game.warden.begin_attack()
		var refund := 20 if item.affix == "resolve" else 0
		check.call(skills.use(game).is_empty() and skills.energy == 45 + refund,
			"Nur mit dem schwachen Dolch reicht die Kraft nach dem Bannschlag für Urteil")
		skills.reset()
		skills.select("drain")
		game.hero.hp = 40
		var drain := 33 if item.affix == "bloodcast" else 21
		check.call(skills.use(game).is_empty() and game.hero.hp == 40 + drain
			and game.warden.hp == 86 - drain, "Nur Blutguss verstärkt Schaden und Heilung des Entzugs")
		pack.unequip(item)
		pack.apply_to(game.hero)
		game.hero.hp = 40
		skills.reset()
		check.call(skills.use(game).is_empty() and game.hero.hp == 61,
			"Nach dem Ablegen wirkt der gewöhnliche Entzug")
	for pair in [["spring", "mend"], ["rune", "smash"], ["verdict", "judgment"]]:
		var item := Loot.make("pike", pair[0])
		if not item:
			check.call(false, "Eigenschaft " + pair[0])
			continue
		var game := Encounter.new()
		var skills := Skills.new()
		pack.pickup(item)
		pack.equip(item)
		pack.apply_to(game.hero)
		skills.gain(500)
		skills.select(pair[1])
		game.hero.hp = 40
		skills.mana = 30
		game.warden_pos = game.hero_pos + Vector2.RIGHT
		game.warden.begin_attack()
		game.warden.interrupt()
		check.call(item.rare and not item.adjustable() and skills.use(game).is_empty(),
			"Seltene Waffe mit unveränderlichem Griff")
		match pair[0]:
			"spring": check.call(game.hero.hp == 95, "Wundsegen heilt zusätzlich 15 Leben")
			"rune": check.call(skills.mana == 42, "Wuchtstoß gibt einmal 12 Mana")
			"verdict": check.call(game.warden.hp == 38, "Urteil trifft für 62 Schaden")


func _combinations(check: Callable) -> void:
	for id: String in ["counter", "harvest"]:
		var counter := id == "counter"
		var skills := Skills.new()
		skills.gain(500)
		skills.specialization = id
		skills.select("judgment" if counter else "drain")
		skills.select("banish" if counter else "throw", true)
		var game := Encounter.new()
		game.warden_pos = game.hero_pos + Vector2.RIGHT
		game.warden.begin_attack()
		var pack := Inventory.new()
		var item := Loot.make("dirk", "resolve") if counter else Loot.make("hatchet", "bloodcast")
		pack.pickup(item)
		pack.equip(item)
		pack.apply_to(game.hero)
		skills.energy = 75 if counter else 90
		game.hero.hp = 40
		check.call(skills.use(game, true).is_empty() and skills.use(game).is_empty()
			and skills.energy == 0 and not skills.marked and skills.cooldown == Skills.WAIT,
			"Beide Plätze wirken einmal zusammen, danach gelten Kosten und Wartezeit")
		if counter:
			check.call(game.warden.hp == 40, "Standhaft ermöglicht Urteil nach dem Bannschlag auf W")
		else:
			check.call(game.warden.hp == 33 and game.hero.hp == 87,
				"Blutguss und Blutzeichen verstärken Entzug auf Q gemeinsam")


func _echo(check: Callable) -> void:
	var pack := Inventory.new()
	var item := Loot.make("dirk", "echo")
	if not item:
		check.call(false, "Stollenecho ist ein benannter Dolch")
		return
	pack.pickup(item)
	pack.equip(item)
	var game := Encounter.new()
	pack.apply_to(game.hero)
	var skills := Skills.new()
	skills.gain(500)
	skills.select("throw")
	game.hero_pos = Vector2(-4, 3)
	game.setup(["warden", "warden", "warden"], game.hero_pos,
		[Vector2(0, 3), Vector2(0, 1), Vector2(0, 4)], true)
	check.call(skills.use(game).is_empty() and game.hits == [0, 2]
		and game.enemies[2].fighter.hp == 80, "Genau ein Sprung zum nächsten freien Ziel")
	skills.reset()
	game.hero_pos = Vector2(-2, 1)
	game.warden_pos = Vector2(2, 1)
	game.enemies[1].pos = Vector2(2, 2)
	game.enemies[2].pos = Vector2(4, 2.5)
	check.call(skills.use(game).is_empty() and game.hits == [0, 1],
		"Ein zweites Ziel überspringt keine Wand und löst keine Kette aus")
	skills.reset()
	game.enemies[1].pos = Vector2(1, 1)
	check.call(skills.use(game).is_empty() and game.hits == [0, 1],
		"Der Reihentreffer zählt einmal, der verdeckte Gegner bleibt verschont")
