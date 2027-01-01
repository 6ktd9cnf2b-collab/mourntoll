extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Inventory = preload("res://game/inventory.gd")
const Figure = preload("res://art/figure.gd")
const Loot = preload("res://game/loot.gd")
const Fighter = preload("res://game/fighter.gd")
const Weapon = preload("res://art/weapon.gd")
const DT := 1.0 / 60.0


func run(check: Callable) -> void:
	_trails(check)
	_grips(check)
	_rush_grips(check)
	var hero := Figure.new(false)
	for id: String in [""] + Loot.STRIKES.keys():
		hero.equip(id, "tower")
		for step in range(1, 5):
			hero.reset()
			hero.combo = step
			hero.follow_up = step % 2 == 0
			_strike(hero, id, check)
		_carry(hero, id, check)
		_chain(hero, id, check)
	for id: String in Loot.ONE_HANDED:
		if id in Loot.HEIRLOOMS:
			continue
		for handle in ["long", "short"]:
			hero.reset()
			hero.equip(id, "tower", handle)
			_strike(hero, id, check, handle)
	for id: String in Weapon.POLES:
		for distance: float in [1.55, 2.15]:
			_short_grip(hero, id, distance, check)
	var gnome := Figure.new(true, "gnome")
	hero.equip("dirk", "")
	check.call(gnome._weapon.mesh == hero._weapon.mesh and gnome._material != hero._material,
		"Grubengnom und Pilger teilen den Dolch mit eigenem Trefferlicht")
	gnome.free()
	_cancel(hero, check)
	_recoil(hero, check)
	hero.free()
	_interrupt(check)


func _trails(check: Callable) -> void:
	var trail := preload("res://art/weapon_trail.gd").new()
	check.call(trail.has_method("imbue"), "Die Spur folgt Waffe und Qualität")
	if trail.has_method("imbue"):
		for pair in [["dirk", "frost"], ["maul", "storm"], ["greataxe", "fire"], ["", "steel"]]:
			trail.imbue(pair[0], false)
			check.call(trail.element == pair[1], "Element für " + pair[0])
		trail.imbue("maul", true)
		check.call(trail.rare, "Seltener Fund verstärkt die Spur")
		trail.imbue("", false)
		check.call(not trail.rare and trail.element == "steel", "Ablegen entfernt den Effekt")
		trail.clash(Vector3.ZERO, Vector3.RIGHT)
		trail.advance(DT, 0.5)
		check.call(trail.mesh.get_surface_count() == 1
			and trail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() == 13 * 6,
			"Alle zwölf Funken und der reflektierte Pfeil teilen sich ein Netz mit 26 Dreiecken")
		trail.advance(1.0, -1.0)
		check.call(not trail.visible and trail.mesh.get_surface_count() == 0,
			"Nach dem Aufleuchten bleiben keine Funken stehen")
	trail.free()


