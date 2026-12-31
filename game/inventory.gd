extends RefCounted

const Calling = preload("res://game/calling.gd")
const Inventory := preload("res://game/inventory.gd")
const Loot := preload("res://game/loot.gd")
const Fighter := preload("res://game/fighter.gd")
const Skills = preload("res://game/skills.gd")
const GRID := Vector2i(6, 4)
const NO_SPACE := Vector2i(-1, -1)
const MAX_GOLD := 9999
const BASE_KEY := 1
const GEAR_KEYS := [2, 3, 4]
const TONIC_KEY := 5
const MANA_KEY := 6

var bag: Dictionary[Loot, Vector2i] = {}
var equipped: Dictionary[String, Loot] = {}
var shortcuts: Dictionary[int, Loot] = {}
var gold := 30
var calling := Calling.PILGRIM


func copy() -> Inventory:
	# Die Vorschau kopiert nur die Belegung und verändert kein einzelnes Stück.
	var other := Inventory.new()
	other.bag = bag.duplicate()
	other.equipped = equipped.duplicate()
	other.shortcuts = shortcuts.duplicate()
	other.gold = gold
	other.calling = calling
	return other


func preview(item: Loot) -> Inventory:
	# Die Vorschau verwendet dieselben Platz- und Tauschregeln wie das Anlegen.
	var result := copy()
	var fits := result.equip(item) if bag.has(item) else result.unequip(item)
	return result if fits else null


func free_cells() -> int:
	var free := GRID.x * GRID.y
	for item in bag:
		free -= item.size.x * item.size.y
	return free


func pickup(item: Loot, auto_assign := true) -> bool:
	if not item or item.slot == Loot.BOOK or bag.has(item) or equipped.get(item.slot) == item:
		return false
	var cell := _space(item)
	if cell == NO_SPACE:
		return false
	bag[item] = cell
	if auto_assign:
		fill_quick(item)
	return true


func fill_quick(item: Loot) -> void:
	if item.slot != Loot.CONSUMABLE and quick_key(item) == 0:
		for key in GEAR_KEYS:
			if not shortcuts.has(key):
				assign_quick(key, item)
				return


func quick_key(item: Loot) -> int:
	var key: Variant = shortcuts.find_key(item)
	return key if key != null else 0


func assign_quick(key: int, item: Loot) -> bool:
	if key not in GEAR_KEYS or not item or item.slot == Loot.CONSUMABLE:
		return false
	if not bag.has(item) and equipped.get(item.slot) != item:
		return false
	var previous := quick_key(item)
	if previous:
		if shortcuts.has(key):
			shortcuts[previous] = shortcuts[key]
		else:
			shortcuts.erase(previous)
	shortcuts[key] = item
	return true


func tonics(id := "tonic") -> Array[Loot]:
	var result: Array[Loot] = []
	for item in bag:
		if item.id == id:
			result.append(item)
	return result


func move_item(item: Loot, cell: Vector2i) -> bool:
	if not bag.has(item) or not _fits(item, cell, item):
		return false
	bag[item] = cell
	return true


func equip(item: Loot, slot := "") -> bool:
	if not bag.has(item) or item.slot == Loot.CONSUMABLE or (slot != "" and item.slot != slot):
		return false
	var old: Loot = equipped.get(item.slot)
	if old:
		# Erst beide Plätze prüfen, dann den Tausch in einem Schritt ausführen.
		var cell := _space(old, item)
		if cell == NO_SPACE:
			return false
		bag[old] = cell
	bag.erase(item)
	equipped[item.slot] = item
	return true


func unequip(item: Loot) -> bool:
	if not item or equipped.get(item.slot) != item:
		return false
	var cell := _space(item)
	if cell == NO_SPACE:
		return false
	equipped.erase(item.slot)
	bag[item] = cell
	return true


func drop(item: Loot) -> bool:
	if not bag.erase(item):
		if not item or equipped.get(item.slot) != item:
			return false
		equipped.erase(item.slot)
	shortcuts.erase(quick_key(item))
	return true


func consume(item: Loot, hero: Fighter, skills: Skills = null) -> bool:
	if not hero or hero.hp <= 0 or not bag.has(item) or item.slot != Loot.CONSUMABLE:
		return false
	if item.mana > 0:
		if not skills or skills.mana >= Skills.MAX_MANA:
			return false
		skills.restore_mana(item.mana)
	else:
		if hero.hp >= hero.max_hp:
			return false
		hero.hp = mini(hero.hp + item.healing, hero.max_hp)
	bag.erase(item)
	return true


func damage() -> int:
	var weapon: Loot = equipped.get(Loot.WEAPON)
	return Calling.PROFILES[calling].damage + (weapon.damage if weapon else 0)


func weapon_id() -> String:
	var weapon: Loot = equipped.get(Loot.WEAPON)
	return weapon.id if weapon else Calling.PROFILES[calling].weapon


func weapon_grip() -> String:
	var weapon: Loot = equipped.get(Loot.WEAPON)
	return weapon.grip if weapon else "base"


func strike() -> Dictionary:
	var weapon: Loot = equipped.get(Loot.WEAPON)
	if weapon:
		return Loot.strike_for(weapon.id, weapon.grip)
	return Loot.STRIKES.get(weapon_id(), Fighter.HERO)


func reach() -> float:
	return strike().reach


func attack_time() -> float:
	var attack := strike()
	return attack.windup + attack.recovery


func max_hp() -> int:
	var armor: Loot = equipped.get(Loot.ARMOR)
	return Calling.PROFILES[calling].life + (armor.life if armor else 0)


func apply_to(hero: Fighter) -> void:
	var weapon: Loot = equipped.get(Loot.WEAPON)
	if hero.weapon != weapon:
		hero.reset_chain()
		hero.weapon = weapon
	hero.weapon_affix = weapon.affix if weapon else ""
	hero.set_attack(damage(), strike())
	hero.pace = Calling.PROFILES[calling].pace
	hero.max_hp = max_hp()
	hero.hp = mini(hero.hp, hero.max_hp)


func _space(item: Loot, outgoing: Loot = null) -> Vector2i:
	for y in GRID.y:
		for x in GRID.x:
			var cell := Vector2i(x, y)
			if _fits(item, cell, outgoing):
				return cell
	return NO_SPACE


func _fits(item: Loot, cell: Vector2i, outgoing: Loot) -> bool:
	var rect := Rect2i(cell, item.size)
	if not Rect2i(Vector2i.ZERO, GRID).encloses(rect):
		return false
	for other in bag:
		if other != outgoing and rect.intersects(Rect2i(bag[other], other.size)):
			return false
	return true
