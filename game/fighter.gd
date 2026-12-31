extends RefCounted

signal damaged
signal died

enum Phase { IDLE, WINDUP, RECOVERY }

const Fighter = preload("res://game/fighter.gd")
const Loot = preload("res://game/loot.gd")
const COUNTER_FACTOR := 1.5
const HERO := {
	"max_hp": 100, "damage": 15, "reach": 1.65, "windup": 0.22, "recovery": 0.65,
}
const WARDEN := {
	"max_hp": 100, "damage": 36, "reach": 2.15, "windup": 0.95, "recovery": 1.1,
}

var max_hp: int
var damage: int
var reach: float
var windup: float
var recovery: float
var hp: int
var pace := 1.0
var phase := Phase.IDLE
var technique := Loot.Move.SPIN
var weapon_affix := ""
var circle := false
var follow_up := false
var counter := false
var interrupted := false
var protection: Callable
var _next_follow_up := false
var _elapsed := 0.0
var _rest := 0.0


func _init(stats: Dictionary) -> void:
	max_hp = stats.max_hp
	damage = stats.damage
	reach = stats.reach
	windup = stats.windup
	recovery = stats.recovery
	technique = stats.get("move", Loot.Move.SPIN)
	circle = stats.get("circle", false)
	hp = max_hp


func set_attack(power: int, strike: Dictionary) -> void:
	var form: Loot.Move = strike.get("move", Loot.Move.SPIN)
	if (power != damage or reach != strike.reach or windup != strike.windup
			or recovery != strike.recovery or technique != form):
		reset_chain()
	technique = form
	circle = strike.get("circle", false)
	damage = power
	reach = strike.reach
	windup = strike.windup
	recovery = strike.recovery


func begin_attack() -> bool:
	if hp == 0 or phase != Phase.IDLE:
		return false
	follow_up = counter or _next_follow_up
	phase = Phase.WINDUP
	# Ein späterer Waffenwechsel darf die laufende Erholung nicht abkürzen.
	_rest = recovery
	_elapsed = 0.0
	return true


func cancel_attack() -> void:
	counter = false
	if phase == Phase.WINDUP:
		phase = Phase.IDLE


func reset_chain() -> void:
	cancel_attack()
	follow_up = false
	_next_follow_up = false


func prepare_counter() -> void:
	# Nur eine gelungene Parade darf die eigene Erholung abkürzen.
	phase = Phase.IDLE
	counter = true


func interrupt() -> void:
	if phase == Phase.WINDUP:
		interrupted = true
		phase = Phase.RECOVERY
		_elapsed = 0.0


func progress() -> float:
	if phase == Phase.IDLE:
		return 0.0
	return _elapsed / (windup if phase == Phase.WINDUP else _rest)


func in_reach(distance: float) -> bool:
	# Die Drehung um das Ziel kann den Radius um wenige Mikrometer ändern.
	return distance <= reach or is_equal_approx(distance, reach)


func advance(delta: float, target: Fighter, distance: float, clear: bool) -> void:
	advance_attack(delta, target, clear and in_reach(distance))


func advance_attack(delta: float, target: Fighter, hits: bool) -> float:
	if phase == Phase.IDLE:
		return delta
	_elapsed += delta
	if phase == Phase.WINDUP and _finished(windup):
		# Bei großen Zeitschritten zählt die Restzeit bereits zur Erholung.
		_elapsed = maxf(0.0, _elapsed - windup)
		phase = Phase.RECOVERY
		_next_follow_up = not follow_up
		if hits:
			target.take_damage(ceili(damage * COUNTER_FACTOR) if counter else damage)
	if phase == Phase.RECOVERY and _finished(_rest):
		phase = Phase.IDLE
		counter = false
		interrupted = false
		# Bei einer Schlagfolge gehört der Rest des Takts zum nächsten Hieb.
		return maxf(0.0, _elapsed - _rest)
	return 0.0


func _finished(duration: float) -> bool:
	return _elapsed > duration or is_equal_approx(_elapsed, duration)


func is_protected() -> bool:
	return protection.is_valid() and protection.call()


# Bei einem Flächentreffer gilt für alle Opfer der Schutz vor dem ersten Schaden.
func take_damage(amount: int, guarded := is_protected()) -> int:
	if hp == 0 or amount <= 0:
		return 0
	var lost := mini(hp, ceili(amount * 0.5) if guarded else amount)
	hp -= lost
	damaged.emit()
	if hp == 0:
		phase = Phase.IDLE
		reset_chain()
		died.emit()
	return lost
