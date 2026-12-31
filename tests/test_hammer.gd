extends RefCounted

const Figure = preload("res://art/figure.gd")
const Enemy = preload("res://game/enemy.gd")
const Stance = preload("res://art/stance.gd")


func run(check: Callable) -> void:
	for kind: String in ["warden", "boss"]:
		var foe := Figure.new(true, kind)
		check.call(foe._weapon != null and foe._forearms.size() == 2, "Eigene Hammergelenke für " + kind)
		if foe._weapon and foe._forearms.size() == 2:
			if kind == "boss":
				var left := foe._weapon.get_child(0) as MeshInstance3D
				var right := foe._weapon.get_child(1) as MeshInstance3D
				check.call(left.mesh == right.mesh and left.position.x == -right.position.x
					and left.material_override != right.material_override,
					"Die beiden Glutflächen des Hammers sind getrennt steuerbar")
			_motion(foe, check)
			for distance: float in [1.15, 1.45, 1.75]:
				_close(foe, distance, check)
			foe.reset()
			foe.target_distance = Enemy.STATS[kind].reach
			_motion(foe, check)
		foe.free()


func _close(foe: Figure, distance: float, check: Callable) -> void:
	foe.reset()
	foe.target_distance = distance
	var head := Vector3.FORWARD * (1.05 if foe.kind == "boss" else 0.97)
	var label := "%s bei %.2f m" % [foe.kind, distance]
	var outside := true
	var held := true
	for tick in 51:
		foe.pose(0.01, false, tick / 50.0, -1.0, false)
		held = held and _connected(foe)
		if tick < 36:
			var high := _weapon(foe) * head
			outside = outside and (high.x < -1.2 or high.y > 2.45)
	check.call(held and outside, "Hammer bleibt beim Anheben außen für " + label)
	var impact := _weapon(foe) * head
	check.call(absf(impact.x) < 0.23 and absf(impact.z + distance) < 0.24
		and impact.y > 1.1 and impact.y < 1.6, "Oberkörper getroffen für " + label)
	foe.pose(0, false, -1, 0, false)
	check.call((_weapon(foe) * head).is_equal_approx(impact), "Kontakt beim Phasenwechsel für " + label)
	foe.pose(0, false, -1, 0.18, false)
	var bounce := _weapon(foe) * head
	check.call(_connected(foe) and bounce.y > impact.y + 0.08 and bounce.z > impact.z,
		"Hammer prallt vom Ziel ab für " + label)


func _motion(foe: Figure, check: Callable) -> void:
	var name := foe.kind
	var head := Vector3.FORWARD * (1.05 if name == "boss" else 0.97)
	var vertices: PackedVector3Array = foe._weapon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ground := INF
	var connected := true
	for tick in 101:
		var phase := tick / 50.0
		foe.pose(0.01, false, phase if phase <= 1 else -1, phase - 1, false)
		connected = connected and _connected(foe)
		var frame := _weapon(foe)
		var bottom := INF
		for vertex in vertices:
			bottom = minf(bottom, (frame * vertex).y)
		ground = minf(ground, bottom)
		if tick == 34:
			var high := frame * head
			check.call(high.y > foe.height and (high.x < -1.6) == (name == "boss"),
				"Überkopf beim Hüter und weit seitlich beim Erzgießer für " + name)
		if tick == 50:
			var tip := 0.0
			for vertex in vertices:
				tip = maxf(tip, -(frame * vertex).z)
			check.call(bottom < 0.12 and absf((frame * head).x) < 0.23
				and absf(tip - Enemy.STATS[name].reach) < 0.15, "Treffer vor den Füßen des Ziels für " + name)
	check.call(ground >= -0.01 and connected, "Bodenfreiheit, Griff und feste Armlängen für " + name)
	foe.pose(0, false, -1, 0, false)
	var impact := _weapon(foe) * head
	foe.pose(0, false, -1, 0.18, false)
	var rebound := _weapon(foe) * head
	check.call(rebound.x > impact.x and rebound.y > impact.y + 0.08, "Nachschwingen für " + name)
	for phase: float in [0.7, 0.87]:
		foe.hit(Vector3.BACK, &"heavy")
		foe.pose(0.048, false, phase, -1, false)
		check.call(_connected(foe), "Keine überstreckten Arme bei Gegentreffer für " + name)


func _weapon(foe: Figure) -> Transform3D:
	return foe.transform * foe._hips.transform * foe._chest.transform * foe._weapon.transform


func _connected(foe: Figure) -> bool:
	for i in 2:
		var arm := foe._weapon_arm if i == 0 else foe._off_arm
		var lower := foe._forearms[i]
		if not (arm.transform * Vector3.FORWARD).is_equal_approx(lower.position):
			return false
		if (not is_equal_approx(arm.basis.z.length(), Stance.ARM_LENGTH)
				or not is_equal_approx(lower.basis.z.length(), Stance.ARM_LENGTH)):
			return false
	return (foe._forearms[0].transform * Vector3.FORWARD).is_equal_approx(foe._weapon.position)