func _strike(f: Figure, id: String, check: Callable, handle := "base") -> void:
	var stats: Dictionary = Fighter.HERO if not id else Loot.strike_for(id, handle)
	var tip: Vector3 = Vector3.FORWARD * (stats.reach - Weapon.grip_distance(id, handle))
	check.call(absf(f._weapon.mesh.get_aabb().position.z - tip.z) < 0.008,
		"Die exportierte Spitze trifft die Reichweite für %s %s" % [id, handle])
	var jump := 0.0
	var stretch := 0.0
	var held := true
	var previous: Array[Vector3] = []
	var near := INF
	var last := Vector3.ZERO
	var impact := ceili(stats.windup / DT - 0.00001)
	var travel_in := Vector3.ZERO
	var travel_out := Vector3.ZERO
	var count := ceili((stats.windup + stats.recovery) / DT)
	for i in count + 1:
		var t := i * DT
		var windup: float = t / stats.windup if i < impact else -1.0
		var recovery := clampf((t - stats.windup) / stats.recovery, 0, 1) if i >= impact else -1.0
		f.pose(DT, false, windup, recovery, false)
		var upper := f._hips.transform * f._chest.transform
		for j in 2:
			var arm := f._weapon_arm if j == 0 else f._off_arm
			var lower := f._forearms[j]
			var elbow := upper * lower.position
			if i:
				jump = maxf(jump, elbow.distance_to(previous[j]))
				previous[j] = elbow
			else:
				previous.append(elbow)
			stretch = maxf(stretch, absf(arm.basis.z.length() - 0.4))
			stretch = maxf(stretch, absf(lower.basis.z.length() - 0.4))
			if j == 0 or f._stance.two_handed:
				var grip := f._weapon.transform * (Vector3.FORWARD * j * f._stance.forward_grip)
				var axis := f._weapon.basis.z * (-1 if j == 0 else 1)
				held = held and f._fists[j].position.distance_to(grip) < 0.001 and f._fists[j].basis.x.dot(axis) > 0.999
		var point := upper * f._weapon.transform * tip
		if i == impact:
			var grip := f._chest.transform * f._weapon.transform
			check.call(grip.is_equal_approx(f._stance.grip(0, 1, -1, 0)),
				"Kontakt im ersten Erholungsbild · %s · Schlag %d" % [id, maxi(f.combo, 1)])
			var mesh_tip := 0.0
			for vertex in f._weapon.mesh.get_faces():
				mesh_tip = maxf(mesh_tip, -(upper * f._weapon.transform * vertex).z)
			check.call(absf(mesh_tip - stats.reach) < 0.22, "Waffenmodell beim Treffer mit %s %s" % [id, handle])
			travel_in = point - last
		if i == impact + 1:
			travel_out = point - last
		last = point
		var face := f._wardrobe.neck.transform * (Vector3.UP * 0.15)
		var along := Geometry3D.get_closest_point_to_segment(face,
			f._weapon.position, f._weapon.transform * tip)
		near = minf(near, face.distance_to(along))
	var label := id + " " + handle if id else "Startklinge"
	label += " · Schlag %d" % maxi(f.combo, 1)
	check.call(held, "Finger und Daumen am Heft · " + label)
	check.call(jump < 0.25, "%s ohne Ellenbogensprung (%.3f m)" % [label, jump])
	check.call(stretch < 0.001, "%s behält beide Armlängen (%.3f m)" % [label, stretch])
	check.call(near > 0.17, "%s bleibt vor dem Gesicht (%.3f m)" % [label, near])
	if f.combo > 1:
		return
	if id not in Weapon.POLES:
		check.call(travel_in.dot(travel_out) > 0.0001, label + " schwingt durch den Treffer")
	else:
		check.call(travel_in.z < -0.02 and travel_out.z > 0.0, label + " stößt zu und zieht zurück")


func _carry(hero: Figure, id: String, check: Callable) -> void:
	hero.reset(true)
	var mesh := hero._weapon.mesh
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if id == "firewhip":
		points = mesh.surface_get_blend_shape_arrays(0)[8][Mesh.ARRAY_VERTEX]
	var height := INF
	var near := INF
	for frame in 60:
		hero.pose(DT, true, -1.0, -1.0, false)
		if frame % 4:
			continue
		var weapon := hero._weapon.transform
		var world := hero._hips.transform * hero._chest.transform * weapon
		var head := weapon.affine_inverse() * (hero._wardrobe.neck.transform * (Vector3.UP * 0.15))
		var y := world.basis.transposed().y
		for point in points:
			near = minf(near, head.distance_squared_to(point))
			height = minf(height, world.origin.y + y.dot(point))
	check.call(near > 0.19 * 0.19 and height > 0.05, "Beim Tragen bleiben Kopf und Boden frei · " + id)


func _short_grip(hero: Figure, id: String, distance: float, check: Callable) -> void:
	hero.reset()
	hero.equip(id, "tower")
	hero.target_distance = distance
	var label := "%s gegen ein Ziel in %.2f m Entfernung" % [id, distance]
	var tip: Vector3 = Vector3.FORWARD * (Loot.STRIKES[id].reach - Weapon.grip_distance(id))
	var held := true
	for i in 41:
		var phase := i / 20.0
		hero.pose(DT, false, phase if i <= 20 else -1.0, phase - 1.0, false)
		var weapon := hero._weapon.transform
		for j in 2:
			var hand := hero._forearms[j].transform * Vector3.FORWARD
			var local := weapon.affine_inverse() * hand
			held = held and Vector2(local.x, local.y).length() < 0.001 and local.z > tip.z + 0.54
		if i == 20:
			var point := hero._hips.transform * hero._chest.transform * weapon * tip
			check.call(absf(point.x) < 0.15 and absf(point.z + distance) < 0.14,
				"Verkürzter Stoß mit " + label)
	check.call(held, "Beide Hände entlang des Schafts bei " + label)


