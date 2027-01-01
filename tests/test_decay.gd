extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Descent = preload("res://game/descent.gd")


# Im Headless-Lauf sind die Transformationen nur vor dem Bündeln lesbar.
class Probe extends Crypt:
	var brackets: Array[Transform3D] = []
	var bowls: Array[Transform3D] = []
	var chips: Array[Transform3D] = []

	func _model(source: PackedScene, part: StringName, at: Vector3,
			frame := Basis.IDENTITY, tint := Color.WHITE) -> void:
		match part:
			&"Holder": brackets.append(Transform3D(frame, at))
			&"Brazier": bowls.append(Transform3D(frame, at))
			&"Rubble": chips.append(Transform3D(frame, at))
		super(source, part, at, frame, tint)

	func enter(plan: Descent.Dungeon, value: int, depth: int, floor_no := 0, arena := false) -> void:
		brackets.clear()
		bowls.clear()
		chips.clear()
		var entry := Descent.Dungeon.ENTRY
		build(plan.room(entry), value, plan.stairs(entry), false, depth, false, floor_no, arena)


func run(check: Callable) -> void:
	var vault := Probe.new()
	var run := Descent.new(1873)
	for depth in 3:
		var plan := run.floors[depth].plan
		vault.enter(plan, 1873, depth)
		_sconces(vault, check)
		_damage(vault, check)
		var first := vault.brackets.duplicate()
		var fires := vault.braziers.duplicate()
		var chips := vault.chips.duplicate()
		vault.enter(plan, 1874, depth)
		check.call(first != vault.brackets and chips != vault.chips, "Andere Schäden bei neuem Seed")
		vault.enter(plan, 1873, depth)
		check.call(first == vault.brackets and fires == vault.braziers and chips == vault.chips,
			"Bei der Rückkehr liegen Bruchstücke und erloschene Schalen wieder am selben Ort")
	vault.enter(run.floors[1].plan, 42, 1, 39)
	check.call(vault.braziers.is_empty(), "Auf Schachtebene 39 wirbelt keine Glut auf")
	vault.enter(run.floors[0].plan, 42, 0, 0, true)
	check.call(not vault._masonry.get_shader_parameter("decay") and vault.brackets.all(
		func(t: Transform3D): return t.basis.y.is_equal_approx(Vector3.UP)),
		"Die Arena behält ihre Beleuchtung und Oberfläche")
	vault.free()


func _sconces(vault: Probe, check: Callable) -> void:
	var burning := 0
	var tilted := 0
	for bracket in vault.brackets:
		check.call(bracket in vault.bowls, "Halter und Schale kippen gemeinsam um den Wandbeschlag")
		if bracket.basis.y.angle_to(Vector3.UP) > 0.2:
			tilted += 1
		var lit := bracket.origin in vault.braziers
		if lit:
			burning += 1
		var glow := false
		for light in vault._fires:
			if light.position.distance_to(bracket.origin) < 0.5:
				glow = true
		check.call(lit == glow, "Nur eine brennende Wandschale wirft Licht und Funken")
	check.call(burning > 0 and burning < vault.brackets.size(), "Brennende und kalte Wandschalen")
	check.call(tilted > 0 and tilted < vault.brackets.size(), "Schiefe und gerade Wandhalter")
	check.call(vault._fires.size() <= 8, "Auch mit Wandfeuern bleibt das Lichtbudget gewahrt")


func _damage(vault: Probe, check: Callable) -> void:
	var cracks = vault._masonry.get_shader_parameter("fissures")
	check.call(cracks is Texture2D and vault._cover.get_shader_parameter("fissures") == cracks
		and (not vault._slate or vault._slate.get_shader_parameter("fissures") == cracks),
		"Dieselbe Bruchstruktur auf Boden, Mauern und Deckung")
	var piece := vault.Models.mesh(vault.HALLS, "Rubble").get_aabb()
	var top := -INF
	for chip in vault.chips:
		var p := Vector2(chip.origin.x, chip.origin.z)
		if p.length() < 5.0:
			top = maxf(top, (chip * piece).end.y)
	check.call(top > 0 and top < 0.02, "Splitter in der Hallenmitte bleiben unter dem Standring")
