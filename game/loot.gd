extends RefCounted

const Loot := preload("res://game/loot.gd")
const Spells = preload("res://game/spells.gd")
const BOOK := "book"
const WEAPON := "weapon"
const ARMOR := "armor"
const CONSUMABLE := "consumable"
enum Move { SPIN, LUNGE, SWEEP, LEAP, THRUST }

# Feste Funde stehen außerhalb der Zufallstabelle. Je zwei Sagenwaffen pro Schicht.
const CROSSROADS := ["blacksword", "diamondaxe", "firewhip"]
const SAGAS := [
	"hrunting", "greenaxe", "carnwennan", "ruyi", "balmung",
	"harpe", "mjolnir", "gaebolg", "parashu", "kusanagi",
	"rostam", "trident", "durendal", "gram", "pelias",
	"trishula", "heracles", "gungnir", "vajra", "excalibur",
]
const HEIRLOOMS := CROSSROADS + SAGAS

# Die Reihenfolge ist Teil der reproduzierbaren Würfe in bestehenden Dungeons.
const TEMPLATES := {
	"bronze": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 5, "price": 28, "symbol": 0},
	"dirk": {"slot": WEAPON, "size": Vector2i(1, 1), "value": 3, "price": 14, "symbol": 1},
	"hatchet": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 4, "price": 20, "symbol": 3},
	"greataxe": {"slot": WEAPON, "size": Vector2i(2, 3), "value": 9, "price": 56, "symbol": 4},
	"cleaver": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 6, "price": 34, "symbol": 5},
	"mallet": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 5, "price": 26, "symbol": 6},
	"maul": {"slot": WEAPON, "size": Vector2i(2, 3), "value": 10, "price": 62, "symbol": 7},
	"greatsword": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 7, "price": 40, "symbol": 2},
	"mace": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 7, "price": 44, "symbol": 8},
	"pike": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 6, "price": 32, "symbol": 9},
	"fork": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 8, "price": 46, "symbol": 10},
	"halberd": {"slot": WEAPON, "size": Vector2i(1, 4), "value": 11, "price": 66, "symbol": 11},
	"jerkin": {"slot": ARMOR, "size": Vector2i(2, 2), "value": 18, "price": 26, "symbol": 12},
	"plate": {"slot": ARMOR, "size": Vector2i(2, 3), "value": 36, "price": 54, "symbol": 13},
	"mail": {"slot": ARMOR, "size": Vector2i(2, 2), "value": 24, "price": 36, "symbol": 14},
	"cap": {"slot": ARMOR, "size": Vector2i(1, 1), "value": 10, "price": 12, "symbol": 15},
	"helm": {"slot": ARMOR, "size": Vector2i(2, 1), "value": 16, "price": 24, "symbol": 16},
	"mask": {"slot": ARMOR, "size": Vector2i(1, 2), "value": 22, "price": 34, "symbol": 17},
	"buckler": {"slot": ARMOR, "size": Vector2i(1, 2), "value": 14, "price": 20, "symbol": 18},
	"kite": {"slot": ARMOR, "size": Vector2i(2, 2), "value": 28, "price": 44, "symbol": 19},
	"tower": {"slot": ARMOR, "size": Vector2i(2, 3), "value": 40, "price": 60, "symbol": 20},
	"shawl": {"slot": ARMOR, "size": Vector2i(1, 2), "value": 20, "price": 30, "symbol": 21},
	"cape": {"slot": ARMOR, "size": Vector2i(2, 2), "value": 26, "price": 40, "symbol": 22},
	"shroud": {"slot": ARMOR, "size": Vector2i(2, 3), "value": 32, "price": 48, "symbol": 23},
	"mana": {"slot": CONSUMABLE, "size": Vector2i.ONE, "value": 45, "price": 10, "symbol": 30},
	"tonic": {"slot": CONSUMABLE, "size": Vector2i(1, 1), "value": 24, "price": 8, "symbol": 24},
	"elixir": {"slot": CONSUMABLE, "size": Vector2i(1, 1), "value": 36, "price": 14, "symbol": 25},
	"nectar": {"slot": CONSUMABLE, "size": Vector2i(1, 1), "value": 60, "price": 26, "symbol": 26},
	"salve": {"slot": CONSUMABLE, "size": Vector2i(1, 1), "value": 12, "price": 4, "symbol": 27},
	"balm": {"slot": CONSUMABLE, "size": Vector2i(2, 1), "value": 44, "price": 16, "symbol": 28},
	"resin": {"slot": CONSUMABLE, "size": Vector2i(2, 1), "value": 72, "price": 28, "symbol": 29},
	"blacksword": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 6, "price": 44, "symbol": 40},
	"diamondaxe": {"slot": WEAPON, "size": Vector2i(2, 3), "value": 11, "price": 65, "symbol": 41},
	"firewhip": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 12, "price": 78, "symbol": 42},
	"hrunting": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 10, "price": 85, "symbol": 43},
	"greenaxe": {"slot": WEAPON, "size": Vector2i(2, 3), "value": 14, "price": 90, "symbol": 44},
	"carnwennan": {"slot": WEAPON, "size": Vector2i(1, 1), "value": 7, "price": 92, "symbol": 45},
	"ruyi": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 13, "price": 96, "symbol": 46},
	"balmung": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 16, "price": 100, "symbol": 47},
	"harpe": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 12, "price": 102, "symbol": 48},
	"mjolnir": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 15, "price": 108, "symbol": 49},
	"gaebolg": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 17, "price": 111, "symbol": 50},
	"parashu": {"slot": WEAPON, "size": Vector2i(2, 3), "value": 19, "price": 115, "symbol": 51},
	"kusanagi": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 14, "price": 119, "symbol": 52},
	"rostam": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 18, "price": 123, "symbol": 53},
	"trident": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 19, "price": 127, "symbol": 54},
	"durendal": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 17, "price": 130, "symbol": 55},
	"gram": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 22, "price": 134, "symbol": 56},
	"pelias": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 23, "price": 139, "symbol": 57},
	"trishula": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 24, "price": 144, "symbol": 58},
	"heracles": {"slot": WEAPON, "size": Vector2i(2, 3), "value": 29, "price": 150, "symbol": 59},
	"gungnir": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 26, "price": 154, "symbol": 60},
	"vajra": {"slot": WEAPON, "size": Vector2i(1, 2), "value": 23, "price": 159, "symbol": 61},
	"excalibur": {"slot": WEAPON, "size": Vector2i(1, 3), "value": 30, "price": 166, "symbol": 62},
}
# Reichweite in Metern, Ausholen und Erholung in Sekunden.
const STRIKES := {
	"bronze": {"reach": 1.65, "windup": 0.20, "recovery": 0.60, "impact": &"blade", "move": Move.SPIN},
	"dirk": {"reach": 1.20, "windup": 0.15, "recovery": 0.40, "impact": &"blade", "move": Move.LUNGE},
	"hatchet": {"reach": 1.35, "windup": 0.20, "recovery": 0.50, "impact": &"blade", "move": Move.SWEEP},
	"greataxe": {"reach": 1.90, "windup": 0.35, "recovery": 0.65, "impact": &"heavy", "move": Move.SWEEP},
	"cleaver": {"reach": 1.45, "windup": 0.25, "recovery": 0.55, "impact": &"blade", "move": Move.SWEEP},
	"mallet": {"reach": 1.40, "windup": 0.25, "recovery": 0.50, "impact": &"heavy", "move": Move.LEAP},
	"maul": {"reach": 1.85, "windup": 0.40, "recovery": 0.65, "impact": &"heavy", "move": Move.LEAP},
	"greatsword": {"reach": 2.00, "windup": 0.30, "recovery": 0.60, "impact": &"blade", "move": Move.SPIN, "circle": true},
	"mace": {"reach": 1.50, "windup": 0.25, "recovery": 0.60, "impact": &"heavy", "move": Move.LEAP},
	"pike": {"reach": 2.85, "windup": 0.30, "recovery": 0.65, "impact": &"thrust", "move": Move.THRUST},
	"fork": {"reach": 2.45, "windup": 0.30, "recovery": 0.60, "impact": &"thrust", "move": Move.THRUST},
	"halberd": {"reach": 2.35, "windup": 0.35, "recovery": 0.70, "impact": &"thrust", "move": Move.THRUST},
	"blacksword": {"reach": 1.71, "windup": 0.20, "recovery": 0.60, "impact": &"blade", "move": Move.SPIN},
	"diamondaxe": {"reach": 1.88, "windup": 0.35, "recovery": 0.60, "impact": &"heavy", "move": Move.SWEEP},
	"firewhip": {"reach": 2.50, "windup": 0.30, "recovery": 0.65, "impact": &"blade", "move": Move.SWEEP},
	"hrunting": {"reach": 1.66, "windup": 0.20, "recovery": 0.60, "impact": &"blade", "move": Move.SPIN},
	"greenaxe": {"reach": 1.92, "windup": 0.35, "recovery": 0.55, "impact": &"heavy", "move": Move.SWEEP},
	"carnwennan": {"reach": 1.16, "windup": 0.15, "recovery": 0.45, "impact": &"blade", "move": Move.LUNGE},
	"ruyi": {"reach": 2.36, "windup": 0.30, "recovery": 0.55, "impact": &"thrust", "move": Move.THRUST},
	"balmung": {"reach": 1.98, "windup": 0.30, "recovery": 0.60, "impact": &"blade", "move": Move.SPIN, "circle": true},
	"harpe": {"reach": 1.57, "windup": 0.20, "recovery": 0.55, "impact": &"blade", "move": Move.SPIN},
	"mjolnir": {"reach": 1.39, "windup": 0.25, "recovery": 0.55, "impact": &"heavy", "move": Move.LEAP},
	"gaebolg": {"reach": 2.58, "windup": 0.30, "recovery": 0.60, "impact": &"thrust", "move": Move.THRUST},
	"parashu": {"reach": 1.85, "windup": 0.35, "recovery": 0.55, "impact": &"heavy", "move": Move.SWEEP},
	"kusanagi": {"reach": 1.64, "windup": 0.20, "recovery": 0.55, "impact": &"blade", "move": Move.SPIN},
	"rostam": {"reach": 1.54, "windup": 0.25, "recovery": 0.55, "impact": &"heavy", "move": Move.LEAP},
	"trident": {"reach": 2.56, "windup": 0.30, "recovery": 0.55, "impact": &"thrust", "move": Move.THRUST},
	"durendal": {"reach": 1.72, "windup": 0.20, "recovery": 0.55, "impact": &"blade", "move": Move.SPIN},
	"gram": {"reach": 2.04, "windup": 0.30, "recovery": 0.60, "impact": &"blade", "move": Move.SPIN, "circle": true},
	"pelias": {"reach": 2.75, "windup": 0.30, "recovery": 0.60, "impact": &"thrust", "move": Move.THRUST},
	"trishula": {"reach": 2.48, "windup": 0.30, "recovery": 0.60, "impact": &"thrust", "move": Move.THRUST},
	"heracles": {"reach": 1.86, "windup": 0.40, "recovery": 0.60, "impact": &"heavy", "move": Move.LEAP},
	"gungnir": {"reach": 2.69, "windup": 0.30, "recovery": 0.60, "impact": &"thrust", "move": Move.THRUST},
	"vajra": {"reach": 1.40, "windup": 0.25, "recovery": 0.55, "impact": &"heavy", "move": Move.LEAP},
	"excalibur": {"reach": 2.02, "windup": 0.30, "recovery": 0.60, "impact": &"blade", "move": Move.SPIN, "circle": true},
}
const ONE_HANDED := [
	"bronze", "dirk", "hatchet", "cleaver", "mallet", "mace",
	"blacksword", "firewhip", "hrunting", "carnwennan", "harpe",
	"mjolnir", "kusanagi", "rostam", "durendal", "vajra",
]
const GRIPS := {
	"base": {"name": "Original", "reach": 0.0, "recovery": 1.0},
	"long": {"name": "Langer Griff", "reach": 0.25, "recovery": 1.15},
	"short": {"name": "Kurzer Griff", "reach": -0.20, "recovery": 0.85},
}
const AFFIXES := {
	"sharp": {"slot": WEAPON, "min": 2, "max": 4},
	"lined": {"slot": ARMOR, "min": 6, "max": 12},
}
# Pro Waffe genau ein Zusatz. Die Einzelstücke behalten das Profil ihrer Vorlage.
const TRAITS := {
	"resolve": {"name": "Standhaft", "skill": "banish", "amount": 20, "text": "Bannschlag gibt %d Kraft zurück"},
	"spring": {"name": "Mild", "skill": "mend", "amount": 15, "text": "Wundsegen heilt bis zu %d mehr"},
	"rune": {"name": "Runenritzung", "skill": "smash", "amount": 12, "text": "Wuchtstoß gibt %d Mana"},
	"verdict": {"name": "Unerbittlich", "skill": "judgment", "amount": 16, "text": "Urteil trifft für +%d Schaden"},
	"echo": {"name": "Stollenecho", "base": "dirk", "skill": "throw", "amount": 3,
		"text": "Klingenwurf springt 1× bis %d m weiter"},
	"bloodcast": {"name": "Blutguss", "base": "hatchet", "skill": "drain", "amount": 12,
		"text": "Entzug +%d Schaden und Heilung"},
}
const CHANCES := [
	{"resolve": 10, "spring": 10},
	{"resolve": 10, "spring": 10, "rune": 10, "echo": 5},
	{"resolve": 10, "spring": 10, "rune": 10, "echo": 5, "verdict": 10, "bloodcast": 5},
]
const NAMES := {
	"bronze": "Bronzeklinge", "dirk": "Grabdolch", "greatsword": "Zweihänder",
	"hatchet": "Handbeil", "greataxe": "Doppelaxt", "cleaver": "Spalter",
	"mallet": "Schlägel", "maul": "Glockenbrecher", "mace": "Streitkolben",
	"pike": "Eisenpike", "fork": "Gruftgabel", "halberd": "Hellebarde",
	"jerkin": "Lederwams", "mail": "Ringhemd", "plate": "Brustpanzer",
	"cap": "Eisenkappe", "helm": "Topfhelm", "mask": "Totenmaske",
	"buckler": "Faustschild", "kite": "Spitzschild", "tower": "Turmschild",
	"shawl": "Wolltuch", "cape": "Aschenmantel", "shroud": "Trauerflor",
	"mana": "Manatrank", "tonic": "Heiltrank", "elixir": "Wurzelelixier", "nectar": "Goldnektar",
	"salve": "Moossalbe", "balm": "Wundbalsam", "resin": "Mondharz",
	"blacksword": "Schwarzes Schwert", "diamondaxe": "Diamantaxt", "firewhip": "Feuerpeitsche",
	"hrunting": "Hrunting", "greenaxe": "Grüne Axt", "carnwennan": "Carnwennan",
	"ruyi": "Ruyi Jingu Bang", "balmung": "Balmung", "harpe": "Harpe",
	"mjolnir": "Mjölnir", "gaebolg": "Gáe Bolga", "parashu": "Parashu",
	"kusanagi": "Kusanagi", "rostam": "Rostams Keule", "trident": "Poseidons Dreizack",
	"durendal": "Durendal", "gram": "Gram", "pelias": "Achills Speer",
	"trishula": "Shivas Trishula", "heracles": "Herakles’ Keule", "gungnir": "Gungnir",
	"vajra": "Indras Vajra", "excalibur": "Excalibur",
}