func _chain(hero: Figure, id: String, check: Callable) -> void:
	hero.reset()
	hero.pose(0.0, false, -1.0, -1.0, false)
	var ready := _head(hero)
	var stats: Dictionary = Loot.STRIKES[id] if id else Fighter.HERO
	var prepared := INF
	var jump := 0.0
	var near := INF
	var reach: float = stats.reach - Weapon.grip_distance(id)
	hero.chaining = true
	for step in [1, 2, 3, 4, 1]:
		hero.follow_up = step % 2 == 0
		hero.combo = step
		var before := _head(hero)
		var impact := ceili(stats.windup / DT - 0.00001)
		for i in ceili((stats.windup + stats.recovery) / DT - 0.00001):
			var t := i * DT
			hero.pose(DT, false, t / stats.windup if i < impact else -1.0,
				(t - stats.windup) / stats.recovery if i >= impact else -1.0, false)
			if i == 0:
				jump = maxf(jump, before.distance_to(_head(hero)))
			var grip := hero._weapon.transform
			var face := hero._wardrobe.neck.transform * (Vector3.UP * 0.15)
			var along := Geometry3D.get_closest_point_to_segment(face,
				grip.origin, grip * (Vector3.FORWARD * reach))
			near = minf(near, face.distance_to(along))
		prepared = minf(prepared, ready.distance_to(_head(hero)))
	var label: String = Loot.NAMES[id] if id else "Startklinge"
	check.call(prepared > 0.12 and jump < 0.13,
		"%s führt direkt zum nächsten Hieb (Vorlage %.3f m, Übergang %.3f m)" % [label, prepared, jump])
	check.call(near > 0.17, "%s hält die Kapuze auch in der Schlagfolge frei (%.3f m)" % [label, near])
	hero.chaining = false
	hero.combo = 0
	var before := _head(hero)
	hero.pose(DT, false, -1.0, -1.0, false)
	check.call(before.distance_to(_head(hero)) < 0.22, label + " löst die Folge ohne Sprung")
	for i in 12:
		hero.pose(DT, false, -1.0, -1.0, false)
	check.call(_head(hero).distance_to(ready) < 0.001, label + " kehrt nach dem Abbruch in die Deckung zurück")


func _cancel(hero: Figure, check: Callable) -> void:
	hero.reset()
	hero.equip("maul", "")
	hero.pose(DT, false, 0.55, -1, false)
	var high := _head(hero)
	hero.pose(DT, true, -1, -1, false)
	check.call(_head(hero).distance_to(high) < 0.25, "Beim Loslaufen bleibt der Hammer in Bewegung")
	hero.pose(DT, true, -1, -1, false)
	var partial := _head(hero)
	hero.pose(DT, false, -1, -1, false)
	check.call(_head(hero).distance_to(partial) < 0.35, "Auch nach nur zwei Lauftakten sinkt der Hammer stetig")
	for i in 12:
		hero.pose(DT, false, -1, -1, false)
	check.call(_head(hero).y < high.y - 0.5, "Beim Loslaufen sinkt der Hammer in die Laufhaltung")


