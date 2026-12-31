extends RefCounted

signal leveled(level: int, explanation: String)

const Calling = preload("res://game/calling.gd")
const Skills = preload("res://game/skills.gd")
const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Spells = preload("res://game/spells.gd")
const XP_STEP := 100
const MAX_XP := 500
const MAX_ENERGY := 100
const MAX_MANA := 100
const REGEN := 8
const WAIT := 3
enum State { READY, INACTIVE, LOCKED, COOLDOWN, ENERGY, RANGE, COVER, WINDUP, RECOVERY, FULL }

const ACTIONS := {
	"smash": {"level": 1, "cost": 35, "reach": 2.2, "power": 28},
	"bastion": {"level": 1, "cost": 45, "reach": 2.6, "power": 20, "heal": 12},
	"briar": {"level": 1, "cost": 40, "reach": 6.5, "power": 24},
	"banish": {"level": 2, "cost": 30, "reach": 3.2, "power": 14},
	"mend": {"level": 3, "cost": 55, "reach": 0.0, "power": 40},
	"throw": {"level": 4, "cost": 35, "reach": 5.2, "power": 20},
	"drain": {"level": 5, "cost": 55, "reach": 1.8, "power": 21},
	"judgment": {"level": 6, "cost": 65, "reach": 2.4, "power": 46},
}
const NAMES := {
	"smash": "Wuchtstoß", "banish": "Bannschlag", "mend": "Wundsegen",
	"bastion": "Eisenchor", "briar": "Dornenfächer",
	"throw": "Klingenwurf", "drain": "Entzug", "judgment": "Urteil",
}
const EFFECTS := {
	"smash": "Drängt Gegner vor dir zurück und verursacht je %d Schaden.",
	"bastion": "Stoppt Angriffe ringsum. Je %d Schaden, heilt dich um %d.",
	"briar": "Trifft alle im schmalen Fächer für je %d Schaden.",
	"banish": "Unterbricht alle Ausholenden für je %d Schaden.",
	"mend": "Stellt bis zu %d Leben wieder her.",
	"throw": "Durchschlägt eine Reihe für je %d Schaden.",
	"drain": "Entzieht allen Leben und heilt dich insgesamt um bis zu %d.",
	"judgment": "Trifft erschöpfte Gegner ringsum für je %d Schaden.",
}

var calling := Calling.PILGRIM
var xp := 0
var active := "smash"
var energy := float(MAX_ENERGY)
var mana := MAX_MANA
var spells: Array[String] = Spells.INITIAL.duplicate()
var frost_form := "base"
var spell_bar: Array[String] = ["", "", "", ""]
var cooldown := 0.0


func copy() -> Skills:
	var other := Skills.new()
	other.xp = xp
	other.calling = calling
	other.active = active
	other.energy = energy
	other.mana = mana
	other.spells = spells.duplicate()
	other.spell_bar = spell_bar.duplicate()
	other.frost_form = frost_form
	other.cooldown = cooldown
	return other


func learn(id: String, freed: Array[String] = []) -> bool:
	if id not in Spells.BOOKS and (id not in Spells.LESSONS or Spells.LESSONS[id].region not in freed):
		return false
	if id in spells:
		return false
	spells.append(id)
	var slot := Spells.BOOKS.find(id)
	if slot < 0 or spell_bar[slot] != "":
		slot = spell_bar.find("")
	if slot >= 0:
		spell_bar[slot] = id
	return true


func permits_frost(form: String) -> bool:
	if form == "base":
		return true
	return form in Spells.FROST_FORMS and "frost" in spells and (form != "steam" or "fireball" in spells)


func spell_at(key: int) -> String:
	var slot := Spells.SLOTS.find(key)
	return spell_bar[slot] if slot >= 0 else Spells.KEYS.get(key, "")


func spell_key(id: String) -> int:
	var slot := spell_bar.find(id)
	return Spells.SLOTS[slot] if slot >= 0 and not id.is_empty() else -1


func restore_mana(amount: int) -> void:
	mana = mini(MAX_MANA, mana + amount)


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


static func available(id: String, role: String) -> bool:
	return role in Calling.PROFILES and id in ACTIONS and (
		ACTIONS[id].level > 1 or id == Calling.PROFILES[role].skill)


static func valid_selection(points: int, id: String, role := Calling.PILGRIM) -> bool:
	return (points >= 0 and points <= MAX_XP and available(id, role)
		and points >= (ACTIONS[id].level - 1) * XP_STEP)


