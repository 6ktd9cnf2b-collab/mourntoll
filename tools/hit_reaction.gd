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
var _bone: bool


func _init(kind: String) -> void:
	actor = Figure.new(kind != "hero", kind)
	add_child(actor)
	attack = Fighter.new(Fighter.HERO if kind == "hero" else Figure.Enemy.STATS[kind])
	actor.target_distance = attack.reach
	_bone = actor.anatomy != null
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
	# Die Galerie setzt eigene Fußziele. Die nächste Grundpose muss sie wieder lösen.
	actor._gait._resting = false
	actor.pose(DT, false, windup, recovery, false)
	if age >= 0.0:
		spray.animate(age)
		var duration := 0.94 if heavy else 0.46
		if actor.kind == "troll":
			duration *= 1.19
		if age < duration:
			if actor.kind == "hound":
				_bound(age / duration, heavy)
			else:
				_stumble(age / duration, heavy)
	if is_inside_tree() and frame >= COUNTER:
		actor.trace(DT, attack, false)
	attack.advance_attack(DT, null, false)


# Impuls, Gewicht auf dem hinteren Fuß, dann über die Mitte zurückpendeln.
func _pulse(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start, peak, t) * (1.0 - smoothstep(peak, end, t))


func _stumble(t: float, heavy: bool) -> void:
	var troll := actor.kind == "troll"
	var weight := 0.66 if troll else 1.22 if _bone else 1.0
	var force := weight * (1.0 if heavy else 0.43)
	var snap := _pulse(t, 0.0, 0.13, 0.44)
	var catch := _pulse(t, 0.17, 0.43, 0.83)
	var settle := _pulse(t, 0.48, 0.72, 1.0)
	var side := -1.0 if heavy else 1.0
	var sway := side * (snap - 0.86 * catch + 0.32 * settle) * force
	actor._chest.rotation += Vector3((0.42 * snap - 0.31 * catch + 0.09 * settle) * force,
		0.33 * sway, -0.24 * sway)
	var head := actor._head if actor._head else actor._wardrobe.neck
	var lag := _pulse(t, 0.07, 0.21, 0.4) - catch
	head.rotation += Vector3(0.24 * lag * force, -0.25 * sway, 0.13 * lag * force)
	if _bone:
		# Der Zweihänder ist am Becken aufgehängt. Beide Griffe neu lösen.
		actor.deflection = 0.10 * snap * force
		Figure.Bestiary.SkeletonArms.pose(actor, 0.0, -1.0, -1.0, 0.0, 0.0)
		actor.deflection = 0.0
	var retreat := _pulse(t, 0.01, 0.27, 0.9)
	var hips := actor._hips.position + Vector3(0.07 * sway, -(0.13 * catch + 0.05 * snap) * force,
		0.27 * retreat * force)
	var gait := actor._gait
	var front := gait._ankles[0]
	var back := gait._ankles[1]
	if heavy:
		# Nur der hintere Fuß verlässt den Boden. Der vordere bleibt verankert.
		var step := smoothstep(0.04, 0.26, t) - smoothstep(0.62, 0.94, t)
		back += Vector3(0.06 * step, 0.11 * sin(PI * step), 0.34 * step) * weight
	hips.y = minf(hips.y, minf(gait._limit(actor, 0, front, hips), gait._limit(actor, 1, back, hips)))
	actor._hips.position = hips
	gait._bend(actor, 0, front, hips)
	gait._bend(actor, 1, back, hips)


func _bound(t: float, heavy: bool) -> void:
	var force := 1.0 if heavy else 0.42
	var hop := _pulse(t, 0.0, 0.17, 0.37) * force
	var land := _pulse(t, 0.18, 0.36, 0.78) * force
	var retreat := _pulse(t, 0.0, 0.26, 0.93) * force
	var hips := Vector3(0, 0.61 - 0.18 * land, 0.4 * retreat)
	actor._chest.rotation.x += 0.36 * hop - 0.23 * land
	actor._head.rotation = Vector3(0.27 * hop, -0.45 * hop, -0.17 * land)
	actor._jaw.rotation.x -= 0.62 * hop
	actor._tail.rotation.x -= 0.57 * land
	actor._hips.position = hips
	for i in 4:
		var front := i % 2 == 0
		var lag := 0.05 if i >= 2 else 0.0
		var step := _pulse(t - lag, 0.0 if front else 0.06, 0.29, 0.94)
		var lift := sin(PI * step) * (0.17 if front else 0.08) * force
		var target := Vector3(0, 0.073 + lift, 0.43 * step * force)
		actor._bend_paw(i, target - hips)
