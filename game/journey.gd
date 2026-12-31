extends RefCounted

const Calling = preload("res://game/calling.gd")
const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Inventory = preload("res://game/inventory.gd")
const Skills = preload("res://game/skills.gd")

var seed_value: int
var inventory := Inventory.new()
var skills := Skills.new()
var spoke := false
var returned := false
var run: Descent
var completed := false:
	get: return run.completed if run else completed
	set(value):
		completed = value
		if run:
			run.completed = value


func _init(value: int) -> void:
	seed_value = value


func choose_calling(id: String) -> bool:
	if run or id not in Calling.PROFILES:
		return false
	if id != inventory.calling:
		inventory.calling = id
		skills.calling = id
		skills.active = Calling.PROFILES[id].skill
		skills.reset()
	return true


func explore(region: String) -> bool:
	if run or region not in Dungeon.Expedition.IDS:
		return false
	_start(Dungeon.VERSION, region)
	return true


func depart(generator := Dungeon.VERSION) -> void:
	if not run:
		_start(generator, "")


func _start(generator: int, region: String) -> void:
	var remembered := completed
	run = Descent.new(seed_value, inventory, skills, generator, region)
	run.completed = remembered


func return_home() -> void:
	if run and run.returned:
		completed = run.completed
		run = null
		returned = true
		seed_value = (seed_value + 1) % (Dungeon.MAX_SEED + 1)
		skills.reset()