func select(id: String) -> bool:
	if not valid_selection(xp, id, calling):
		return false
	active = id
	return true


func title() -> String:
	return NAMES[active]


static func effect(id: String) -> String:
	if id == "bastion":
		return EFFECTS[id] % [ACTIONS[id].power, ACTIONS[id].heal]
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


func _radial_targets(game: Encounter, hits: Array[int]) -> State:
	var reach: float = ACTIONS[active].reach
	var state := State.RANGE
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if foe.fighter.hp == 0:
			continue
		var distance := game.hero_pos.distance_to(foe.pos)
		if distance > reach and not is_equal_approx(distance, reach):
			continue
		if game.room.clear(game.hero_pos, foe.pos):
			hits.append(i)
		else:
			state = State.COVER
	return state if hits.is_empty() else State.READY


func readiness(game: Encounter) -> State:
	if game.finished():
		return State.INACTIVE
	if not valid_selection(xp, active, calling):
		return State.LOCKED
	if cooldown > 0:
		return State.COOLDOWN
	var action: Dictionary = ACTIONS[active]
	if energy < action.cost:
		return State.ENERGY
	if active in ["bastion", "drain"]:
		return _radial_targets(game, [])
	if action.reach > 0:
		var distance := game.hero_pos.distance_to(game.warden_pos)
		if distance > action.reach and not is_equal_approx(distance, action.reach):
			return State.RANGE
		if not game.room.clear(game.hero_pos, game.warden_pos):
			return State.COVER
	if active == "banish" and game.warden.phase != Fighter.Phase.WINDUP:
		return State.WINDUP
	if active == "judgment" and game.warden.phase != Fighter.Phase.RECOVERY:
		return State.RECOVERY
	if active == "mend" and game.hero.hp == game.hero.max_hp:
		return State.FULL
	return State.READY


func use(game: Encounter) -> String:
	match readiness(game):
		State.INACTIVE: return "Diese Fähigkeit ist nur im Kampf verfügbar."
		State.LOCKED: return "Diese Fähigkeit ist noch gesperrt."
		State.COOLDOWN: return "Noch %d s warten." % ceili(cooldown)
		State.ENERGY: return "Du brauchst %d Kraft." % ACTIONS[active].cost
		State.RANGE: return "Geh näher an dein Ziel heran."
		State.COVER: return "Du brauchst freie Sicht zum Ziel."
		State.WINDUP: return "Warte, bis dein Gegner ausholt."
		State.RECOVERY: return "Warte, bis dein Gegner erschöpft ist."
		State.FULL: return "Dein Leben ist bereits voll."
	var action: Dictionary = ACTIONS[active]
	energy -= action.cost
	cooldown = WAIT
	_apply(game, action.power)
	return ""


func _apply(game: Encounter, power: int) -> void:
	game.hits.clear()
	if active == "mend":
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + power)
		return
	game.alert_group()
	if active in ["bastion", "drain"]:
		_radial_targets(game, game.hits)
	else:
		_directed_targets(game)
	var ward := game.chant_target()
	if active == "smash":
		game.push_wave(game.hits)
	var stolen := 0
	for i in game.hits:
		var foe := game.enemies[i]
		if active in ["banish", "bastion"]:
			foe.fighter.interrupt()
		stolen += foe.fighter.take_damage(power, foe == ward)
	if active == "bastion":
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + ACTIONS.bastion.heal)
	elif active == "drain":
		game.hero.hp = mini(game.hero.max_hp, game.hero.hp + mini(power, stolen))


func _directed_targets(game: Encounter) -> void:
	var axis := game.hero_pos.direction_to(game.warden_pos)
	game.hits.append(game.target_index)
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if i == game.target_index or foe.fighter.hp == 0:
			continue
		if _covers(foe.fighter, axis, foe.pos - game.hero_pos) and game.room.clear(game.hero_pos, foe.pos):
			game.hits.append(i)


func _covers(foe: Fighter, axis: Vector2, offset: Vector2) -> bool:
	if offset.length() > ACTIONS[active].reach:
		return false
	match active:
		"banish": return foe.phase == Fighter.Phase.WINDUP
		"judgment": return foe.phase == Fighter.Phase.RECOVERY
		"throw": return axis.dot(offset) > 0 and absf(axis.cross(offset)) <= 0.55
		"briar": return axis.dot(offset.normalized()) >= cos(PI / 6)
		"smash": return axis.dot(offset.normalized()) >= 0.5
	return true
