extends Node3D

signal footfall

const Calling = preload("res://game/calling.gd")
const Weapon = preload("res://art/weapon.gd")
const Armor = preload("res://art/armor.gd")
const Hammer = preload("res://art/hammer.gd")
const Stance = preload("res://art/stance.gd")
const Sculpture = preload("res://art/sculpture.gd")
const Models = preload("res://art/models.gd")
const GUARD_GEAR = preload("res://art/guard_gear.glb")
const BODIES = preload("res://art/bodies.glb")
const Wardrobe = preload("res://art/wardrobe.gd")
const Anatomy = preload("res://art/anatomy.gd")
const Collapse = preload("res://art/collapse.gd")
const Bestiary = preload("res://art/bestiary.gd")
const Moth = preload("res://art/moth.gd")
const Guardian = preload("res://art/guardian.gd")
const Gait = preload("res://art/gait.gd")
const Fighter = preload("res://game/fighter.gd")
const WeaponTrail = preload("res://art/weapon_trail.gd")
const IVORY := Color("cbbfa4")
const RUST := Color("5b2920")
const DARK := Color("231f1e")
const STEEL := Color("535b64")
const GOLD := Color("b78c5c")
const BRONZE := Color("815b3a")
const ASH := Color("795239")
const JADE := Color("8bddb6")
const SILVER := Color("a6adb6")
const LEATHER := Color("4a3123")
const FUR := Color("655d56")
const SHADOW_LAYER := Wardrobe.SHADOW_LAYER
const HEIGHTS := {
	"hero": 1.89, "warden": 2.31, "archer": 2.03, "lancer": 2.44,
	"mage": 2.52, "cantor": 2.40, "stalker": 2.03, "hound": 1.25, "boss": 3.04,
	"skeleton_sword": 1.92, "skeleton_axe": 1.98, "skeleton_pike": 1.95,
	"gnome": 1.36, "troll": 2.73, "vampire": 2.18, "stag": 3.64, "owl": 2.71, "moth": 2.64,
}
const ELBOW := Vector3(0.06, -0.15, -0.31)
const GRIP := Vector3(0, -0.39, -0.27)

var crest: MeshInstance3D
var _calling := Calling.PILGRIM
var anatomy: Anatomy
var _remains: Collapse
var kind: String
var height: float
var _material := Sculpture.raiment()
static var _meshes := {}
var _sculpture := Sculpture.new()
var _hips := Node3D.new()
var _chest: Node3D
var _head: Node3D
var _cloak: Node3D
var _weapon_arm: Node3D
var _off_arm: Node3D
var _weapon: MeshInstance3D
var _worn: MeshInstance3D
var _wardrobe: Wardrobe
var _feet: Array[Node3D] = []
var _hood: MeshInstance3D
var follow_up := false
var combo := 0
var chaining := false
var bright := true
var rare_weapon := false
var death_mode := -1
var guard := 0.0
var sprint := 0.0
var deflection := 0.0
var shuffle := Vector2.ZERO
var trail: WeaponTrail
var _first: Stance
var _second: Stance
var _stance: Stance:
	get: return _second if follow_up and _second else _first
	set(value): _first = value
var _next_stance: Stance
var _lead := 0.0
var _peaceful := false
var _forearms: Array[Node3D] = []
var weapon_id := ""
var weapon_grip := "base"
var armor_id := ""
var _legs: Array[Node3D] = []
var _boots: Array[Node3D] = []
var _string: Node3D
var _arrow: Node3D
var _forearm: Node3D
var _orb: Node3D
var _jaw: Node3D
var _tail: Node3D
var _time := 0.0
var _guardian: Guardian
var _moth: Moth
var _gait := Gait.new()
var target_distance := INF
var _windup := -1.0
var _interrupted := false
var _relax := 0.0
var _impulse := Vector3.ZERO
var _recoil := 0.0
var _flash := -1.0
var _backlight := -1.0
var _trail_bright := true
var _fall := 0.0


func _init(is_warden: bool, enemy_kind := "warden", grouped := false) -> void:
	kind = enemy_kind if is_warden else "hero"
	height = HEIGHTS[kind]
	add_child(_hips)
	if kind == "hound":
		_hound()
	elif kind == "moth":
		_moth = Moth.new(self)
	elif kind in ["stag", "owl"]:
		_guardian = Guardian.new(self)
	elif kind in Bestiary.ROLES:
		Bestiary.build(self, grouped)
		if kind == "gnome":
			_second = Stance.new(weapon_id, true)
	else:
		_humanoid()
	pose(0.0, false, -1.0, -1.0, false)