var id: String
var slot: String
var size: Vector2i
var title: String
var symbol: int
var price: int
var resale: int:
	get: return floori(price * 0.5)
var affix: String
var grip := "base"
var damage := 0
var life := 0
var healing := 0
var mana := 0
var spell := ""
var bonus := 0
var rare: bool:
	get: return not affix.is_empty() or id in HEIRLOOMS


func effect() -> String:
	if affix not in TRAITS:
		return ""
	var rule: Dictionary = TRAITS[affix]
	return rule.text % rule.amount


func adjustable() -> bool:
	return slot == WEAPON and id in ONE_HANDED and not rare


func fit_grip(choice: String) -> bool:
	if not adjustable() or choice not in GRIPS or choice == grip:
		return false
	grip = choice
	return true


func description() -> String:
	return title if grip == "base" else title + " · " + GRIPS[grip].name


static func strike_for(weapon: String, choice: String) -> Dictionary:
	# Auch beim erneuten Umbau ist die unveränderte Vorlage der Ausgangspunkt.
	var strike: Dictionary = STRIKES[weapon]
	if choice == "base":
		return strike
	var result := strike.duplicate()
	result.reach += GRIPS[choice].reach
	result.recovery *= GRIPS[choice].recovery
	return result


func reach() -> float:
	return strike_for(id, grip).reach


