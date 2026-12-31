extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const Skills = preload("res://game/skills.gd")
const WINDOW := 2.0
const RESTORE := 8
const RADIUS := 4.0
const PUSH := 2.0

var targets: Array[int] = []
var _source: Skills
var _age := 0.0
var _until := INF


func begin(skills: Skills) -> void:
	clear()
	if skills.frost_form != "base":
		_source = skills
		_age = 0.0
		_until = INF


func clear() -> void:
	# Auch später eintreffende Strahlen desselben Schusses bleiben verbraucht.
	_source = null
	targets.clear()


func hit(index: int, time: float, survived: bool) -> void:
	if not _source:
		return
	# Bei langen Frames zählt der getroffene Strahlabschnitt, nicht das Frame-Ende.
	if is_inf(_until):
		_until = time + WINDOW
	if _expired():
		clear()
	elif survived:
		targets.append(index)


func _expired() -> bool:
	return _age >= _until or is_zero_approx(_until - _age)


func advance(delta: float, weapon_hit: int) -> void:
	if not _source:
		return
	_age += delta
	if _expired():
		clear()
	elif _source.frost_form == "steel" and weapon_hit in targets:
		_source.restore_mana(RESTORE)
		clear()


func impact(index: int, game: Encounter, center: Vector2, blast: float) -> bool:
	if not _source or _source.frost_form != "steam" or index not in targets:
		return false
	clear()
	var pushed: Array[int] = []
	for i in game.enemies.size():
		var foe := game.enemies[i]
		if foe.kind not in ["gnome", "hound"] or foe.fighter.hp == 0 or foe.fighter.phase == Fighter.Phase.WINDUP:
			continue
		var distance := center.distance_to(foe.pos)
		if distance <= blast or is_equal_approx(distance, blast):
			continue
		if (distance <= RADIUS or is_equal_approx(distance, RADIUS)) and game.room.clear(center, foe.pos):
			pushed.append(i)
	game.push_wave(pushed, center, PUSH)
	return true