# Geteiltes Blender-Netz mit eigener Trefferreaktion und individuellem Gelenk.
func _part(parent: Node3D, title: String, pivot := Vector3.ZERO, library: PackedScene = BODIES) -> MeshInstance3D:
	var joint := Models.place(parent, library, title, pivot, Basis.IDENTITY, _material)
	joint.layers = SHADOW_LAYER
	return joint


func _trousers() -> void:
	for side: int in [-1, 1]:
		var leg := _part(_hips, "Thigh", Vector3(0.118 * side, 0, 0.086 * side))
		_legs.append(leg)
		_boots.append(_part(leg, "Boot", Vector3(0, -0.415, -0.05)))
		_feet.append(_part(_boots[-1], "Foot", Vector3(0, -0.397, 0.055)))


func _gear(parent: Node3D, title: String, pivot := Vector3.ZERO) -> MeshInstance3D:
	return _part(parent, title, pivot, GUARD_GEAR)


func _humanoid() -> void:
	match kind:
		"warden":
			scale = Vector3(1.34, 1.11, 1.2)
		"boss":
			scale = Vector3(1.72, 1.31, 1.55)
		"lancer":
			scale = Vector3(1.12, 1.075, 1.1)
		"mage":
			scale = Vector3(1.14, 1.08, 1.14)
		"cantor":
			scale = Vector3(1.05, 1.0, 1.05)
	_trousers()
	_chest = _part(_hips, kind.capitalize() + "Body")
	if kind in Wardrobe.SETS:
		_wardrobe = Wardrobe.new(_chest, kind, _material)
		_cloak = _wardrobe.cloak
		_weapon_arm = _part(_chest, "RightSleeve", Vector3(-0.26, 0.545, 0))
		_off_arm = _part(_chest, "LeftSleeve", Vector3(0.26, 0.545, 0))
		for hand in ["RightGauntlet", "LeftGauntlet"]:
			_forearms.append(_part(_chest, hand))
		if kind == "hero":
			_hood = _wardrobe.hood
			equip("", "")
			return
		_weapon = _gear(_chest, "ForgeHammer" if kind == "boss" else "WardHammer")
		if kind == "boss":
			for side: int in [-1, 1]:
				_glow(_weapon, Vector3(side * 0.37, 0, -1.05),
					Vector3(0.025, 0.14, 0.14), Color("ff5718"), "Ember")
		_glow_eyes()
		return
	_gear(_chest, kind.capitalize() + "Gear")
	_cloak = _gear(_chest, kind.capitalize() + "Mantle", Vector3(0, 0.565, 0.128))
	Wardrobe.attach(_chest, "Revenant", _material).position = Wardrobe.NECK
	_glow_eyes()
	_weapon_arm = _part(_chest, kind.capitalize() + "Right", Vector3(-0.26, 0.545, 0))
	_off_arm = _part(_chest, kind.capitalize() + "Left", Vector3(0.26, 0.545, 0))
	if kind in ["mage", "stalker", "cantor"]:
		for arm in [_weapon_arm, _off_arm]:
			_gear(arm, "Cuff" if kind == "cantor" else "Claws")
	match kind:
		"archer":
			_gear(_weapon_arm, "Bow")
			_string = _gear(_weapon_arm, "String", Vector3(0.28, 0, -0.54))
			_arrow = _gear(_weapon_arm, "Arrow")
			_forearm = _part(_off_arm, "Bracer", ELBOW)
		"lancer":
			_gear(_off_arm, "Shield")
			_weapon = _gear(_weapon_arm, "Lance", GRIP)
		"mage":
			_weapon = _gear(_weapon_arm, "HellStaff", GRIP)
			_glow(_weapon, Vector3(0, 1.02, 0), Vector3(0.19, 0.26, 0.19), Color("ff722c"), "Ember")
		"cantor":
			_weapon = _gear(_weapon_arm, "BellStaff", GRIP)
		"stalker":
			_orb = _gear(_chest, "Crystal", Vector3(0, 0.62, -0.83))
			var glow := _material.duplicate() as ShaderMaterial
			glow.set_shader_parameter("glow", JADE)
			glow.set_shader_parameter("radiance", 0.65)
			_orb.material_override = glow


func _glow_eyes() -> void:
	var eyes := {"mage": Color("ff5815"), "archer": GOLD, "cantor": Color("eea2ff"), "stalker": JADE, "lancer": SILVER}
	for side: int in [-1, 1]:
		if _wardrobe:
			_glow(_wardrobe.neck, Vector3(0.043 * side, 0.141, -0.157),
				Vector3(0.034, 0.009, 0.014), Color("ff9c45"))
		else:
			_glow(_chest, Vector3(0.044 * side, 0.829, -0.174),
				Vector3(0.028, 0.012, 0.019), eyes[kind])


