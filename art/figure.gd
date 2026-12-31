extends Node3D

signal footfall

const Calling = preload("res://game/calling.gd")
const Weapon = preload("res://art/weapon.gd")
const Armor = preload("res://art/armor.gd")
const Hammer = preload("res://art/hammer.gd")
const Stance = preload("res://art/stance.gd")
const Sculpture = preload("res://art/sculpture.gd")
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
const SCARF := Color("21464a")
const RUST := Color("5b2920")
const DARK := Color("231f1e")
const STEEL := Color("535b64")
const GOLD := Color("b78c5c")
const BRONZE := Color("815b3a")
const ASH := Color("795239")
const BLUE := Color("354f77")
const VIOLET := Color("593859")
const MOSS := Color("285445")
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
var _armor: Color
var _trim: Color
var _cloth: Color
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


func _trousers() -> void:
	for side: int in [-1, 1]:
		var leg := _joint(_hips, Vector3(0.118 * side, 0, 0.086 * side), _leg)
		_legs.append(leg)
		_boots.append(_joint(leg, Vector3(0, -0.415, -0.05), _boot))
		_feet.append(_joint(_boots[-1], Vector3(0, -0.397, 0.055), _foot))


func _humanoid() -> void:
	_armor = STEEL
	_trim = GOLD
	match kind:
		"hero":
			_armor = SILVER
			_cloth = SCARF
		"warden":
			scale = Vector3(1.34, 1.11, 1.2)
			_trim = BRONZE
			_cloth = RUST
		"boss":
			scale = Vector3(1.72, 1.31, 1.55)
			_armor = Color("372c32")
			_cloth = Color("581c1e")
		"archer":
			_armor = Color("604838")
			_cloth = ASH
		"lancer":
			scale = Vector3(1.12, 1.075, 1.1)
			_trim = SILVER
			_cloth = BLUE
		"mage":
			scale = Vector3(1.14, 1.08, 1.14)
			_armor = Color("372437")
			_cloth = Color("7a1723")
			_trim = BRONZE
		"cantor":
			scale = Vector3(1.05, 1.0, 1.05)
			_armor = VIOLET
			_cloth = Color("3c244e")
		"stalker":
			_armor = Color("213930")
			_trim = JADE
			_cloth = MOSS
	_trousers()
	_chest = _joint(_hips, Vector3.ZERO, _torso)
	if kind in Wardrobe.SETS:
		_wardrobe = Wardrobe.new(_chest, kind, _material)
		_cloak = _wardrobe.cloak
		_weapon_arm = _joint(_chest, Vector3(-0.26, 0.545, 0), _sleeve.bind(-1))
		_off_arm = _joint(_chest, Vector3(0.26, 0.545, 0), _sleeve.bind(1))
		for side: int in [-1, 1]:
			_forearms.append(_joint(_chest, Vector3.ZERO, _gauntlet.bind(side)))
		if kind == "hero":
			_hood = _wardrobe.hood
			equip("", "")
			return
		_weapon = _joint(_chest, Vector3.ZERO, _forge_hammer if kind == "boss" else _hammer)
		if kind == "boss":
			for side: int in [-1, 1]:
				_glow(_weapon, Vector3(side * 0.37, 0, -1.05),
					Vector3(0.025, 0.14, 0.14), Color("ff5718"))
		_glow_eyes()
		return
	_cloak = _joint(_chest, Vector3(0, 0.565, 0.128), _mantle)
	Wardrobe.attach(_chest, "Revenant", _material).position = Wardrobe.NECK
	_glow_eyes()
	_weapon_arm = _joint(_chest, Vector3(-0.26, 0.545, 0), _arm.bind(true))
	_off_arm = _joint(_chest, Vector3(0.26, 0.545, 0), _arm.bind(false))
	match kind:
		"archer":
			_string = _joint(_weapon_arm, Vector3(0.28, 0, -0.54), _bowstring)
			_arrow = _joint(_weapon_arm, Vector3.ZERO, _shaft)
			_forearm = _joint(_off_arm, ELBOW, _bracer)
		"lancer":
			_weapon = _joint(_weapon_arm, GRIP, _lance)
		"mage":
			_weapon = _joint(_weapon_arm, GRIP, _hell_staff)
			_glow(_weapon, Vector3(0, 1.02, 0), Vector3(0.19, 0.26, 0.19), Color("ff722c"))
		"cantor":
			_weapon = _joint(_weapon_arm, GRIP, _bell_staff)
		"stalker":
			_orb = _joint(_chest, Vector3(0, 0.62, -0.83), _spell)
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
		crest = _joint(_wardrobe.neck, Vector3.ZERO, _class_crest.bind(id))
		crest.visible = armor_id not in Armor.HELMETS
	_material.set_shader_parameter("livery", livery)


