extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const REQUIRED := 8
const INTERVAL := 3.0
const DURATION := 1.15
const RANGE := 14.0
const POWER := 60

var charge := 0
var remaining := 0.0
var origin := Vector2.ZERO
var elapsed := DURATION
var hits: Array[int] = []
var _struck := {}


func record() -> void:
	if elapsed < DURATION:
		return
	charge = mini(REQUIRED, charge + 1)
	remaining = INTERVAL


func ring(at: Vector2) -> bool:
	if charge != REQUIRED:
		return false
	origin = at
	elapsed = 0.0
	charge = 0
	remaining = 0.0
	_struck.clear()
	return true


func advance(delta: float, enemies: Array[Enemy]) -> void:
	hits.clear()
	remaining = maxf(0.0, remaining - delta)
	if remaining == 0.0 and charge < REQUIRED:
		charge = 0
	if elapsed >= DURATION:
		return
	var next := minf(elapsed + delta, DURATION)
	var radius := RANGE * next / DURATION
	var ward := Enemy.chant_target(enemies)
	for i in enemies.size():
		var foe := enemies[i]
		if foe.fighter.hp == 0 or i in _struck or foe.pos.distance_to(origin) > radius:
			continue
		_struck[i] = true
		hits.append(i)
		foe.fighter.take_damage(POWER, foe == ward)
	# Erst nach dem letzten Todessignal darf eine neue Serie beginnen.
	elapsed = next