func attack_time() -> float:
	var strike := strike_for(id, grip)
	return strike.windup + strike.recovery


static func make(template_id: String, affix := "", extra := 0) -> Loot:
	if template_id.begins_with("book_"):
		var id := template_id.trim_prefix("book_")
		if id not in Spells.BOOKS or affix != "" or extra != 0:
			return null
		var book := Loot.new()
		book.id = template_id
		book.spell = id
		book.slot = BOOK
		book.title = "Zauberbuch · " + Spells.NAMES[id]
		return book
	if not TEMPLATES.has(template_id):
		return null
	if template_id in HEIRLOOMS and (affix != "" or extra != 0):
		return null
	var base: Dictionary = TEMPLATES[template_id]
	if affix in TRAITS:
		if extra != 0 or base.slot != WEAPON or TRAITS[affix].get("base", template_id) != template_id:
			return null
	elif affix != "" or extra != 0:
		var rule: Dictionary = AFFIXES.get(affix, {})
		if rule.is_empty() or rule.slot != base.slot or extra < rule.min or extra > rule.max:
			return null
	var item := Loot.new()
	item.id = template_id
	item.title = NAMES[template_id]
	item.size = base.size
	item.slot = base.slot
	item.symbol = base.symbol
	item.price = base.price + extra * 2
	if affix in TRAITS:
		item.price += 12
		if TRAITS[affix].has("base"):
			item.title = TRAITS[affix].name
	item.affix = affix
	item.bonus = extra
	match item.slot:
		WEAPON: item.damage = base.value + extra
		ARMOR: item.life = base.value + extra
		CONSUMABLE:
			if template_id == "mana":
				item.mana = base.value
			else:
				item.healing = base.value
	return item


