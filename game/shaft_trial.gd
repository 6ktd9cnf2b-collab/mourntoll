extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Lane = preload("res://game/shaft_lane.gd")
const REACH := 0.94
enum Stage { WAIT, WINDUP, OPEN }

var game: Encounter
var level: int
var center: Vector2
var anchors: Array[Vector2] = []
var order: Array[int] = []
var lanes: Array[Lane] = []
var goal := Vector2.INF
var stage := Stage.WAIT
var hint := ""
var beat := 0
var turns := 0
var feint := false
var tap := Vector2.INF
var remaining := 0.0
var duration := 0.0


func _init(number: int, encounter: Encounter) -> void:
	level = number
	game = encounter
	center = game.warden_pos
	game.enemies[0].stationary = true
	game.warden.max_hp = 120
	game.warden.hp = game.warden.max_hp
	game.warden.health_floor = game.warden.hp
	if level == 3:
		anchors = [center + Vector2.LEFT * 1.56, center + Vector2.RIGHT * 1.56]
		return
	for i in 3:
		anchors.append(center + Vector2.DOWN.rotated(i * TAU / 3) * 2.85)


func advance(delta: float) -> void:
	remaining = move_toward(remaining, 0.0, delta)
	if stage == Stage.OPEN and game.warden.hp == game.warden.health_floor:
		remaining = 0.0
	if remaining > 0.0:
		return
	if stage == Stage.WINDUP:
		if level == 3 and game.hero_pos.distance_to(tap) <= REACH:
			_open("Abdruck fortgespült · Der Zapfen liegt frei!", 6.5)
			return
		var hit := lanes.any(func(lane: Lane): return lane.contains(game.hero_pos))
		if hit:
			game.hero.take_damage(18)
		_resolve(not hit, goal.distance_to(game.hero_pos) <= REACH)
		return
	if game.hero_pos.distance_to(center) > 7.5:
		_wait(0.0, "Komm näher an den Gegner.")
		return
	game.warden.health_floor = game.warden.hp
	beat = 0
	order = [turns % 3]
	turns += 1
	match level:
		1:
			if game.warden.hp * 2 <= game.warden.max_hp:
				order.append(turns % 3)
			_hook()
		2: _scales()
		3:
			order = [0, 1]
			if game.warden.hp * 2 <= game.warden.max_hp:
				order.reverse()
			_cast()


func _hook() -> void:
	var post := anchors[order[beat]]
	var side := center.direction_to(post).orthogonal()
	lanes = [Lane.new(center, post, 0.62, center)]
	_prompt(post + 1.24 * side, "Quer zum Zug · Lege das Tau um den markierten Pfosten.")


func _resolve(clear: bool, at_goal: bool) -> void:
	if level == 3:
		if beat == 0:
			beat += 1
			_cast()
		else:
			_open("Sand leer · Greif den Former an!")
		return
	if level == 2:
		if at_goal and clear:
			feint = true
			_open("Stempel fest · Jetzt angreifen!")
		else:
			_wait(0.8, "Außen um die Waage · Achte auf den nächsten Abdruck.")
		return
	if not clear or not at_goal:
		_wait(0.8, "Der Haken ist frei · Versuch es am nächsten Pfosten.")
	elif beat + 1 < order.size():
		beat += 1
		_hook()
	else:
		_open("Haken fest · Jetzt angreifen!")


func _prompt(point: Vector2, text: String, seconds := 2.6) -> void:
	stage = Stage.WINDUP
	goal = point
	hint = text
	remaining = seconds
	duration = seconds


func _wait(seconds: float, text: String) -> void:
	game.warden.health_floor = game.warden.hp
	stage = Stage.WAIT
	remaining = seconds
	goal = Vector2.INF
	hint = text
	order.clear()
	lanes.clear()


func _open(text: String, seconds := 4.5) -> void:
	_wait(seconds, text)
	stage = Stage.OPEN
	game.warden.health_floor = floori(game.warden.max_hp / 2.0) if game.warden.hp * 2 > game.warden.max_hp else 0


func _scales() -> void:
	# Zwei gefüllte Schalen, eine freie. Außen endet die Front vor dem Ring.
	order.append(turns % 3)
	var empty := anchors[(turns + 1) % 3]
	for i in order:
		lanes.append(Lane.new(center, anchors[i], 1.05, center))
	_prompt(empty, "Tritt auf die leere Schale · Nur der Abdruck zählt.", 2.8)


func _cast() -> void:
	var point := anchors[order[beat]]
	var axis := Vector2.DOWN if beat == 0 else Vector2.UP
	lanes = [Lane.new(point - axis * 2.45, point + axis * 2.45, 0.79, center)]
	tap = point + axis * 2.45
	_prompt(center + axis * 1.94, "Über den Rücken oder zum offenen Hahn.", 2.3)