func _class_crest(id: String) -> void:
	# Geschmiedete Schwingen und das kurze, gegabelte Geweih folgen der Kopfdrehung.
	for side: int in [-1, 1]:
		var root := Vector3(0.124 * side, 0.17, 0.024)
		if id == Calling.SENTINEL:
			_span(root, root + Vector3.RIGHT * side * 0.052, 0.092, 0.063, GOLD)
			for i in 4:
				var base := root + Vector3(side * 0.019, 0, (i - 1) * 0.048)
				var feather := base + Vector3(side * 0.099, 0.15 - i * 0.03, 0.078)
				_span(base, feather, 0.036, 0.048, STEEL, 0.56, 6)
				_span(feather, feather + Vector3(side * 0.036, 0.119, 0.064), 0.048, 0.002, SILVER, 0.56, 6)
		else:
			var fork := root + Vector3(side * 0.115, 0.089, 0.041)
			var bend := fork + Vector3(side * 0.093, 0.14, 0.053)
			_span(root, fork, 0.043, 0.03, BRONZE)
			_span(fork, bend, 0.03, 0.019, GOLD)
			_span(bend, bend + Vector3(-side * 0.034, 0.146, -0.035), 0.019, 0.002, IVORY)
			_span(fork, fork + Vector3(-side * 0.009, 0.166, -0.071), 0.023, 0.002, IVORY)
			_span(bend, bend + Vector3(side * 0.08, 0.077, 0.038), 0.016, 0.002, GOLD)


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
		_weapon = _joint(_chest, Vector3.ZERO, Weapon.build.bind(self, weapon, grip))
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
			_worn = _joint(_chest, Vector3.ZERO, Armor.build.bind(self, armor))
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


func _leg() -> void:
	_sculpture.lathe(Vector3.ZERO, Vector3.DOWN, [
		Vector3(-0.048, 0.084, 0.08), Vector3(0.06, 0.108, 0.126),
		Vector3(0.16, 0.113, 0.115), Vector3(0.34, 0.077, 0.099),
		Vector3(0.405, 0.079, 0.09)], LEATHER, Sculpture.HIDE)
	for i in 3:
		_band(-0.24 - 0.048 * i, -0.227 - 0.048 * i, 0.104, 0.109, DARK)
	_sculpture.oval(Vector3(0, -0.407, -0.078), Vector3(0.088, 0.105, 0.081), STEEL, Sculpture.METAL)
	_span(Vector3(0, -0.4, -0.14), Vector3(0, -0.41, -0.17), 0.043, 0.01, _trim, 1.1, 4)


func _boot() -> void:
	_sculpture.lathe(Vector3.ZERO, Vector3(0, -1, 0.17), [
		Vector3(0.0, 0.067, 0.068), Vector3(0.11, 0.091, 0.105),
		Vector3(0.19, 0.094, 0.093), Vector3(0.32, 0.062, 0.062),
		Vector3(0.42, 0.076, 0.073)], LEATHER, Sculpture.HIDE)
	for h: float in [0.09, 0.165, 0.31]:
		var p := Vector3(0, -h, h * 0.17)
		var radius := 0.076 if h > 0.2 else 0.1
		_span(p, p + Vector3.DOWN * 0.028, radius, radius, DARK)
		_span(p + Vector3.FORWARD * radius, p + Vector3.FORWARD * (radius + 0.009), 0.017, 0.017, BRONZE, 1.0, 4)
	_sculpture.oval(Vector3(0, -0.21, -0.035), Vector3(0.072, 0.15, 0.037), STEEL, Sculpture.METAL)


