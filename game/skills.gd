extends RefCounted

signal leveled(level: int, explanation: String)

const Skills = preload("res://game/skills.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const XP_STEP := 100
const MAX_XP := 500
const MAX_ENERGY := 100
const REGEN := 8
const WAIT := 3
const ACTIONS := {
	"smash": {"level": 1, "cost": 35, "reach": 2.2, "power": 28},
	"banish": {"level": 2, "cost": 30, "reach": 3.2, "power": 14},
	"mend": {"level": 3, "cost": 55, "reach": 0.0, "power": 40},
	"throw": {"level": 4, "cost": 35, "reach": 5.2, "power": 20},
	"drain": {"level": 5, "cost": 55, "reach": 1.8, "power": 21},
	"judgment": {"level": 6, "cost": 65, "reach": 2.4, "power": 46},
}
const NAMES := {
	"smash": "Wuchtstoß", "banish": "Bannschlag", "mend": "Wundsegen",
	"throw": "Klingenwurf", "drain": "Entzug", "judgment": "Urteil",
}
const EFFECTS := {
	"smash": "Verursacht sofort %d Schaden im Nahkampf.",
	"banish": "Bricht das Ausholen des Hüters ab und verursacht %d Schaden.",
	"mend": "Stellt bis zu %d Leben wieder her.",
	"throw": "Verursacht %d Schaden aus der Ferne.",
	"drain": "Entzieht dem Hüter bis zu %d Leben und heilt dich um diesen Wert.",
	"judgment": "Trifft den Hüter nur während seiner Erholung für %d Schaden.",
}

var xp := 0
var active := "smash"
var energy := float(MAX_ENERGY)
var cooldown := 0.0


func copy() -> Skills:
	var other := Skills.new()
	other.xp = xp
	other.active = active
	other.energy = energy
	other.cooldown = cooldown
	return other


func level() -> int:
	return 1 + floori(float(xp) / XP_STEP)


func gain(amount: int) -> String:
	var before := xp
	xp += clampi(amount, 0, MAX_XP - xp)
	var messages := PackedStringArray()
	for id: String in ACTIONS:
		var rank: int = ACTIONS[id].level
		var threshold := (rank - 1) * XP_STEP
		if before < threshold and threshold <= xp:
			var text := "Stufe %d · %s – %s" % [rank, NAMES[id], effect(id)]
			messages.append(text)
			leveled.emit(rank, text)
	return " ".join(messages)


static func valid_selection(points: int, id: String) -> bool:
	return (points >= 0 and points <= MAX_XP and ACTIONS.has(id)
		and points >= (ACTIONS[id].level - 1) * XP_STEP)


func select(id: String) -> bool:
	if not valid_selection(xp, id):
		return false
	active = id
	return true


func title() -> String:
	return NAMES[active]


static func effect(id: String) -> String:
	return EFFECTS[id] % ACTIONS[id].power


static func details(id: String) -> String:
	var action: Dictionary = ACTIONS[id]
	var reach := ("%.1f m" % action.reach).replace(".", ",") if action.reach > 0 else "Selbst"
	return "%d Kraft · %s · %d s" % [action.cost, reach, WAIT]


func summary() -> String:
	return title() + " · " + details(active)


func reset() -> void:
	energy = MAX_ENERGY
	cooldown = 0.0


func advance(delta: float) -> void:
	energy = minf(MAX_ENERGY, energy + REGEN * delta)
	cooldown = maxf(0, cooldown - delta)
	if is_zero_approx(cooldown):
		cooldown = 0.0


func use(game: Encounter) -> String:
	if game.finished():
		return "Diese Fähigkeit ist nur im Kampf verfügbar."
	if not valid_selection(xp, active):
		return "Diese Fähigkeit ist noch gesperrt."
	if cooldown > 0:
		return "Noch %d s warten." % ceili(cooldown)
	var action: Dictionary = ACTIONS[active]
	if energy < action.cost:
		return "Du brauchst %d Kraft." % action.cost
	if action.reach > 0:
		var distance := game.hero_pos.distance_to(game.warden_pos)
		if distance > action.reach and not is_equal_approx(distance, action.reach):
			return "Geh näher an den Hüter heran."
		if not game.room.clear(game.hero_pos, game.warden_pos):
			return "Du brauchst freie Sicht zum Hüter."
	if active == "banish" and game.warden.phase != Fighter.Phase.WINDUP:
		return "Warte, bis der Hüter ausholt."
	if active == "judgment" and game.warden.phase != Fighter.Phase.RECOVERY:
		return "Warte, bis der Hüter erschöpft ist."
	if active == "mend" and game.hero.hp == game.hero.max_hp:
		return "Dein Leben ist bereits voll."

	energy -= action.cost
	cooldown = WAIT
	_apply(game, action.power)
	return ""


func _apply(game: Encounter, power: int) -> void:
	if active == "mend":
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + power)
		return
	if active == "banish":
		game.warden.interrupt()
	if active == "drain":
		var stolen := mini(power, game.warden.hp)
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + stolen)
	game.warden.take_damage(power)
	if game.warden.hp == 0:
		game.attacking = false
		game.alert = false
		game.hero.cancel_attack()