func set_calling(id: String) -> void:
	if kind != "hero" or id == _calling:
		return
	_calling = id
	if crest:
		crest.free()
		crest = null
	var livery := Color.TRANSPARENT
	if id != Calling.PILGRIM:
		livery = Color("99332b") if id == Calling.SENTINEL else Color("4c8c59")
		crest = Armor.attach(self, _wardrobe.neck, id)
		crest.visible = armor_id not in Armor.HELMETS
	_material.set_shader_parameter("livery", livery)


func equip(weapon: String, armor: String, grip := "base") -> void:
	var new_weapon := not _weapon or weapon != weapon_id or grip != weapon_grip
	if kind != "hero" or (not new_weapon and armor == armor_id):
		return
	if new_weapon:
		if _weapon:
			_weapon.free()
		_windup = -1.0
		_relax = 0.0
		weapon_id = weapon
		weapon_grip = grip
		follow_up = false
		_lead = 0.0
		guard = 0.0
		if trail:
			trail.reset()
		_stance = Stance.new(weapon, false, grip)
		_second = Stance.new(weapon, true, grip)
		_weapon = Weapon.attach(self, weapon, grip)
	if armor != armor_id:
		if _worn:
			_worn.free()
			_worn = null
		armor_id = armor
		_hood.visible = armor not in Armor.HELMETS
		if crest:
			crest.visible = _hood.visible
		_cloak.visible = armor not in Armor.CLOAKS
		_wardrobe.dress(armor)
		if armor in Armor.HELMETS:
			_worn = Wardrobe.attach(_wardrobe.neck, Armor.HELMETS[armor], _material)
		elif armor in Wardrobe.SUITS:
			_worn = Wardrobe.attach(_chest, Wardrobe.SUITS[armor], _material)
		elif armor != "":
			_worn = Armor.attach(self, _chest, armor)
	# Im offenen Inventar steht die Simulation still.
	if new_weapon:
		_armed_pose(0.0, -1.0, -1.0)
	else:
		_wear(_forearms[1].transform * Vector3.FORWARD)


func hit(direction := Vector3.ZERO, cue: StringName = &"hit") -> void:
	var push := direction.normalized() if not direction.is_zero_approx() else basis.z.normalized()
	var strength := 0.29 if cue == &"heavy" else 0.15 if cue == &"thrust" else 0.21
	_impulse = push * strength
	_recoil = 1.0


func interrupt() -> void:
	_interrupted = true


func _flinch() -> Vector3:
	if _recoil <= 0.0:
		return Vector3.ZERO
	# Der Lichtblitz beginnt beim Kontakt. Der Oberkörper weicht erst
	# über mehrere Bilder zurück, selbst wenn der Angreifer seitlich steht.
	var t := 1.0 - _recoil
	var pulse := (0.09 + 0.91 * smoothstep(0.0, 0.24, t)) * (1.0 - smoothstep(0.24, 1.0, t))
	var local := basis.orthonormalized().transposed() * _impulse
	# Bei einem Stoß in den Rücken fangen die Arme den Oberkörper ab,
	# damit der Kopf beim Ausholen hinter dem Griff bleibt.
	if kind == "hero" and local.z < 0.0:
		local.z *= 0.32
	return Vector3(local.z, 0.48 * local.x, -local.x) * pulse


func shatter(mode: int, seed_value: int, floor_height := Callable(), room: Collapse.Room = null) -> Collapse:
	if not _remains:
		_remains = Collapse.new()
		add_child(_remains)
		_remains.release(self, mode, seed_value, floor_height, room)
	return _remains


func reset(peaceful := false) -> void:
	if anatomy and anatomy.bones.is_empty():
		# Während des Zerfalls schreibt der Knochenhaufen den Blitz selbst.
		_flash = -1.0
		if is_instance_valid(_remains) and _remains.get_parent() == self:
			_remains.free()
		_remains = null
		_hips.free()
		_hips = Node3D.new()
		add_child(_hips)
		_legs.clear()
		_boots.clear()
		_feet.clear()
		_forearms.clear()
		Bestiary.build(self, anatomy.grouped)
	_peaceful = peaceful
	death_mode = -1
	follow_up = false
	combo = 0
	chaining = false
	_lead = 0.0
	guard = 0.0
	sprint = 0.0
	deflection = 0.0
	shuffle = Vector2.ZERO
	if trail:
		trail.reset()
	_time = 0.0
	_gait.reset()
	target_distance = INF
	_windup = -1.0
	_interrupted = false
	_relax = 0.0
	_impulse = Vector3.ZERO
	_recoil = 0.0
	_fall = 0.0


