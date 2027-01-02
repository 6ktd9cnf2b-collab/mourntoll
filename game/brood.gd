extends RefCounted

const Loot = preload("res://game/loot.gd")
const INTERVAL := 6.0
const WARNING := 1.15
const HEALTH := 48
const TERRITORY := 14.0
const NAMES := ["Skelettgrab", "Spinnenkokon", "Rattennest", "Dämonenportal", "Vampirgruft"]
const BROOD := ["skeleton_sword", "thorn_widow", "giant_rat", "hound", "shaft_bat"]

var title: String:
	get: return NAMES[kind]
var kind: int
var at: Vector2
var hp := HEALTH
var paid := false
var points: Array[Vector2] = []
var remaining := INTERVAL
var wave := 0
var awake := false
var _seed: int


static func type_for(road) -> int:
	if road.number:
		if road.number in [5, 6, 7, 8]:
			return 2
		if road.number >= 25:
			return 4
		return -1
	if road.region == "grove":
		return 1
	if road.region != "":
		return -1
	return [0, -1, 3][road.depth]


func _init(road, type: int) -> void:
	kind = type
	_seed = road.seed_value
	var zone: int = 0 if kind == 2 else [2, 5][posmod(_seed, 2)]
	at = road.centers[zone] + Vector2(1.7, -1.7)


func hit(damage: int) -> void:
	if not hp:
		return
	hp = maxi(0, hp - damage)
	awake = hp > 0
	if not hp:
		points.clear()


func _safe(point: Vector2, game) -> bool:
	if point.distance_to(game.hero_pos) < 3 or not game.room.can_step(at, point):
		return false
	return not game.enemies.any(func(e): return e.fighter.hp and e.pos.distance_to(point) < 1.15)


func _warn(game) -> void:
	points.clear()
	var total := 3 + posmod(_seed + wave, 4)
	for j in 24:
		var point := at + Vector2.from_angle((j * 7 + wave) * TAU / 24) * (4.8 + (j % 2) * 0.9)
		if _safe(point, game):
			points.append(point)
		if points.size() == total:
			break


func advance(run, delta: float) -> void:
	var game = run.game
	if not hp:
		if not paid and run.can_drop():
			paid = true
			var item := Loot.make("tonic_large") if kind % 2 == 0 else Loot.roll(_seed + 37, Loot.WEAPON)
			run._place(item, at)
			run.explored.emit()
		return
	var near: bool = at.distance_to(game.hero_pos) <= TERRITORY
	if not near or (not awake and not game.room.clear(at, game.hero_pos)):
		awake = false
		remaining = INTERVAL
		points.clear()
		return
	if delta <= 0:
		return
	awake = true
	remaining = maxf(0, remaining - delta)
	if remaining > WARNING:
		return
	if points.is_empty() or not points.all(func(p): return _safe(p, game)):
		_warn(game)
		remaining = WARNING
		return
	if remaining > 0 or game.living() + points.size() > game.active_limit:
		return
	var kinds := []
	for i in points.size():
		var type: String = BROOD[kind]
		if kind == 4 and wave == 0 and i == 0:
			type = "vampire"
		if kind == 0 and i % 2:
			type = "skeleton_pike"
		if kind == 3 and wave % 3 == 2 and not i:
			type = "mage"
		kinds.append(type)
	run.hunt.summon(run, kinds, points, wave)
	points.clear()
	remaining = INTERVAL
	wave += 1