func _recoil(hero: Figure, check: Callable) -> void:
	hero.equip("maul", "")
	var nearest := INF
	for i in 16:
		hero.reset()
		hero.pose(10 * DT, false, 10.0 / 24, -1, false)
		hero.hit(Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0), &"heavy")
		hero.pose(3 * DT, false, 13.0 / 24, -1, false)
		var face := hero._wardrobe.neck.transform * (Vector3.UP * 0.15)
		var point := Geometry3D.get_closest_point_to_segment(face,
			hero._weapon.position, hero._weapon.transform * Vector3.FORWARD)
		nearest = minf(nearest, face.distance_to(point))
	check.call(nearest > 0.23, "Kapuze bleibt beim Gegentreffer vom Hammer frei (%.3f m)" % nearest)
	hero.reset()
	hero.hit(Vector3.RIGHT, &"heavy")
	hero.pose(0.048, false, -1, -1, false)
	var right := hero._chest.rotation.z
	hero.hit(Vector3.LEFT, &"thrust")
	hero.pose(0.048, false, -1, -1, false)
	var left := hero._chest.rotation.z
	check.call(right < 0 and left > 0 and absf(right) > left, "Richtung und Gewicht des Gegentreffers")
	hero.pose(0.2, false, -1, -1, false)
	check.call(is_zero_approx(hero._chest.rotation.z), "Nach dem Gegentreffer wieder im Gleichgewicht")


func _head(f: Figure) -> Vector3:
	return f._hips.transform * f._chest.transform * f._weapon.transform * (Vector3.FORWARD * 0.97)


func _interrupt(check: Callable) -> void:
	var foe := Figure.new(true)
	var rest := _head(foe)
	foe.pose(DT, false, 0.68, -1, false)
	var high := _head(foe)
	foe.interrupt()
	foe.pose(DT, false, -1, 0.015, false)
	check.call(_head(foe).distance_to(high) < 0.1, "Bannschlag bricht den Hammer vor dem Zuschlagen ab")
	foe.pose(0.36, false, -1, 0.34, false)
	check.call(_head(foe).distance_to(rest) < 0.01, "Nach dem Bannschlag zurück in Deckung")
	foe.free()
	var archer := Figure.new(true, "archer")
	archer.pose(DT, false, 59.0 / 60.0, -1, false)
	archer.interrupt()
	archer.pose(0.16, false, -1, 0.1, false)
	check.call(not archer._arrow.visible, "Kein erneutes Spannen des Bogens beim späten Abbruch")
	archer.free()


func _grips(check: Callable) -> void:
	var item := Loot.make("cleaver")
	var pack := Inventory.new()
	for choice in ["base", "long", "short"]:
		item.fit_grip(choice)
		pack.pickup(item)
		pack.equip(item)
		var game := Encounter.new()
		pack.apply_to(game.hero)
		game.hero_pos = Vector2(-4, 1)
		game.warden_pos = Vector2(0, 1)
		game.warden.windup = 4.0
		game.warden.begin_attack()
		game.attack()
		var start := game.warden.hp
		for i in 120:
			game.advance(DT)
			if game.warden.hp < start:
				break
		var distance := game.hero_pos.distance_to(game.warden_pos)
		check.call(start - game.warden.hp == pack.damage() and game.hero.in_reach(distance)
			and distance > item.reach() - Encounter.HERO_SPEED * DT,
			"Annäherung und erster Treffer mit Spalter: %s bei %.3f m" % [choice, distance])
		pack.drop(item)


func _rush_grips(check: Callable) -> void:
	var game := Encounter.new()
	game.warden_pos = game.hero_pos + Vector2.UP
	game.warden.hp = 1000
	game.warden.windup = 12.0
	game.attack()
	game.advance(0.05)
	for i in 5:
		game._add_enemy("gnome", Vector2(6, 6))
		game.enemies.back().fighter.take_damage(999)
	game.advance(game.hero.windup - 0.051)
	check.call(game.warden.hp == 1000, "Der fünfte Sieg beschleunigt keinen laufenden Hieb")
	game.advance(0.001)
	game.stop_actions()
	game.advance(game.hero.recovery)
	for grip in ["long", "short"]:
		var strike := Loot.strike_for("cleaver", grip)
		game.hero.set_attack(20, strike)
		game.attack()
		game.advance(strike.windup / 1.15 * 0.5)
		check.call(is_equal_approx(game.hero.progress(), 0.5), "Halbe Pose im Blutrausch · " + grip)
		game.advance(strike.windup / 1.15 * 0.5)
		game.stop_actions()
		game.advance(strike.recovery / 1.15)
		check.call(game.hero.phase == Fighter.Phase.IDLE and game.hero.recovery == strike.recovery,
			"Griff bestimmt Erholung und behält seinen Grundwert · " + grip)