func _foot() -> void:
	_sculpture.oval(Vector3(0, 0, -0.092), Vector3(0.086, 0.07, 0.17), DARK, Sculpture.HIDE)
	_sculpture.oval(Vector3(0, -0.01, -0.197), Vector3(0.081, 0.046, 0.082), STEEL, Sculpture.METAL)
	_span(Vector3(0, -0.055, -0.10), Vector3(0, -0.068, -0.10), 0.085, 0.083, DARK, 2.0)


func _torso() -> void:
	var breast := STEEL if kind == "hero" else _armor
	_sculpture.lathe(Vector3.ZERO, Vector3.UP, [
		Vector3(-0.181, 0.257, 0.168), Vector3(-0.146, 0.255, 0.172),
		Vector3(0, 0.208, 0.157), Vector3(0.135, 0.169, 0.128),
		Vector3(0.41, 0.208, 0.142), Vector3(0.53, 0.21, 0.116)], _cloth, Sculpture.CLOTH, 32, 0.105)
	if kind not in Wardrobe.SETS:
		_light_armor()
	for side: int in [-1, 1]:
		var tab := Vector3(side * 0.168, -0.07, -0.103)
		_sculpture.oval(tab, Vector3(0.082, 0.114, 0.046), breast, Sculpture.METAL)
		for j in 3:
			var stud := tab + Vector3(0, -0.06 + 0.055 * j, -0.045)
			_span(stud, stud + Vector3.FORWARD * 0.009, 0.014, 0.01, _trim)
	_band(0.035, 0.134, 0.214, 0.187, LEATHER)
	for i in range(-5, 6):
		var r := Vector3(sin(i * 0.27), 0, -0.835 * cos(i * 0.27))
		_span(Vector3.UP * 0.084 + r * 0.196, Vector3.UP * 0.084 + r * 0.213, 0.011, 0.009, _trim)
	_span(Vector3(0, 0.086, -0.15), Vector3(0, 0.086, -0.185), 0.067, 0.058, _trim, 0.84, 4)
	var pouch := Vector3(-0.219, 0.042, -0.004)
	_sculpture.oval(pouch, Vector3(0.081, 0.107, 0.069), LEATHER, Sculpture.HIDE)
	_span(pouch + Vector3.UP * 0.077, pouch + Vector3.UP * 0.101, 0.045, 0.047, _trim)
	_band(0.55, 0.805, 0.092, 0.063, DARK)
	_sculpture.lathe(Vector3.ZERO, Vector3.UP, [
		Vector3(0.54, 0.185, 0.135), Vector3(0.579, 0.165, 0.139),
		Vector3(0.607, 0.149, 0.142), Vector3(0.614, 0.147, 0.139),
		Vector3(0.619, 0.152, 0.144), Vector3(0.634, 0.149, 0.143),
		Vector3(0.649, 0.129, 0.129), Vector3(0.66, 0.131, 0.131),
		Vector3(0.683, 0.107, 0.112)], _cloth, Sculpture.CLOTH, 40, 0.048)
	var clasp := Vector3(0.075, 0.622, -0.128)
	_sculpture.oval(clasp, Vector3(0.024, 0.024, 0.012), _trim, Sculpture.TRIM)
	_sculpture.oval(clasp + Vector3.FORWARD * 0.011, Vector3.ONE * 0.012, BRONZE, Sculpture.TRIM)
	if kind in Wardrobe.SETS:
		return
	_sculpture.oval(Vector3(0, 0.825, -0.022), Vector3(0.136, 0.15, 0.13), DARK, Sculpture.HIDE)
	match kind:
		"archer":
			_quiver()
		"lancer":
			_crest()
		"mage":
			_infernal_robe()
		"cantor":
			_vestments()
		"stalker":
			_antlers()


