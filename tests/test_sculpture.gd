extends RefCounted

const Figure = preload("res://art/figure.gd")


func run(check: Callable) -> void:
	var hero := Figure.new(false)
	var second := Figure.new(false)
	# Die Beinlänge ist der Abstand zwischen Sohle und Hüftgelenk.
	check.call(hero._hips.position.y / hero.height > 0.45, "Beinlänge des Pilgers passt zum erwachsenen Körper")
	check.call(hero._hood.mesh.get_aabb().size.x < 0.36, "Kapuze folgt dem Kopf")
	check.call(hero._chest.mesh == second._chest.mesh and hero._material != second._material,
		"Gleiches Netz, unabhängige Trefferreaktion")
	var arrays: Array = hero._chest.mesh.surface_get_arrays(0)
	var finishes := {}
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
			finishes[uv] = true
	check.call(finishes.size() >= 3, "Stoff, gegerbtes Leder und blankes Metall tragen eigene Materialwerte")
	hero.hit()
	hero.pose(0.01, false, -1.0, -1.0, false)
	check.call(hero._material.get_shader_parameter("flash") > 0.0
		and second._material.get_shader_parameter("flash") == 0.0,
		"Ein Treffer beleuchtet nur die getroffene Figur")
	var mail := Figure.new(true, "warden")
	check.call(mail._chest.mesh != hero._chest.mesh and mail._weapon_arm.mesh != mail._off_arm.mesh,
		"Geteilte Netze unterscheiden Figur und Waffenhand")
	var gnome := Figure.new(true, "gnome")
	var vampire := Figure.new(true, "vampire")
	for i in 2:
		check.call(gnome._forearms[i].mesh == hero._forearms[i].mesh
			and gnome._forearms[i].material_override != hero._forearms[i].material_override,
			"Panzerhandschuhe teilen ihre Form und blitzen getrennt")
		check.call(vampire._legs[i].mesh == hero._legs[i].mesh
			and vampire._boots[i].mesh == hero._boots[i].mesh
			and gnome._feet[i].mesh == hero._feet[i].mesh,
			"Hüfte, Knie und Knöchel greifen auf gemeinsame Beinmodelle zu")
	gnome.free()
	vampire.free()
	mail.free()
	hero.free()
	second.free()
	_bow(check)
	_weapons(check)


func _weapons(check: Callable) -> void:
	for role: String in ["lancer", "mage", "cantor", "stalker", "archer"]:
		var f := Figure.new(true, role)
		var title := role.capitalize()
		check.call(f._cloak.name == title + "Mantle" and f._chest.has_node(title + "Gear"),
			"Getrennt schwingender Mantel neben der Ausrüstung für " + role)
		if role in ["lancer", "mage", "cantor"]:
			check.call(f._weapon.get_parent() == f._weapon_arm and f._weapon.position == Figure.GRIP
				and f._weapon.mesh.get_aabb().has_point(Vector3.ZERO),
				"Schaft am Griffpunkt für " + role)
		elif role == "stalker":
			f.pose(0.0, false, 0.75, -1.0, false)
			check.call(f._orb.visible and f._orb.material_override != f._material,
				"Der Kristall hat sein eigenes Licht während der Beschwörung")
			f.pose(0.0, false, -1.0, 1.0, false)
			check.call(not f._orb.visible, "In der Erholung verschwindet der Kristall")
		else:
			check.call(f._weapon_arm.has_node("Bow") and f._string.get_parent() == f._weapon_arm
				and f._arrow.get_parent() == f._weapon_arm,
				"Sehne und Pfeil bewegen sich am selben Bogen unabhängig")
		f.free()


func _bow(check: Callable) -> void:
	var archer := Figure.new(true, "archer")
	var contact := true
	var longest := 0.0
	var shortest := INF
	var nearest := INF
	var aligned := true
	for phase in 3:
		for i in 101:
			var t := i * 0.01
			archer.pose(0.0042, false, t if phase == 0 else -1.0, t if phase == 1 else -1.0, phase == 2)
			var length := archer._forearm.basis.z.length()
			longest = maxf(longest, length)
			shortest = minf(shortest, length)
			if phase == 2:
				continue
			var hand := archer._off_arm.transform * (archer._forearm.transform * Vector3.FORWARD)
			var nock := archer._string.transform * (Vector3.BACK * 0.5)
			contact = contact and nock.is_equal_approx(archer._arrow.position)
			contact = contact and hand.is_equal_approx(archer._weapon_arm.transform * nock)
			nearest = minf(nearest, -hand.z)
			if phase == 0 and i in [64, 75, 84]:
				var aim := archer._chest.basis * archer._weapon_arm.basis * archer._arrow.basis
				aligned = aligned and archer._arrow.visible and aim.z.dot(Vector3.BACK) > 0.995
	check.call(nearest > 0.21, "Die Zughand bleibt mit dem Handschuh vor dem Brustpanzer")
	check.call(shortest >= 0.34 and longest <= 0.43 and longest - shortest < 0.001,
		"Die Länge des Unterarms bleibt beim Spannen und Fallen konstant")
	check.call(contact, "Pfeil und Zughand bleiben bis zum Lösen an der Sehnenmitte")
	check.call(aligned and not archer._arrow.visible, "Der Pfeil zielt nach vorn und verschwindet nach dem Schuss")
	archer.free()
