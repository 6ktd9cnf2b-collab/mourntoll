extends RefCounted

const Loot := preload("res://game/loot.gd")
const RECOVER := "recover"
const DEFEND := "defend"
const GOLD := 24
const BASE_CHANCE := 35
const RISK_CHANCE := 70

var id: String
var risk: bool
var done := false


func _init(kind: String, harder: bool) -> void:
	id = kind
	risk = harder


static func valid(kind: String, harder: bool) -> bool:
	return kind == DEFEND or (kind == RECOVER and not harder)


static func reward(kind: String) -> Loot:
	match kind:
		RECOVER: return Loot.make("hatchet", "bloodcast")
		DEFEND: return Loot.make("dirk", "echo")
	return null


func prize(seed_value: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 43 + (173 if id == RECOVER else 197)
	return rng.randi_range(0, 99) < (RISK_CHANCE if risk else BASE_CHANCE)


func hint() -> String:
	if done:
		return "Auftrag erfüllt · Zurück ins Dorf"
	if id == RECOVER:
		return "Gussform · Umweg in der Gießerei"
	return "Drei Wellen am Glockentor" + (" · Risiko" if risk else "")