func _light_armor() -> void:
	_sculpture.lathe(Vector3.ZERO, Vector3.UP, [
		Vector3(0.085, 0.18, 0.139), Vector3(0.16, 0.175, 0.149),
		Vector3(0.35, 0.228, 0.183), Vector3(0.435, 0.254, 0.196),
		Vector3(0.53, 0.252, 0.154), Vector3(0.59, 0.225, 0.123),
		Vector3(0.645, 0.114, 0.088)], _armor, Sculpture.HIDE, 24)
	for i in 3:
		var y := 0.16 + 0.064 * i
		var r := 0.193 + i * 0.013
		_band(y, y + 0.071, r, r + 0.012, _armor)
		_band(y - 0.011, y, r, r + 0.003, BRONZE)
	for side: int in [-1, 1]:
		var shoulder := Vector3(side * 0.174, 0.529, -0.112)
		var sternum := Vector3(side * 0.117, 0.427, -0.176)
		_span(shoulder, sternum, 0.017, 0.012, _trim)
		_span(sternum, Vector3(0, 0.34, -0.186), 0.012, 0.007, _trim)


func _quiver() -> void:
	_sculpture.hood(ASH, BRONZE)
	var rim := Vector3(0.32, 0.69, 0.31)
	var bottom := Vector3(-0.17, 0.041, 0.39)
	var axis := (rim - bottom).normalized()
	_span(bottom, rim, 0.074, 0.108, LEATHER)
	for t: float in [0.07, 0.152, 0.832, 0.926, 0.968]:
		var p := bottom.lerp(rim, t)
		var r := 0.082 + t * 0.036
		_span(p, p + 0.016 * axis, r, r, GOLD if t > 0.91 else BRONZE)
	_span(rim, rim + axis * 0.015, 0.096, 0.096, DARK)
	for i in range(-2, 3):
		var start := rim + Vector3(0, 0, 0.029 * i)
		var tip := start + Vector3(0.224 + 0.042 * i, 0.298 - 0.036 * i, 0)
		_span(start, tip, 0.011, 0.011, ASH)
		_span(tip, tip + (tip - start) * 0.36, 0.022, 0.038, IVORY, 0.36, 4)


func _crest() -> void:
	_band(0.73, 0.8, 0.118, 0.163, SILVER)
	# Der Stirnreif steht vor der genieteten Maske.
	var pivot := Vector3(0, 0, -0.027)
	_sculpture.lathe(pivot, Vector3.UP, [
		Vector3(0.889, 0.177, 0.176), Vector3(0.932, 0.164, 0.163),
		Vector3(0.994, 0.135, 0.137), Vector3(1.047, 0.097, 0.104)], STEEL, Sculpture.METAL, 32)
	_sculpture.lathe(pivot, Vector3.UP, [Vector3(0.866, 0.189, 0.186),
		Vector3(0.876, 0.198, 0.191), Vector3(0.893, 0.19, 0.186),
		Vector3(0.902, 0.174, 0.174)], SILVER, Sculpture.METAL, 32)
	_sculpture.lathe(pivot, Vector3.UP, [Vector3(1.021, 0.123, 0.126),
		Vector3(1.052, 0.115, 0.119), Vector3(1.13, 0.057, 0.078)], GOLD, Sculpture.TRIM, 24)
	for i in range(-4, 5):
		var rivet := pivot + Vector3(sin(0.345 * i) * 0.193, 0.881, -cos(0.345 * i) * 0.188)
		_sculpture.oval(rivet, Vector3.ONE * 0.009, BRONZE, Sculpture.TRIM, 8)
	for feather in range(-2, 3):
		var quill := Vector3(0.018 * feather, 1.117, 0)
		for i in range(1, 10):
			var angle := i * 0.281
			var plume := Vector3(0.026 * feather, 1.12 + 0.234 * sin(angle * 1.8), 0.369 * (1.0 - cos(angle)))
			var r := 0.046 - 0.004 * i
			_span(quill, plume, r + 0.005, r, RUST, 1.6)
			quill = plume


