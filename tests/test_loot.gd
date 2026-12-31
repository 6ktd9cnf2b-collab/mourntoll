extends RefCounted

const Loot := preload("res://game/loot.gd")
const ItemIcon := preload("res://art/item_icon.gd")


func run(check: Callable) -> void:
	_test_catalog(check)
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
			and (item.mana > 0) == (item.id == "mana") and item.mana * item.healing == 0,
			"Wirkung passt zu %s" % key)
	check.call(ids.size() >= 30 and ids.size() <= 50, "Katalogumfang für die Demo")
	check.call(Loot.make("tonic", "sharp", 3) == null, "Heilmittel erhalten keine Waffenzusätze")
	check.call(Loot.make("bronze", "sharp", 3).affix == "sharp", "Zusatz behält seine ID")
