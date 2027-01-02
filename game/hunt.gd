extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Room = preload("res://game/room.gd")
const Waves = preload("res://game/shaft_waves.gd")
const SIGNS := {
	"fen": ["bog_toad", "hound", "root_elder"],
	"frost": ["frost_serpent", "shard_witch", "dark_wolf"],
	"grove": ["dark_wolf", "thorn_widow", "hound"],
	"mill": ["gnome", "skeleton_pike", "giant_rat"],
}
const LOCAL := [
	["skeleton_sword", "skeleton_pike", "skeleton_axe"],
	["gnome", "salt_scorpion", "ore_beetle"],
	["hound", "slag_boar", "mage"],
]

var packs: Array[Dictionary] = []
var active: Dictionary = {}
var room: Room
var _delay := 0.0
var _offset := 0
var _fresh := true


func _init(site: Room) -> void:
	room = site
	var road := room.reach
	var rng := RandomNumberGenerator.new()
	rng.seed = road.seed_value
	var level := road.number
	var kinds: Array = SIGNS.get(road.region, LOCAL[mini(2, road.depth)])
	if level:
		kinds = Waves.GUARDS[level - 1]
		if level == 6:
			kinds = ["giant_rat", "giant_rat", "gnome"]
	for i in 10:
		var point := road.centers[i % 6]
		if i >= 6:
			point = Vector2(-36 if i % 2 == 0 else 36, -15 if i < 8 else 15)
		var total := rng.randi_range(5, 8) if i < 6 else 20 + floori(level / 3.0)
		if i == 9:
			total = 50 + level
		var roster := []
		for j in total:
			roster.append(kinds[rng.randi() % kinds.size()])
		add(point, roster, "line")
	for x in [-65, 65]:
		for z in [-47, 47]:
			add(Vector2(x, z), [kinds[0], kinds[1], kinds[0], kinds[1], kinds[0]], "line")


func add(point: Vector2, kinds: Array, role: String) -> int:
	packs.append({"at": point, "kinds": kinds, "role": role})
	return packs.size() - 1


func asleep(i: int) -> bool:
	return not room.reach.cleared & (1 << i) and not active.has(i)


func wake(i: int) -> void:
	if asleep(i):
		active[i] = 0


func spot(point: Vector2, radius: float) -> int:
	for i in packs.size():
		if asleep(i) and packs[i].role == "line" and point.distance_to(packs[i].at) <= radius and room.clear(point, packs[i].at):
			return i
	return -1


func reserves() -> int:
	var count := 0
	for i in active:
		count += packs[i].kinds.size() - active[i]
	return count


func _free(game: Encounter, at: Vector2) -> Vector2:
	for j in 64:
		var slot := (_offset + j) % 64
		var point := at + Vector2.from_angle(slot * TAU / 16) * (3.3 + floori(slot / 16.0) * 1.6)
		if point.distance_to(game.hero_pos) < 3 or not room.walkable(point) or not room.can_step(at, point):
			continue
		if not game.enemies.any(func(e): return e.fighter.hp and e.pos.distance_squared_to(point) < 1.25):
			_offset = slot + 1
			return point
	return Vector2.INF


func advance(run, delta: float) -> void:
	var game: Encounter = run.game
	var nearby := spot(game.hero_pos, 12.0)
	if nearby >= 0:
		wake(nearby)
	if active.is_empty():
		return
	game.road_pending = reserves() > 0
	_delay = maxf(0, _delay - delta)
	if _delay > 0:
		return
	_delay = 0.35
	var free := mini(6, game.active_limit - game.living())
	var fresh := _fresh
	var added := 0
	# Reihum nachfüllen. Eine blockierte Flanke hält die übrigen nicht auf.
	for turn in 6:
		for i in active:
			var cursor: int = active[i]
			if added >= free or cursor >= packs[i].kinds.size():
				continue
			var at := _free(game, packs[i].at)
			if not at.is_finite():
				continue
			var kind: String = packs[i].kinds[cursor]
			if _fresh:
				run._start_extra_fight()
				game.start_patrol([kind], [at])
				_fresh = false
			else:
				game._add_enemy(kind, at, true)
				if game.warden.hp == 0:
					game.target_index = game.enemies.size() - 1
				game.alert = true
			var foe := game.enemies.back() as Encounter.Enemy
			foe.pack = i
			foe.serial = i * 1024 + cursor
			added += 1
			active[i] += 1
	game.road_pending = reserves() > 0
	if added:
		run.ambush_started.emit(fresh)


func summon(run, kinds: Array, points: Array[Vector2], wave: int) -> void:
	var game: Encounter = run.game
	var fresh := _fresh
	if fresh:
		run._start_extra_fight()
		game.start_patrol(kinds, points)
		_fresh = false
	else:
		for i in kinds.size():
			game._add_enemy(kinds[i], points[i], true)
		if game.warden.hp == 0:
			game.target_index = game.enemies.size() - 1
		game.alert = true
	for i in kinds.size():
		var foe := game.enemies[game.enemies.size() - kinds.size() + i]
		foe.pack = -2
		foe.serial = -2 - 8 * wave - i
	run.ambush_started.emit(fresh)


func finish(run) -> void:
	var reward := not active.is_empty()
	for i in active:
		room.reach.cleared |= 1 << i
	active.clear()
	_fresh = true
	_delay = 0
	if not reward:
		return
	var game: Encounter = run.game
	game.hero.hp = mini(game.hero.max_hp, game.hero.hp + 12)
	run.skills.restore_mana(run.Spells.ROOM_MANA)