func _infernal_robe() -> void:
	_sculpture.lathe(Vector3.ZERO, Vector3.UP, [Vector3(-0.77, 0.49, 0.39),
		Vector3(-0.54, 0.40, 0.32), Vector3(0.12, 0.22, 0.18)], _cloth, Sculpture.CLOTH, 36, 0.09)
	_band(-0.74, -0.70, 0.50, 0.48, BRONZE)
	for side: int in [-1, 1]:
		var root := Vector3(side * 0.11, 0.88, 0.0)
		var bend := Vector3(side * 0.35, 1.04, 0.04)
		var tip := Vector3(side * 0.25, 1.29, -0.095)
		_span(root, bend, 0.105, 0.069, BRONZE)
		_span(bend, tip, 0.069, 0.003, IVORY)
		_span(Vector3(side * 0.19, 0.52, 0), Vector3(side * 0.38, 0.77, 0),
			0.15, 0.01, _armor)
		_span(Vector3(side * 0.18, 0.57, -0.122), Vector3(0, 0.18, -0.2),
			0.032, 0.018, GOLD)


func _hell_staff() -> void:
	var crown := Vector3(0, 0.82, 0)
	_span(Vector3.DOWN * 0.75, crown, 0.035, 0.05, DARK)
	_span(crown - Vector3.UP * 0.1, crown, 0.055, 0.08, GOLD)
	for side: int in [-1, 1]:
		var tine := crown + Vector3(side * 0.17, 0.17, 0)
		_span(crown, tine, 0.063, 0.038, BRONZE)
		_span(tine, tine + Vector3(-side * 0.085, 0.21, 0), 0.038, 0.002, GOLD)


func _vestments() -> void:
	_sculpture.lathe(Vector3.ZERO, Vector3.UP, [Vector3(-0.812, 0.43, 0.37),
		Vector3(-0.27, 0.32, 0.293), Vector3(0.08, 0.217, 0.186)], VIOLET, Sculpture.CLOTH, 40, 0.108)
	_band(-0.794, -0.759, 0.45, 0.438, GOLD)
	var pivot := Vector3(0, 0, -0.025)
	_sculpture.lathe(pivot, Vector3.UP, [Vector3(0.89, 0.18, 0.177),
		Vector3(1.079, 0.211, 0.193), Vector3(1.091, 0.208, 0.19),
		Vector3(1.43, 0.01, 0.01)], IVORY, Sculpture.CLOTH, 32, 0.032)
	_sculpture.lathe(pivot, Vector3.UP, [Vector3(0.875, 0.195, 0.19),
		Vector3(0.91, 0.196, 0.19)], GOLD, Sculpture.TRIM, 32)
	for side: int in [-1, 1]:
		var collar := Vector3(0.156 * side, 0.602, -0.104)
		var sash := Vector3(0.127 * side, 0.105, -0.179)
		var hem := Vector3(0.152 * side, -0.655, -0.367)
		_span(collar, sash, 0.056, 0.053, GOLD, 0.28)
		_span(sash, hem, 0.053, 0.079, GOLD, 0.28)
		_span(hem, hem + Vector3.DOWN * 0.033, 0.081, 0.078, BRONZE, 0.28)
		# Offener Nimbus mit drei Strahlen auf jeder Seite.
		var center := Vector3(0, 0.9, 0.28)
		var last := center + Vector3.DOWN * 0.62
		for i in range(1, 8):
			var radial := Vector3.DOWN.rotated(Vector3.BACK, i * side * PI / 8.0)
			var joint := center + radial * 0.62
			_span(last, joint, 0.045, 0.045, GOLD)
			if i in [3, 5, 6]:
				_span(joint, joint + radial * 0.22, 0.065, 0.005, GOLD)
			last = joint


func _antlers() -> void:
	_sculpture.hood(MOSS, SILVER)
	for side: int in [-1, 1]:
		var prev := Vector3(side * 0.111, 0.92, 0)
		for j in range(1, 9):
			var t := j * 0.125
			var p := Vector3(side * (0.111 + 0.54 * sin(t * PI * 0.71)), 0.92 + 0.49 * t * t, -0.165 * t)
			var r := 0.071 - 0.0086 * j
			_span(prev, p, r + 0.013, r, IVORY)
			if j == 4 or j == 6:
				_span(p, p + Vector3(0.118 * side, 0.164, 0.082), 0.037, 0.002, JADE)
			prev = p