static func at_depth(seed_value: int, depth: int, guaranteed_slot := "") -> Loot:
	var item := roll(seed_value, guaranteed_slot)
	if not item or item.slot != WEAPON:
		return item
	# Eigene Teilfolge, damit sich Leerwürfe, Rüstungen und Heilmittel nicht verschieben.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 413731
	var ticket := rng.randi_range(0, 99)
	for id: String in CHANCES[depth]:
		ticket -= CHANCES[depth][id]
		if ticket < 0:
			return make(TRAITS[id].get("base", item.id), id)
	return item


static func roll(seed_value: int, guaranteed_slot := "", table: Array = TEMPLATES.keys()) -> Loot:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if guaranteed_slot.is_empty() and rng.randi_range(0, 3) == 0:
		return null
	var options: Array[String] = []
	for key in table:
		# Manatränke verkauft Enna. Bestehende Beutewürfe behalten ihre Reihenfolge.
		if key == "mana" or key in HEIRLOOMS:
			continue
		if TEMPLATES.has(key) and (guaranteed_slot.is_empty() or TEMPLATES[key].slot == guaranteed_slot):
			options.append(key)
	if options.is_empty():
		return null
	var key := options[rng.randi_range(0, options.size() - 1)]
	if TEMPLATES[key].slot == CONSUMABLE or rng.randi_range(0, 3) != 0:
		return make(key)
	var affix := "sharp" if TEMPLATES[key].slot == WEAPON else "lined"
	var rule: Dictionary = AFFIXES[affix]
	return make(key, affix, rng.randi_range(rule.min, rule.max))
