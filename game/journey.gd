extends RefCounted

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


func _init(value: int) -> void:
	seed_value = value


func depart() -> void:
	if run:
		return
	run = Descent.new(seed_value, inventory, skills)
	inventory = run.inventory
	skills = run.skills


func return_home() -> void:
	if run and run.returned:
		run = null
		returned = true
		seed_value = (seed_value + 1) % (Dungeon.MAX_SEED + 1)
		skills.reset()
