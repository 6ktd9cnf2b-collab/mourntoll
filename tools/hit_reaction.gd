extends Node3D

# Nur die Galerie. Jeder Aufruf zeigt den nächsten 60-Hz-Schritt.
const Figure = preload("res://art/figure.gd")
const Fighter = preload("res://game/fighter.gd")
const FPS := 60
const DT := 1.0 / FPS
const LIGHT := 36
const HEAVY := 114
const COUNTER := 186
const FRAMES := 336

var actor: Figure
var attack: Fighter
var spray := preload("res://tools/impact_spray.gd").new()


func _init(kind: String) -> void:
	actor = Figure.new(kind != "hero", kind)
	add_child(actor)
	attack = Fighter.new(Fighter.HERO if kind == "hero" else Figure.Enemy.STATS[kind])
	actor.target_distance = attack.reach
	add_child(spray)
	spray.hide()


func pose_frame(frame: int) -> void:
	var heavy := frame >= HEAVY
	var age := (frame - (HEAVY if heavy else LIGHT)) * DT
	if frame == LIGHT or frame == HEAVY:
		actor.hit(Vector3(-0.32 if heavy else 0.6, 0, 1), &"heavy" if heavy else &"thrust")
		spray.burst(actor, heavy)
	if frame == COUNTER:
		attack.begin_attack(1.4 if actor.kind == "troll" else 1.0)
	var windup := attack.progress() if attack.phase == Fighter.Phase.WINDUP else -1.0
	var recovery := attack.progress() if attack.phase == Fighter.Phase.RECOVERY else -1.0
	actor.pose(DT, false, windup, recovery, false)
	if age >= 0.0:
		spray.animate(age)
	if is_inside_tree() and frame >= COUNTER:
		actor.trace(DT, attack, false)
	attack.advance_attack(DT, null, false)