func trace(delta: float, actor: Fighter, reflection: bool) -> void:
	if not _weapon or kind in ["skeleton_axe", "cantor", "mage"]:
		return
	if not trail:
		trail = WeaponTrail.new()
		add_child(trail)
	if kind == "hero":
		trail.imbue(weapon_id, rare_weapon)
	if bright != _trail_bright:
		_trail_bright = bright
		trail.material_override.albedo_color = Color.WHITE if bright else Color(0.6, 0.6, 0.6, 0.62)
	var preparing := actor.phase == Fighter.Phase.WINDUP
	var spin := combo == 3 or (combo == 0 and follow_up and _stance and _stance.technique == Stance.Move.SPIN)
	var swinging := preparing and actor.progress() > (0.35 if kind == "hero" else 0.62)
	var through := actor.phase == Fighter.Phase.RECOVERY and actor.progress() < (0.8 if spin else 0.23)
	if not _interrupted and guard < 0.5 and (swinging or through):
		trail.sample(_weapon, kind == "hero", actor.counter)
	trail.advance(delta, actor.progress() if reflection and preparing else -1.0)


func _prepare_next(delta: float, windup: float, recovery: float, dead: bool) -> void:
	# Die späte Erholung legt den Ausgangspunkt des folgenden Hiebs fest.
	# Beim Ausholen bleibt er stehen, bis der Griff die Schulter erreicht.
	if dead or _peaceful or windup >= 0.55:
		_lead = 0.0
	elif windup < 0.0:
		var target := 0.0
		if chaining and recovery > 0.35:
			_next_stance = _first if follow_up else _second
			target = smoothstep(0.35, 1.37, recovery)
		_lead = move_toward(_lead, target, delta * 4.5)


func pose(delta: float, walking: bool, windup: float, recovery: float, dead: bool,
		distance := -1.0) -> void:
	if anatomy and dead:
		shatter(Collapse.Mode.CRUMPLE, 0).advance(delta)
		return
	_time += delta
	_recoil = move_toward(_recoil, 0.0, delta * 5.0)
	_fall = minf(_fall + delta * 2.4, 1.0) if dead else 0.0
	var flash := _recoil * _recoil if bright else 0.0
	if flash != _flash:
		_flash = flash
		_material.set_shader_parameter("flash", flash)
	var moving := walking and not dead
	if _interrupted and recovery >= 0.0 and not dead:
		# Beim Bannschlag die letzte Pose direkt in die Deckung überblenden.
		# Rückwärts abgespielt würde z. B. der Schütze erneut spannen.
		_relax = smoothstep(0.0, 0.24, recovery)
		windup = _windup
		recovery = -1.0
	elif kind == "hero" and not dead and (moving or _relax > 0.0) \
			and _windup >= 0.0 and windup < 0.0 and recovery < 0.0:
		_relax = minf(1.0, _relax + delta / 0.17)
		if _relax < 1.0:
			windup = _windup
		else:
			_windup = -1.0
	else:
		_interrupted = false
		_relax = 0.0
		if _windup >= 0.0 and recovery >= 0.0 and recovery < 0.05:
			# Ein Physikschritt kann die Phasengrenze knapp überschreiten.
			recovery = 0.0
		_windup = windup
	# Die Endpose des Angriffs ist zugleich das erste Bild der Erholung.
	var strike := smoothstep(0.55 if kind == "hero" else 0.84, 1.0, windup)
	var lift := smoothstep(0.0, 0.64, windup) * (1.0 - strike)
	var fatigue := (1.0 - smoothstep(0.16, 0.92, recovery)) if recovery >= 0.0 else strike
	lift *= 1.0 - _relax
	fatigue *= 1.0 - _relax
	if _guardian or _moth:
		# Das dunkle Fell braucht im Schilf mehr Gegenlicht als Gefieder und Flügel.
		var strength := 0.21 if kind == "stag" else 0.095
		if bright and not _peaceful and not dead:
			strength += lift * 0.46
		if strength != _backlight:
			_backlight = strength
			_material.set_shader_parameter("backlight", strength)
	if _moth:
		_moth.pose(self, delta, moving, lift, fatigue)
		return
	if _guardian:
		_guardian.pose(self, delta, moving, distance, lift, fatigue)
		return
	if kind == "hound":
		_gallop(sin(_time * 14.0) if moving else 0.0, lift, fatigue)
		return
	var stride := _gait.move(self, delta, moving, distance, lift, fatigue, windup, recovery)
	if _cloak:
		var swing := -0.118 - _gait.drive * 0.082 + stride * 0.036 + sin(_time * 3.0) * 0.05
		_cloak.rotation.x = lerpf(swing - sprint * 0.42, 0.24, _fall)
		_cloak.rotation.y = -0.155 * stride + 0.21 * (lift - fatigue)
		_cloak.rotation.z = 0.061 * stride + 0.032 * sin(_time * 2.3)
	var lean := -0.08 - sprint * 0.24 + sin(_time * 2.5) * 0.024
	lean -= _gait.drive * (0.156 if kind == "hero" else 0.09)
	var run := Vector3(lean, -0.18 * stride, 0.038 * stride)
	var turn := Vector3(0.12 * lift - 0.22 * fatigue, 0.38 * lift - 0.3 * fatigue, 0.0)
	if anatomy:
		turn = Bestiary.SkeletonArms.turn(self, lift, fatigue)
	elif _stance:
		if kind == "hero":
			_prepare_next(delta, windup, recovery, dead)
		if _stance.two_handed:
			run.y = 0.11 * stride
		turn = _stance.torso(windup, recovery, _next_stance, _lead) * (1.0 - _relax)
		turn = turn.lerp(Vector3(-0.15, 0.26, 0.12), guard)
	turn += Vector3(0.18, 0.25, -0.13) * deflection
	_chest.rotation = (run + turn + _flinch()) * (1.0 - _fall)
	if _head:
		_head.rotation = Vector3(-0.74 * _chest.rotation.x, -0.82 * _chest.rotation.y, 0.038 * stride)
	if _stance:
		_armed_pose(stride, windup, recovery)
		if kind == "hero" and _gait.stepped:
			footfall.emit()
		return
	if anatomy:
		Bestiary.SkeletonArms.pose(self, stride, windup, recovery, lift, fatigue)
		return
	if kind == "vampire":
		Bestiary.drain(self, stride, lift, fatigue)
		return
	if _wardrobe:
		var sink := smoothstep(0.05, 0.2, recovery) * (1.0 - smoothstep(0.2, 0.44, recovery))
		_chest.rotation.x -= 0.04 * sink
		_chest.rotation.z += -0.1 * lift + 0.055 * fatigue
		Hammer.pose(self, stride, windup, recovery)
		_wardrobe.follow(_chest, _weapon_arm, _off_arm, stride, _gait.drive, _recoil, _fall, _time)
	else:
		_enemy_pose(stride, lift, fatigue)


