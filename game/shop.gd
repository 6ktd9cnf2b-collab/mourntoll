extends RefCounted

const Inventory := preload("res://game/inventory.gd")
const Loot := preload("res://game/loot.gd")

enum { SMITH, GROCER }

const STOCK := [
	["dirk", "hatchet", "bronze", "cap", "buckler", "jerkin"],
	["tonic", "mana", "salve", "elixir", "balm", "nectar", "resin"],
]

var stock: Array[Loot] = []
var grips_unlocked: bool


func _init(merchant: int, returned := false, completed := false, layers := 0) -> void:
	grips_unlocked = merchant == SMITH and returned
	for key in STOCK[merchant]:
		stock.append(Loot.make(key))
	# Frühere Schichten sind nach der Heimkehr nicht mehr zugänglich.
	if merchant == SMITH and completed:
		for key in Loot.CROSSROADS + Loot.SAGAS.slice(0, 2 * layers):
			stock.append(Loot.make(key))


func buy(pack: Inventory, item: Loot) -> bool:
	var index := stock.find(item)
	if index < 0 or pack.gold < item.price or not pack.pickup(item):
		return false
	pack.gold -= item.price
	# Die alte Auswahl darf auch bei Doppelklick nur einmal abgerechnet werden.
	stock[index] = Loot.make(item.id)
	return true


func sell(pack: Inventory, item: Loot) -> bool:
	if not pack.bag.has(item) or pack.gold + item.resale > Inventory.MAX_GOLD:
		return false
	pack.drop(item)
	pack.gold += item.resale
	return true


func adjust(pack: Inventory, item: Loot, choice: String) -> bool:
	return grips_unlocked and item != null and pack.bag.has(item) and item.fit_grip(choice)
