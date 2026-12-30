extends RefCounted

const Loot := preload("res://game/loot.gd")
const WEAPON := "weapon"
const ARMOR := "armor"
const TEMPLATES := {
	"bronze": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 5},
	"greatsword": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 7},
	"mail": {"slot": ARMOR, "size": Vector2i(2, 2), "value": 24},
	"plate": {"slot": ARMOR, "size": Vector2i(2, 3), "value": 36},
}
const AFFIXES := {
	"sharp": {"slot": WEAPON, "min": 2, "max": 4},
	"lined": {"slot": ARMOR, "min": 6, "max": 12},
}
const NAMES := {
	"bronze": "Bronzeklinge", "greatsword": "Zweihänder",
	"mail": "Ringhemd", "plate": "Brustpanzer",
}

var id: String
var slot: String
var size: Vector2i
var title: String
var damage := 0
var life := 0
var bonus := 0
var rare: bool:
	get: return bonus > 0


static func make(template_id: String, affix := "", extra := 0) -> Loot:
	if not TEMPLATES.has(template_id):
		return null
	var base: Dictionary = TEMPLATES[template_id]
	if affix != "" or extra != 0:
		var rule: Dictionary = AFFIXES.get(affix, {})
		if rule.is_empty() or rule.slot != base.slot or extra < rule.min or extra > rule.max:
			return null
	var item := Loot.new()
	item.id = template_id
	item.title = NAMES[template_id]
	item.size = base.size
	item.slot = base.slot
	item.bonus = extra
	if item.slot == WEAPON:
		item.damage = base.value + extra
	else:
		item.life = base.value + extra
	return item


static func roll(seed_value: int, guaranteed_slot := "", table: Array = TEMPLATES.keys()) -> Loot:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if guaranteed_slot.is_empty() and rng.randi_range(0, 3) == 0:
		return null
	var options: Array[String] = []
	for key in table:
		if TEMPLATES.has(key) and (guaranteed_slot.is_empty() or TEMPLATES[key].slot == guaranteed_slot):
			options.append(key)
	if options.is_empty():
		return null
	var key := options[rng.randi_range(0, options.size() - 1)]
	if rng.randi_range(0, 3) != 0:
		return make(key)
	var affix := "sharp" if TEMPLATES[key].slot == WEAPON else "lined"
	var rule: Dictionary = AFFIXES[affix]
	return make(key, affix, rng.randi_range(rule.min, rule.max))