func _enemy_pose(stride: float, lift: float, fatigue: float) -> void:
	_off_arm.rotation.z = _fall * 0.85
	match kind:
		"archer":
			_draw_bow(lift, fatigue, stride)
		"lancer":
			_weapon_arm.rotation.x = 0.59 - 1.24 * lift + 0.52 * fatigue - 0.08 * stride
			_weapon_arm.rotation.y = _fall * PI / 2.0 + 0.56 * deflection
			# Die Spitze bleibt trotz Vorbeugen auf der angekündigten Stoßbahn.
			var level := -_chest.rotation.x - _weapon_arm.rotation.x
			_weapon.rotation.x = level * (lift + fatigue)
			_chest.rotation.y = 0.12 * lift - 0.09 * fatigue
			_off_arm.rotation.x = 0.42 - 0.1 * stride + 0.37 * lift
		"cantor", "mage":
			_hips.position.y += (0.075 + 0.055 * sin(_time * 3.0) + lift * 0.21) * (1.0 - _fall)
			_weapon_arm.rotation.x = 0.24 + lift * 1.46 - fatigue * 0.4
			_weapon_arm.rotation.z = -0.18 - _fall
			_weapon.rotation.x = -lift * 1.58
			_off_arm.rotation.x = 0.55 + 1.39 * lift
			_off_arm.rotation.z += 0.67
		"stalker":
			_conjure(lift, fatigue, stride)