func _glow(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	var slit := SphereMesh.new()
	slit.radius = 0.5
	slit.height = 1.0
	slit.radial_segments = 12
	slit.rings = 5
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	slit.material = glow
	var eyes := MeshInstance3D.new()
	eyes.mesh = slit
	eyes.scale = size
	eyes.position = at
	parent.add_child(eyes)


func _sleeve(side: int) -> void:
	# Der Niet des Ellenbogenschutzes sitzt außen.
	var stud := Vector3(side * 0.078, 0, -0.938)
	_sculpture.oval(stud, Vector3(0.01, 0.026, 0.061), _trim, Sculpture.TRIM, 8)
	_span(Vector3.ZERO, Vector3.FORWARD, 0.089, 0.063, LEATHER)
	_sculpture.oval(Vector3.FORWARD, Vector3(0.078, 0.078, 0.201), DARK, Sculpture.HIDE)
	for i in 3:
		var r := 0.096 - i * 0.006
		var point := Vector3.FORWARD * (0.28 + i * 0.114)
		_span(point, point + Vector3.FORWARD * 0.127, r, r - 0.004, STEEL)
		_span(point, point + Vector3.FORWARD * 0.024, r + 0.005, r + 0.005, GOLD)


func _gauntlet(side: int) -> void:
	_sculpture.lathe(Vector3.ZERO, Vector3.FORWARD, [
		Vector3(-0.17, 0.053, 0.053), Vector3(0.043, 0.078, 0.078),
		Vector3(0.198, 0.089, 0.089), Vector3(0.68, 0.057, 0.057),
		Vector3(0.99, 0.052, 0.052)], STEEL, Sculpture.METAL)
	for i in 3:
		var point := Vector3.FORWARD * (0.45 + 0.104 * i)
		_span(point, point + Vector3.FORWARD * 0.045, 0.079, 0.079, GOLD if i == 1 else DARK)
	_glove(Vector3.FORWARD, Vector3(0.068, 0.065, 0.167), side)


func _glove(grip: Vector3, size: Vector3, side := 1) -> void:
	_sculpture.oval(grip, size, LEATHER, Sculpture.HIDE)
	for i in 4:
		var x := 0.03 * (i - 1.5)
		var finger := grip + Vector3(x, 0.062 - absf(x) * 0.3, -size.z * 0.3)
		var joint := grip + Vector3(x, 0.033, -size.z * 0.924)
		var tip := grip + Vector3(x, -0.045, -size.z * 0.782)
		_span(finger + Vector3.BACK * size.z * 0.72, finger, 0.012, 0.016, STEEL)
		_span(finger, joint, 0.017, 0.015, SILVER)
		_span(joint, tip, 0.015, 0.013, STEEL)
		_span(tip, tip + Vector3(0, -0.014, size.z * 0.59), 0.014, 0.011, DARK)
	var thumb := grip + Vector3(-0.066 * side, -0.038, -size.z * 0.204)
	_span(grip + Vector3(-0.047 * side, 0.029, size.z * 0.49), thumb, 0.031, 0.026, DARK)
	_span(thumb, thumb + Vector3(0.043 * side, -0.023, -size.z * 0.4), 0.024, 0.02, STEEL)


func _arm(armed: bool) -> void:
	_sculpture.oval(Vector3.ZERO, Vector3(0.129, 0.117, 0.129), _armor, Sculpture.METAL)
	for i in 3:
		var y := 0.021 - 0.063 * i
		var r := 0.129 * (1.0 - i * 0.075)
		_band(y - 0.061, y, r, r - 0.009, _armor)
		_band(y - 0.068, y - 0.055, r + 0.005, r + 0.005, _trim)
	if kind == "archer":
		_bow(armed)
		return
	var elbow := Vector3(0, -0.312, -0.024)
	_span(Vector3.ZERO, elbow, 0.106, 0.082, LEATHER)
	_sculpture.oval(elbow, Vector3(0.087, 0.088, 0.09), STEEL, Sculpture.METAL)
	_span(elbow, GRIP, 0.097, 0.062, STEEL)
	_span(elbow.lerp(GRIP, 0.6), elbow.lerp(GRIP, 0.75), 0.08, 0.075, _trim)
	_glove(GRIP, Vector3(0.084, 0.072, 0.08))
	match kind:
		"lancer":
			if not armed:
				_shield()
			return
		"cantor":
			_span(Vector3.ZERO, Vector3(0, -0.38, -0.2), 0.125, 0.22, VIOLET)
			_span(Vector3(0, -0.33, -0.18), Vector3(0, -0.37, -0.2), 0.215, 0.227, GOLD)
			return
		"stalker", "mage":
			_claws()
			return


func _hammer() -> void:
	_span(Vector3.BACK * 0.285, Vector3.FORWARD * 0.94, 0.044, 0.037, LEATHER)
	for i in 7:
		var bind := Vector3.FORWARD * (0.126 + 0.11 * i)
		_span(bind, bind + Vector3.FORWARD * 0.024, 0.048, 0.046, BRONZE)
	_span(Vector3.BACK * 0.22, Vector3.BACK * 0.289, 0.062, 0.05, _trim)
	var head := Vector3.FORWARD * 0.97
	for side: int in [-1, 1]:
		var edge := head + Vector3.UP * 0.24 * side
		var axis := Vector3.UP * side
		_sculpture.lathe(head, axis, [
			Vector3(0, 0.135, 0.135), Vector3(0.075, 0.14, 0.14),
			Vector3(0.158, 0.158, 0.158), Vector3(0.196, 0.179, 0.179),
			Vector3(0.239, 0.18, 0.18)], STEEL, Sculpture.METAL, 16)
		_span(edge, edge + axis * 0.047, 0.188, 0.189, BRONZE, 1, 16)
		_span(edge + axis * 0.046, edge + axis * 0.065, 0.191, 0.168, SILVER, 1, 16)
		for j in 8:
			var ridge := Vector3.FORWARD.rotated(Vector3.UP, j * TAU / 8.0)
			_span(head + ridge * 0.133, head + axis * 0.224 + ridge * 0.181, 0.011, 0.017, _trim, 1, 5)
			var stud := edge + axis * 0.023 + ridge * 0.183
			_span(stud, stud + ridge * 0.013, 0.014, 0.008, GOLD)
	_span(head - Vector3.UP * 0.05, head + Vector3.UP * 0.05, 0.166, 0.166, BRONZE)
	for j in 8:
		var v := Vector3.FORWARD.rotated(Vector3.UP, TAU * j / 8.0)
		_span(head + v * 0.149, head + v * 0.192, 0.033, 0.014, GOLD, 1.0, 4)


func _forge_hammer() -> void:
	var head := Vector3.FORWARD * 1.05
	_span(head, Vector3.BACK * 0.38, 0.068, 0.063, BRONZE)
	_span(head, head + Vector3.FORWARD * 0.45, 0.24, 0.004, GOLD, 1.0, 4)
	for side: int in [-1, 1]:
		var axis := Vector3.UP * side
		_span(head, head + axis * 0.2, 0.32, 0.27, _armor, 1.0, 6)
		_span(head + axis * 0.18, head + axis * 0.33, 0.29, 0.36, BRONZE, 1.0, 6)
		_span(head + axis * 0.33, head + axis * 0.39, 0.36, 0.34, GOLD, 1.0, 6)
		var boss := head + Vector3.RIGHT * side * 0.29
		_span(boss, boss + Vector3.RIGHT * side * 0.08, 0.19, 0.13, GOLD, 1.0, 4)
	_span(head - Vector3.UP * 0.032, head + Vector3.UP * 0.032, 0.325, 0.325, RUST, 1.0, 6)


func _bow(armed: bool) -> void:
	if not armed:
		_span(Vector3.ZERO, ELBOW, 0.12, 0.09, DARK)
		return
	var grip := Vector3(0.28, 0, -0.84)
	_span(Vector3.ZERO, grip, 0.093, 0.063, _armor)
	_span(grip * 0.65, grip * 0.9, 0.086, 0.071, BRONZE)
	_glove(grip, Vector3(0.072, 0.069, 0.088))
	for side: int in [-1, 1]:
		var bend := grip + Vector3(0, side * 0.53, 0.09)
		var tip := grip + Vector3(0, side * 0.88, 0.30)
		_span(grip, bend, 0.056, 0.042, GOLD)
		_span(bend, tip, 0.045, 0.025, IVORY)
		_span(tip, tip + Vector3(0, side * 0.12, -0.05), 0.032, 0.008, GOLD)


func _bracer() -> void:
	_span(Vector3.ZERO, Vector3.FORWARD, 0.105, 0.085, _armor)
	_span(Vector3.FORWARD * 0.72, Vector3.FORWARD * 0.81, 0.097, 0.094, GOLD)
	_glove(Vector3.FORWARD, Vector3(0.071, 0.066, 0.123))


func _bowstring() -> void:
	for side: int in [-1, 1]:
		_span(Vector3.UP * side * 0.88, Vector3.BACK * 0.5, 0.012, 0.012, IVORY, 1.0, 4)


func _shaft() -> void:
	_span(Vector3.ZERO, Vector3.FORWARD * 0.98, 0.022, 0.022, IVORY)
	_span(Vector3.FORWARD * 0.95, Vector3.FORWARD * 1.21, 0.077, 0.003, SILVER, 0.55, 4)


func _shield() -> void:
	var boss := Vector3(0.08, -0.37, -0.38)
	_span(boss, boss + Vector3.FORWARD * 0.11, 0.35, 0.31, SILVER, 1.42, 6)
	_span(boss + Vector3.FORWARD * 0.1, boss + Vector3.FORWARD * 0.18, 0.29, 0.24, BLUE, 1.42, 6)
	_span(boss + Vector3.FORWARD * 0.18, boss + Vector3.FORWARD * 0.29, 0.15, 0.02, GOLD, 1.5, 4)


func _lance() -> void:
	var collar := Vector3.FORWARD * 1.54
	_span(Vector3.BACK * 0.82, collar, 0.051, 0.039, BRONZE)
	_span(collar, collar + Vector3.FORWARD * 0.19, 0.076, 0.156, SILVER, 0.6, 4)
	_span(collar + Vector3.FORWARD * 0.19, collar + Vector3.FORWARD * 0.66,
		0.156, 0.001, IVORY, 0.6, 4)
	_span(collar + Vector3.BACK * 0.12, collar + Vector3(0, -0.28, 0.69),
		0.135, 0.003, BLUE, 1.0, 4)


func _bell_staff() -> void:
	var crown := Vector3(-0.1, 0.9, 0)
	_span(Vector3(0.07, -0.69, 0), crown, 0.039, 0.059, GOLD)
	var yoke := crown + Vector3.UP * 0.22 + Vector3.LEFT * 0.17
	var bell := yoke + Vector3.LEFT * 0.18
	_span(crown, yoke, 0.065, 0.065, GOLD)
	_span(yoke, bell, 0.068, 0.068, GOLD)
	_span(bell, bell + Vector3.DOWN * 0.25, 0.069, 0.16, BRONZE)
	_span(bell + Vector3.DOWN * 0.25, bell + Vector3.DOWN * 0.31, 0.16, 0.21, GOLD)
	_span(bell + Vector3.DOWN * 0.31, bell + Vector3.DOWN * 0.4, 0.05, 0.055, DARK)


func _claws() -> void:
	for i in range(-1, 2):
		var knuckle := Vector3(i * 0.085, -0.41, -0.27)
		var bend := knuckle + Vector3(i * 0.05, -0.24, -0.13)
		_span(knuckle, bend, 0.059, 0.044, IVORY)
		_span(bend, bend + Vector3(0, -0.08, -0.23), 0.046, 0.002, JADE)


func _spell() -> void:
	_band(-0.22, 0.0, 0.01, 0.22, MOSS)
	_band(0.0, 0.28, 0.22, 0.01, JADE)
	for i in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0)
		_span(axis * 0.24, axis * 0.42, 0.094, 0.01, JADE, 0.5, 4)


func _mantle() -> void:
	var length := 0.83 if kind in ["stalker", "archer"] else 1.13
	_sculpture.mantle(_cloth, _trim, length, 0.34, 0.225)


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
