extends RefCounted

const WarningArea = preload("res://art/warning.gd")


func run(check: Callable) -> void:
	var ring := WarningArea.new()
	var shot := WarningArea.new()
	var start := Vector2(3, -1)
	var target := Vector2(-1, 2)
	ring.update_area(start, 2.5, 1.2, false, target, 0.25, 0.16)
	var disc: PlaneMesh = ring.get_child(0).mesh
	check.call(disc.size == Vector2(5, 5) and ring.position.x == 3 and ring.position.z == -1
		and ring.position.y > 0.16, "Der Ring liegt über der Stufe am Angriffsort")
	check.call(is_equal_approx(disc.material.get_shader_parameter("inner_radius"), 1.2)
		and disc.material.get_shader_parameter("radius") == 2.5,
		"Die Markierung erhält beide Grenzen des gefährlichen Rings")

	shot.update_area(start, 0.5, 0.0, true, target, 0.75, 0.0)
	var strip: PlaneMesh = shot.get_child(0).mesh
	var half: float = strip.material.get_shader_parameter("half_length")
	check.call(strip.size == Vector2(6, 1) and half == 2.5 and strip.material.get_shader_parameter("radius") == 0.5,
		"Die gespannte Linie lässt an beiden Enden Platz für die Rundung")
	var along := Vector2(shot.basis.x.x, shot.basis.x.z) * half
	var middle := Vector2(shot.position.x, shot.position.z)
	check.call((middle - along).is_equal_approx(start) and (middle + along).is_equal_approx(target),
		"Die Schusswarnung zeigt vom Angreifer zum Ziel")
	check.call(disc.material.get_shader_parameter("charge") == 0.25
		and strip.material.get_shader_parameter("charge") == 0.75,
		"Gleichzeitige Warnungen zeigen unabhängige Fortschritte")

	shot.update_area(target, 1.0, 0.0, false, start, 1.0, 0.0)
	check.call(strip.size == Vector2(2, 2) and strip.material.get_shader_parameter("half_length") == 0.0
		and strip.material.get_shader_parameter("inner_radius") == 0.0,
		"Beim Wechsel zum Nahkampf bleibt ein voller Kreis")
	ring.free()
	shot.free()