func _armed_pose(stride: float, windup: float, recovery: float) -> void:
	var grip := _stance.carry(stride) if _peaceful else _stance.grip(
		stride, windup, recovery, _fall, _next_stance, _lead)
	if _relax > 0.0:
		grip = grip.interpolate_with(_stance.grip(stride, -1.0, -1.0, 0.0), _relax)
	if guard > 0.0:
		grip = grip.interpolate_with(_stance.guard(), guard)
	if deflection > 0.0:
		grip.origin.x -= 0.27 * deflection
		grip.basis = Basis(Vector3.UP, deflection) * grip.basis
	var slide := _stance.slide(target_distance, windup, recovery) * (1.0 - _relax) * (1.0 - guard)
	if slide > 0.0:
		grip = _stance.aim(grip, slide)
	var local := _chest.transform.affine_inverse() * grip
	local = _stance.fit(local, _weapon_arm.position, _off_arm.position)
	_weapon.transform = local.translated_local(Vector3.BACK * slide)
	Stance.reach(_weapon_arm, _forearms[0], local.origin)
	var hand := Vector3(0.443, 0.267, -0.345 - 0.2 * stride)
	if _stance.two_handed:
		hand = local * (Vector3.FORWARD * _stance.forward_grip)
	else:
		# Erst deckt die freie Hand das Gesicht, dann gibt sie den Hieb frei.
		var guard := smoothstep(0.0, 0.39, windup) * (1.0 - smoothstep(0.39, 0.78, windup))
		var open := smoothstep(0.38, 0.98, windup) if recovery < 0 else 1.0 - smoothstep(0.15, 0.8, recovery)
		hand += (Vector3(-0.027, 0.19, -0.145) * guard + Vector3(0.204, 0.06, 0.256) * open) * (1.0 - _relax)
		hand = hand.lerp(Vector3(0.62, 0.1, 0), _fall)
	Stance.reach(_off_arm, _forearms[1], hand)
	if _wardrobe:
		_wardrobe.follow(_chest, _weapon_arm, _off_arm, stride, _gait.drive, _recoil, _fall, _time)
	_wear(hand)


func _wear(hand: Vector3) -> void:
	if armor_id == "helm":
		_worn.scale = Vector3.ONE * 0.9
	elif armor_id in Armor.CLOAKS:
		_worn.transform = _cloak.transform
	elif armor_id in Armor.SHIELDS:
		if _stance.two_handed:
			var back := Basis(Vector3.RIGHT, -0.29) * Basis(Vector3.UP, PI)
			_worn.transform = _cloak.transform * Transform3D(back, Vector3(0, -0.37, 0.15))
		else:
			_worn.transform = Transform3D(Basis.from_euler(
				Vector3(-0.125, -0.62 + (0.45 - hand.x) * 1.7, 0.22 - hand.y * 0.46)), hand)


func _draw_bow(lift: float, fatigue: float, stride: float) -> void:
	var aim := lift + fatigue
	# Im Anschlag gleicht die Bogenhand das Vorbeugen des Oberkörpers aus.
	_chest.rotation.y = -stride * 0.12 * (1.0 - aim)
	_weapon_arm.rotation.x = lerpf(-0.15 + stride * 0.08, -_chest.rotation.x, aim)
	_weapon_arm.rotation.z = lerpf(-0.57, 0.12, aim)
	_weapon_arm.rotation.y = PI / 2.0 * _fall
	_string.scale.z = 0.05 + lift * 0.53
	_arrow.position = _string.transform * (Vector3.BACK * 0.5)
	_arrow.visible = lift > 0.05 and _fall == 0.0 and not _interrupted
	var nock := _weapon_arm.transform * _arrow.position
	# Beim Sturz löst sich die Zughand vom Bogen und fällt seitlich herab.
	var hand := (nock - _off_arm.position).lerp(Vector3(0.26, -0.62, -0.08), _fall)
	_draw_arm(hand)


func _draw_arm(hand: Vector3) -> void:
	# Das Ellenbogengelenk liegt auf dem Schnittkreis zweier Kugeln mit
	# festen Armlängen um Schulter und Zughand. Der Arm beugt sich nach außen.
	const FOREARM := 0.395
	var axis := hand.normalized()
	var along := (ELBOW.length_squared() + hand.length_squared() - FOREARM ** 2) / (2.0 * hand.length())
	var radius := sqrt(maxf(0.0, ELBOW.length_squared() - along * along))
	var elbow := axis * along + Vector3(1, -0.75, -0.35).slide(axis).normalized() * radius
	_off_arm.basis = Basis(Quaternion(ELBOW.normalized(), elbow.normalized()))
	var reach := _off_arm.basis.inverse() * hand - ELBOW
	_forearm.basis = Basis.looking_at(reach).scaled_local(Vector3(1, 1, FOREARM))


func _conjure(lift: float, fatigue: float, stride: float) -> void:
	_chest.rotation.x -= (0.28 + absf(stride) * 0.13) * (1.0 - _fall)
	_chest.rotation.y = stride * 0.29
	_weapon_arm.rotation.x = 0.58 + lift * 1.03 - 0.4 * stride
	_off_arm.rotation.x = 0.58 + lift * 1.03 + 0.4 * stride
	_weapon_arm.rotation.z = -0.41 - fatigue * 1.15 - _fall
	_off_arm.rotation.z += 0.41 + fatigue * 1.15
	_orb.visible = lift > 0.01
	_orb.scale = Vector3.ONE * maxf(lift, 0.01)
	_orb.rotation.y = _time * 4.0


