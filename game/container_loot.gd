extends RefCounted

const Inventory = preload("res://game/inventory.gd")
const SLOTS := 16
const WALL_SLOTS := 6
const SALT_SLOTS := SLOTS + WALL_SLOTS
const VILLAGE_SLOTS := 4


static func roll(seed_value: int, slot: int, inventory: Inventory) -> Dictionary:
	# Die unteren sechs Bits trennen die Würfe der einzelnen Plätze im Raum.
	var rng := RandomNumberGenerator.new()
	rng.seed = (seed_value << 6) + slot
	var coins := rng.randi_range(0, 1) == 1
	var tonic := rng.randf() < 0.15
	var gold := rng.randi_range(1, 4) if coins else 0
	return {"gold": mini(gold, Inventory.MAX_GOLD - inventory.gold), "tonic": tonic}
