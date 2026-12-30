extends RefCounted

const Wardrobe = preload("res://art/wardrobe.gd")
const Stance = preload("res://art/stance.gd")
const Weapon = preload("res://art/weapon.gd")
const Armor = preload("res://art/armor.gd")
const ROLES := {
	"skeleton_sword": "Bone", "skeleton_axe": "Bone", "skeleton_pike": "Bone",
	"gnome": "Gnome", "troll": "Troll", "vampire": "Vampire",
}
const WEAPONS := {
	"skeleton_sword": "bronze", "skeleton_axe": "greataxe", "skeleton_pike": "pike",
	"gnome": "dirk", "troll": "maul",
}


static func build(f) -> void:
	var role: String = ROLES[f.kind]
	f._material.set_shader_parameter("weathered", true)
	f._trim = f.GOLD
	f._chest = Wardrobe.attach(f._hips, role + "Body", f._material)
	f._head = Wardrobe.attach(f._chest, role + "Head", f._material)
	f._head.position = Wardrobe.NECK
	match role:
		"Bone":
			f._head.scale = Vector3.ONE * 1.12
			_eyes(f, Vector3(0.048, 0.15, -0.143), Color("ff6223"))
			if f.kind != "skeleton_sword":
				var helm := "HornHelm" if f.kind == "skeleton_axe" else "SpireHelm"
				Wardrobe.attach(f._head, helm, f._material)
		"Gnome":
			f.scale = Vector3(0.81, 0.58, 0.8)
			f._head.scale = Vector3(1.81, 1.95, 1.69)
			f._head.position = Vector3(0, 0.526, -0.078)
			_eyes(f, Vector3(0.032, 0.154, -0.101), Color("ffb138"))
		"Troll":
			f.scale = Vector3(1.85, 1.49, 1.36)
			f._head.position = Vector3(0, 0.558, -0.255)
			f._head.scale = Vector3.ONE * 1.13
			_eyes(f, Vector3(0.078, 0.156, -0.172), Color("ff9324"))
		"Vampire":
			f.scale = Vector3(1.04, 1.1, 1.08)
			f._head.scale = Vector3.ONE * 1.32
			f._head.position = Vector3(0, 0.613, -0.059)
			_eyes(f, Vector3(0.033, 0.152, -0.104), Color("ff2338"))
			f._cloak = Wardrobe.attach(f._chest, "VampireMantle", f._material)
			f._cloak.position = Vector3(0, 0.57, 0.13)
	_limbs(f, role)
	if f.kind == "vampire":
		return
	f.weapon_id = WEAPONS[f.kind]
	f._stance = Stance.new(f.weapon_id)
	if f.kind == "troll":
		f._stance.fit_club()
		f._weapon = Wardrobe.attach(f._chest, "TrollClub", f._material)
	else:
		f._weapon = f._joint(f._chest, Vector3.ZERO, Weapon.build.bind(f, f.weapon_id))
	if f.kind == "skeleton_sword":
		f.armor_id = "buckler"
		f._worn = f._joint(f._chest, Vector3.ZERO, Armor.build.bind(f, f.armor_id))


static func _eyes(f, offset: Vector3, color: Color) -> void:
	for side: int in [-1, 1]:
		f._glow(f._head, offset * Vector3(side, 1, 1), Vector3(0.028, 0.014, 0.014), color)


static func _limbs(f, role: String) -> void:
	if role in ["Gnome", "Vampire"]:
		f._trousers()
	for side: int in [-1, 1]:
		if role in ["Bone", "Troll"]:
			var thigh := Wardrobe.attach(f._hips, role + "Thigh", f._material)
			thigh.position = Vector3(0.118 * side, 0, 0.086 * side)
			var shin := Wardrobe.attach(thigh, role + "Shin", f._material)
			shin.position = Vector3(0, -0.415, -0.05)
			var foot := Wardrobe.attach(shin, role + "Foot", f._material)
			foot.position = Vector3(0, -0.397, 0.055)
			f._legs.append(thigh)
			f._boots.append(shin)
			f._feet.append(foot)
		var arm: MeshInstance3D
		if role == "Gnome":
			arm = f._joint(f._chest, Vector3.ZERO, f._sleeve.bind(side))
			f._forearms.append(f._joint(f._chest, Vector3.ZERO, f._gauntlet.bind(side)))
		else:
			arm = Wardrobe.attach(f._chest, role + "Arm", f._material)
			f._forearms.append(Wardrobe.attach(f._chest, role + "Hand", f._material))
		arm.position = Vector3(0.26 * side, 0.545, 0)
		if side < 0:
			f._weapon_arm = arm
		else:
			f._off_arm = arm


static func drain(f, stride: float, lift: float, fatigue: float) -> void:
	f._cloak.set_blend_shape_value(0, (0.12 + 0.88 * lift) * (1.0 - f._fall))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var arm: Node3D = f._weapon_arm if i == 0 else f._off_arm
		var hand := Vector3(side * 0.48, 0.21, -0.39 - side * stride * 0.15)
		hand = hand.lerp(Vector3(0.86 * side, 0.82, -0.36), lift)
		hand = hand.lerp(Vector3(0.15 * side, 0.46, -0.74), fatigue)
		Stance.reach(arm, f._forearms[i], hand.lerp(Vector3(0.62 * side, 0.12, -0.05), f._fall))