func _glow(parent: Node3D, at: Vector3, size: Vector3, color: Color, part := "Eye") -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	Models.place(parent, GUARD_GEAR, part, at, Basis.from_scale(size), glow)


func _hound() -> void:
	scale.x = 1.14
	_chest = _joint(_hips, Vector3.ZERO, _hide)
	var head := _joint(_chest, Vector3(0, 0.16, -0.5), _skull)
	_jaw = _joint(head, Vector3(0, -0.06, -0.12), _teeth)
	_tail = _joint(_chest, Vector3(0, 0.05, 0.42), _brush)
	for side: int in [-1, 1]:
		_glow(head, Vector3(0.115 * side, 0.042, -0.222), Vector3(0.064, 0.036, 0.045), Color("ff5322"))
		_legs.append(_joint(_hips, Vector3(0.17 * side, 0, -0.32), _paw.bind(false)))
		_legs.append(_joint(_hips, Vector3(0.16 * side, 0, 0.41), _paw.bind(true)))


func _hide() -> void:
	# Eingezogene Flanken zwischen den hohen Schulterblättern und dem Becken.
	_sculpture.lathe(Vector3(0, 0.04, 0), Vector3(0, 0.147, -1), [
		Vector3(-0.56, 0.116, 0.127), Vector3(-0.411, 0.189, 0.224),
		Vector3(-0.206, 0.142, 0.154), Vector3(0.064, 0.17, 0.207),
		Vector3(0.273, 0.222, 0.285), Vector3(0.36, 0.205, 0.274),
		Vector3(0.48, 0.157, 0.157)], FUR, Sculpture.HIDE)
	var neck := Vector3(0, 0.13, -0.394)
	var axis := Vector3(0, 0.18, -0.98)
	_span(neck, neck + axis * 0.113, 0.229, 0.198, RUST)
	_span(neck, neck + axis * 0.022, 0.233, 0.232, GOLD)
	_span(neck + axis * 0.098, neck + axis * 0.117, 0.208, 0.204, BRONZE)
	for i in 12:
		var ray := Vector3.RIGHT.rotated(axis.normalized(), TAU * i / 12)
		var spike := neck + axis * 0.045 + ray * 0.21
		_span(spike, spike + ray * 0.05, 0.034, 0.007, GOLD)
	for i in range(-2, 3):
		var base := Vector3(0.081 * i, 0.298 - abs(i) * 0.056, -0.301)
		var tip := base + Vector3(i * 0.043, 0.208, 0.312)
		_span(base, tip, 0.077, 0.001, SILVER, 0.425, 6)
		_span(base, base.lerp(tip, 0.26), 0.082, 0.066, BRONZE, 0.45, 6)


func _skull() -> void:
	_sculpture.oval(Vector3(0, 0.029, -0.094), Vector3(0.181, 0.164, 0.186), FUR, Sculpture.HIDE)
	_sculpture.lathe(Vector3(0, 0.084, -0.149), Vector3(0, -0.345, -1), [
		Vector3(0.0, 0.099, 0.119), Vector3(0.106, 0.091, 0.086),
		Vector3(0.217, 0.088, 0.061), Vector3(0.325, 0.093, 0.069)], ASH, Sculpture.HIDE)
	_sculpture.oval(Vector3(0, -0.009, -0.47), Vector3(0.077, 0.048, 0.04), FUR, Sculpture.HIDE)
	for side: int in [-1, 1]:
		var ear := Vector3(0.101 * side, 0.117, -0.043)
		var tip := Vector3(0.211 * side, 0.383, 0.092)
		_span(ear, tip, 0.11, 0.003, FUR, 0.567)
		_span(ear + Vector3.FORWARD * 0.034, tip.lerp(ear, 0.174), 0.081, 0.002, LEATHER, 0.47)
		_span(Vector3(0.041 * side, 0.092, -0.246), Vector3(0.153 * side, 0.132, -0.117), 0.024, 0.055, IVORY)
		_sculpture.oval(Vector3(0.063 * side, -0.016, -0.392), Vector3(0.052, 0.056, 0.079), ASH, Sculpture.HIDE)
		for j in 4:
			var tooth := Vector3(0.079 * side, -0.042, -0.381 + j * 0.037)
			var length := 0.131 if j == 0 else 0.062
			_span(tooth, tooth + Vector3(0, -length, 0.024), 0.018, 0.002, IVORY)


func _teeth() -> void:
	_span(Vector3.ZERO, Vector3(0, -0.026, -0.305), 0.095, 0.066, RUST, 0.424)
	_span(Vector3(0, -0.031, 0), Vector3(0, -0.071, -0.302), 0.109, 0.07, DARK, 0.458)
	for side: int in [-1, 1]:
		var tooth := Vector3(0.049 * side, -0.049, -0.28)
		_span(tooth, tooth + Vector3(0, 0.059, 0.009), 0.015, 0.003, IVORY)


func _brush() -> void:
	var previous := Vector3.ZERO
	for i in range(1, 10):
		var t := i / 9.0
		var point := Vector3(0.184 * t, 0.27 * sin(t * 3.64), 0.734 * t)
		var r := 0.051 + 0.05 * sin(t * PI) - 0.046 * t
		_span(previous, point, r + 0.012, r, FUR if i < 7 else LEATHER)
		previous = point


func _paw(rear: bool) -> void:
	var knee := Vector3(0, -0.24, -0.17 if rear else 0.085)
	var heel := Vector3(0, -0.43, 0.065 if rear else 0.0)
	_sculpture.oval(Vector3(0, -0.02, 0), Vector3(0.113, 0.208, 0.139), FUR, Sculpture.HIDE)
	_span(Vector3.ZERO, knee, 0.103, 0.07, FUR)
	_span(knee, heel, 0.072, 0.043, FUR)
	_span(heel, Vector3(0, -0.578, -0.032), 0.043, 0.04, LEATHER)
	_span(heel, heel + Vector3.DOWN * 0.048, 0.06, 0.055, BRONZE)
	for i in range(-1, 2):
		var toe := Vector3(i * 0.04, -0.558, -0.075 + 0.024 * abs(i))
		_sculpture.oval(toe, Vector3(0.038, 0.056, 0.077), FUR, Sculpture.HIDE, 8)
		_span(toe + Vector3.FORWARD * 0.04, toe + Vector3(0, -0.034, -0.114), 0.021, 0.001, IVORY)


func _gallop(stride: float, lift: float, fatigue: float) -> void:
	var bound := absf(stride) * 0.068
	_hips.position = Vector3(0, 0.61 + bound - lift * 0.12 - _fall * 0.34, lift * 0.22 - fatigue * 0.32)
	_hips.rotation.z = 1.64 * _fall
	_chest.rotation.x = sin(_time * 4.0) * 0.04 + _recoil * 0.35 + lift * 0.21 - fatigue * 0.14
	_jaw.rotation.x = -0.08 - lift * 0.85 - absf(stride) * 0.12
	_tail.rotation.y = sin(_time * 5.0) * 0.29
	_tail.rotation.x = 0.16 + stride * 0.29 - lift * 0.26
	for i in _legs.size():
		var reach := 0.72 * stride * (1 if i in [0, 3] else -1)
		_legs[i].rotation.x = reach + (lift * 0.61 + fatigue * 0.47) * (1 if i % 2 == 0 else -1)


# Nur die Form wird geteilt. Material und Gelenke bleiben je Figur getrennt.
func _joint(parent: Node3D, pivot: Vector3, build: Callable) -> MeshInstance3D:
	var joint := MeshInstance3D.new()
	joint.layers = SHADOW_LAYER
	parent.add_child(joint)
	joint.position = pivot
	var args := build.get_bound_arguments()
	# Waffen und Rüstungen binden die Figur zur Konstruktion. Keine Nodes speichern.
	if not args.is_empty() and args[0] is Node:
		args.pop_front()
	var key := [kind, build.get_method(), args]
	if not _meshes.has(key):
		_sculpture.begin()
		build.call()
		_meshes[key] = _sculpture.finish()
	joint.mesh = _meshes[key]
	joint.material_override = _material
	return joint


func _band(bottom: float, top: float, base: float, rim: float, color: Color) -> void:
	_span(Vector3.UP * bottom, Vector3.UP * top, base, rim, color, 0.82)


func _span(a: Vector3, b: Vector3, base: float, rim: float, color: Color,
		depth: float = 1.0, sides: int = 8) -> void:
	var finish := Sculpture.CLOTH
	if color in [STEEL, SILVER, Weapon.EDGE]:
		finish = Sculpture.METAL
	elif color in [GOLD, BRONZE]:
		finish = Sculpture.TRIM
	elif color in [LEATHER, DARK, ASH]:
		finish = Sculpture.HIDE
	if sides == 8 and maxf(base, rim) > 0.048:
		sides = 24 if maxf(base, rim) > 0.137 else 14
	_sculpture.lathe(a, b - a, [Vector3(0, base, base * depth),
		Vector3(a.distance_to(b), rim, rim * depth)], color, finish, sides)
