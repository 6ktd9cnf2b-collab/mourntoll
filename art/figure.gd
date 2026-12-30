extends Node3D

signal footfall

const Weapon = preload("res://art/weapon.gd")
const Armor = preload("res://art/armor.gd")
const Stance = preload("res://art/stance.gd")
const IVORY := Color("f7e6bd")
const SCARF := Color("258390")
const RUST := Color("ae3924")
const DARK := Color("211e29")
const STEEL := Color("495568")
const GOLD := Color("e6ad58")
const BRONZE := Color("b4743c")
const ASH := Color("aa7542")
const BLUE := Color("265597")
const VIOLET := Color("703e89")
const MOSS := Color("2c806e")
const JADE := Color("89ffca")
const SILVER := Color("b2c8e1")
const HEIGHTS := {
	"hero": 1.89, "warden": 2.31, "archer": 2.03, "lancer": 2.44,
	"cantor": 2.40, "stalker": 2.03, "hound": 1.25, "boss": 3.04,
}
const ELBOW := Vector3(0.06, -0.15, -0.31)
const GRIP := Vector3(0, -0.39, -0.27)

var kind: String
var height: float
var _armor: Color
var _trim: Color
var _cloth: Color
var _material := StandardMaterial3D.new()
static var _weave: ImageTexture
static var _relief: ImageTexture
var _surface := SurfaceTool.new()
var _hips := Node3D.new()
var _chest: Node3D
var _cloak: Node3D
var _weapon_arm: Node3D
var _off_arm: Node3D
var _weapon: MeshInstance3D
var _worn: MeshInstance3D
var _hood: MeshInstance3D
var _stance: Stance
var _forearms: Array[MeshInstance3D] = []
var weapon_id := ""
var armor_id := ""
var _legs: Array[Node3D] = []
var _boots: Array[MeshInstance3D] = []
var _string: Node3D
var _arrow: Node3D
var _forearm: Node3D
var _orb: Node3D
var _jaw: Node3D
var _tail: Node3D
var _time := 0.0
var _gait := 0.0
var _recoil := 0.0
var _fall := 0.0


func _init(is_warden: bool, enemy_kind := "warden") -> void:
	kind = enemy_kind if is_warden else "hero"
	height = HEIGHTS[kind]
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_surface_detail()
	_material.emission_enabled = true
	_material.emission = Color("ffac73")
	_material.emission_energy_multiplier = 0.0
	add_child(_hips)
	if kind == "hound":
		_hound()
	else:
		_humanoid()
	pose(0.0, false, -1.0, -1.0, false)


func _surface_detail() -> void:
	# Die Körnung liegt im lokalen Raum der Gliedmaßen und bewegt sich mit ihnen.
	if not _weave:
		var noise := FastNoiseLite.new()
		noise.seed = 1873
		noise.frequency = 0.15
		var grain := noise.get_seamless_image(256, 256)
		var relief := grain.duplicate() as Image
		relief.bump_map_to_normal_map(1.6)
		relief.generate_mipmaps()
		_relief = ImageTexture.create_from_image(relief)
		grain.convert(Image.FORMAT_RGB8)
		grain.adjust_bcs(1.65, 0.77, 1.0)
		grain.generate_mipmaps()
		_weave = ImageTexture.create_from_image(grain)
	_material.uv1_triplanar = true
	_material.uv1_scale = Vector3.ONE * 0.72
	_material.albedo_texture = _weave
	_material.normal_enabled = true
	_material.normal_texture = _relief
	_material.normal_scale = 0.65
	_material.roughness = 0.64


func _humanoid() -> void:
	_armor = STEEL
	_trim = GOLD
	match kind:
		"hero":
			_armor = IVORY
			_cloth = SCARF
		"warden":
			scale = Vector3(1.38, 1.18, 1.26)
			_trim = BRONZE
			_cloth = RUST
		"boss":
			scale = Vector3(1.63, 1.36, 1.45)
			_armor = Color("372c32")
			_cloth = Color("9a1532")
		"archer":
			_armor = Color("604838")
			_cloth = ASH
		"lancer":
			scale = Vector3(1.12, 1.11, 1.1)
			_trim = SILVER
			_cloth = BLUE
		"cantor":
			scale = Vector3(1.05, 1.09, 1.05)
			_armor = VIOLET
			_cloth = Color("3c244e")
		"stalker":
			_armor = Color("213930")
			_trim = JADE
			_cloth = MOSS
	for side: int in [-1, 1]:
		var leg := _joint(_hips, Vector3(0.14 * side, 0, 0.06 * side), _leg)
		_legs.append(leg)
		if kind == "hero":
			_boots.append(_joint(leg, Vector3(0, -0.33, 0), _boot))
	_chest = _joint(_hips, Vector3.ZERO, _torso)
	_cloak = _joint(_chest, Vector3(0, 0.65, 0.18), _mantle)
	if kind == "hero":
		_hood = _joint(_chest, Vector3.ZERO, _hood_tip)
		_weapon_arm = _joint(_chest, Vector3(-0.34, 0.55, 0), _sleeve)
		_off_arm = _joint(_chest, Vector3(0.34, 0.55, 0), _sleeve)
		for i in 2:
			_forearms.append(_joint(_chest, Vector3.ZERO, _gauntlet))
		equip("", "")
		return
	var eyes := {"archer": GOLD, "cantor": Color("eea2ff"), "stalker": JADE, "lancer": SILVER}
	_glow(_chest, Vector3(0, 0.846, -0.265), Vector3(0.27, 0.053, 0.111),
		eyes.get(kind, Color("ff8c35")))
	_weapon_arm = _joint(_chest, Vector3(-0.34, 0.55, 0), _arm.bind(true))
	_off_arm = _joint(_chest, Vector3(0.34, 0.55, 0), _arm.bind(false))
	match kind:
		"boss":
			for side: int in [-1, 1]:
				_glow(_weapon_arm, Vector3(side * 0.37, -0.39, -1.32),
					Vector3(0.025, 0.14, 0.14), Color("ff5718"))
		"archer":
			_string = _joint(_weapon_arm, Vector3(0.28, 0, -0.54), _bowstring)
			_arrow = _joint(_weapon_arm, Vector3.ZERO, _shaft)
			_forearm = _joint(_off_arm, ELBOW, _bracer)
		"lancer":
			_weapon = _joint(_weapon_arm, GRIP, _lance)
		"cantor":
			_weapon = _joint(_weapon_arm, GRIP, _bell_staff)
		"stalker":
			_orb = _joint(_chest, Vector3(0, 0.62, -0.83), _spell)
			var glow := _material.duplicate() as StandardMaterial3D
			glow.emission = JADE
			glow.emission_energy_multiplier = 0.65
			_orb.material_override = glow


func equip(weapon: String, armor: String) -> void:
	if kind != "hero" or (_weapon and weapon == weapon_id and armor == armor_id):
		return
	var new_weapon := not _weapon or weapon != weapon_id
	if new_weapon:
		if _weapon:
			_weapon.free()
		weapon_id = weapon
		_stance = Stance.new(weapon)
		_weapon = _joint(_chest, Vector3.ZERO, Weapon.build.bind(self, weapon))
	if armor != armor_id:
		if _worn:
			_worn.free()
			_worn = null
		armor_id = armor
		_hood.visible = armor not in Armor.HELMETS
		_cloak.visible = armor not in Armor.CLOAKS
		if armor != "":
			_worn = _joint(_chest, Vector3.ZERO, Armor.build.bind(self, armor))
	# Im offenen Inventar steht die Simulation still.
	if new_weapon:
		_pilgrim(0.0, -1.0, -1.0)
	else:
		_wear(_forearms[1].transform * Vector3.FORWARD)


func hit() -> void:
	_recoil = 1.0


func reset() -> void:
	_time = 0.0
	_gait = 0.0
	_recoil = 0.0
	_fall = 0.0


func pose(delta: float, walking: bool, windup: float, recovery: float, dead: bool) -> void:
	_time += delta
	_recoil = move_toward(_recoil, 0.0, delta * 5.0)
	_fall = minf(_fall + delta * 2.4, 1.0) if dead else 0.0
	_material.emission_energy_multiplier = _recoil * _recoil
	var moving := walking and not dead
	var phase := _time * (9.0 if kind in ["warden", "boss"] else 14.0)
	var stepped := false
	if _stance and moving:
		var next := _gait + delta * _stance.cadence
		stepped = floori(next / PI) != floori(_gait / PI)
		_gait = fmod(next, TAU)
		phase = _gait
	var stride := sin(phase) if moving else 0.0
	# Die Endpose des Angriffs ist zugleich das erste Bild der Erholung.
	var strike := smoothstep(0.55 if kind == "hero" else 0.84, 1.0, windup)
	var lift := smoothstep(0.0, 0.64, windup) * (1.0 - strike)
	var fatigue := (1.0 - smoothstep(0.45, 1.0, recovery)) if recovery >= 0.0 else strike
	if kind == "hound":
		_gallop(stride, lift, fatigue)
		return
	if kind == "cantor":
		stride *= 0.2
	_hips.position.y = 0.678 - absf(stride) * 0.035 - _fall * 0.38
	if armor_id in Armor.SHIELDS and _stance.two_handed:
		# Beim Sturz landet der Pilger auf dem Rückenschild.
		_hips.position.y += _fall * 0.24
	_hips.rotation.x = _fall * PI / 2.0
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		if _stance:
			# Beim Vorschwingen zieht der Pilger die Ferse an.
			var lift_heel := maxf(0, side * cos(phase)) if moving else 0.0
			_legs[i].rotation.x = side * stride * _stance.step + 0.36 * lift_heel
			_boots[i].rotation.x = -0.94 * lift_heel
		else:
			_legs[i].rotation.x = side * stride * 0.65
	var swing := -0.08 - absf(stride) * 0.25 + sin(_time * 3.0) * 0.05
	_cloak.rotation.x = lerpf(swing, 0.24, _fall)

	var lean := -0.08 + sin(_time * 2.5) * 0.024 + 0.25 * _recoil
	_chest.rotation.x = lerpf(lean + 0.12 * lift - 0.22 * fatigue, 0.0, _fall)
	_chest.rotation.y = (-0.18 * stride + 0.38 * lift - 0.3 * fatigue) * (1.0 - _fall)
	if kind == "hero":
		if _stance.two_handed:
			_chest.rotation.y *= -0.64
		_pilgrim(stride, windup, recovery)
		if stepped:
			footfall.emit()
		return
	_off_arm.rotation.z = _fall * 0.85
	match kind:
		"archer":
			_draw_bow(lift, fatigue, stride)
		"lancer":
			_weapon_arm.rotation.x = 0.59 - 1.24 * lift + 0.52 * fatigue - 0.08 * stride
			_weapon_arm.rotation.y = _fall * PI / 2.0
			# Die Spitze bleibt trotz Vorbeugen auf der angekündigten Stoßbahn.
			var level := -_chest.rotation.x - _weapon_arm.rotation.x
			_weapon.rotation.x = level * (lift + fatigue)
			_chest.rotation.y = 0.12 * lift - 0.09 * fatigue
			_off_arm.rotation.x = 0.42 - 0.1 * stride + 0.37 * lift
		"cantor":
			_hips.position.y += (0.075 + 0.055 * sin(_time * 3.0) + lift * 0.21) * (1.0 - _fall)
			_weapon_arm.rotation.x = 0.24 + lift * 1.46 - fatigue * 0.4
			_weapon_arm.rotation.z = -0.18 - _fall
			_weapon.rotation.x = -lift * 1.58
			_off_arm.rotation.x = 0.55 + 1.39 * lift
			_off_arm.rotation.z += 0.67
		"stalker":
			_conjure(lift, fatigue, stride)
		"boss":
			_swing(lift, fatigue, stride)
			_chest.rotation.y += 0.25 * lift
			_weapon_arm.rotation.x += 0.17 * lift + 0.16 * fatigue
			_off_arm.rotation.z += 0.39 + 0.92 * lift
		_:
			_swing(lift, fatigue, stride)


func _pilgrim(stride: float, windup: float, recovery: float) -> void:
	_weapon.transform = _chest.transform.affine_inverse() * _stance.grip(stride, windup, recovery, _fall)
	Stance.reach(_weapon_arm, _forearms[0], _weapon.position)
	var hand := Vector3(0.45, 0.23, -0.34 - 0.2 * stride)
	if _stance.two_handed:
		hand = _weapon.transform * (Vector3.FORWARD * 0.34)
	else:
		# Beim Ausschwingen die Schildhand aus der Bahn der Klinge nehmen.
		var open := smoothstep(0.45, 1.0, windup) if recovery < 0 else 1.0 - smoothstep(0.45, 0.85, recovery)
		hand += Vector3(0.2, 0.04, 0.24) * open
		hand = hand.lerp(Vector3(0.62, 0.1, 0), _fall)
	Stance.reach(_off_arm, _forearms[1], hand)
	_wear(hand)


func _wear(hand: Vector3) -> void:
	if armor_id in Armor.CLOAKS:
		_worn.transform = _cloak.transform
	elif armor_id in Armor.SHIELDS:
		if _stance.two_handed:
			var back := Basis(Vector3.RIGHT, -0.29) * Basis(Vector3.UP, PI)
			_worn.transform = _cloak.transform * Transform3D(back, Vector3(0, -0.37, 0.15))
		else:
			_worn.transform = Transform3D(Basis(Vector3.UP, -0.58), hand)


func _swing(lift: float, fatigue: float, stride: float) -> void:
	_weapon_arm.rotation.x = 0.32 - 0.19 * stride + 1.76 * lift - 0.38 * fatigue
	_weapon_arm.rotation.y = lerpf(0.29 - 0.22 * lift - 0.35 * fatigue, PI / 2.0, _fall)
	_off_arm.rotation.x = 0.1 + 0.55 * stride + 0.58 * lift - 0.4 * fatigue


func _draw_bow(lift: float, fatigue: float, stride: float) -> void:
	var aim := lift + fatigue
	_chest.rotation.y = -stride * 0.12
	_weapon_arm.rotation.x = lerpf(-0.15, 0.15, aim) + stride * 0.08
	_weapon_arm.rotation.z = lerpf(-0.57, 0.12, aim)
	_weapon_arm.rotation.y = PI / 2.0 * _fall
	_string.scale.z = 0.05 + lift * 0.93
	_arrow.position = _string.position + Vector3.BACK * 0.5 * _string.scale.z
	_arrow.visible = lift > 0.05
	_off_arm.rotation.y = lift * -1.42
	# Die Zughand folgt der Sehne beim Spannen und Lösen.
	var hand := _off_arm.transform.affine_inverse() * (_weapon_arm.transform * _arrow.position)
	var reach := hand - ELBOW
	_forearm.basis = Basis.looking_at(reach).scaled_local(Vector3(1, 1, reach.length()))


func _conjure(lift: float, fatigue: float, stride: float) -> void:
	_hips.position.y -= 0.12 * lift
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
	if kind == "hero":
		_span(Vector3.ZERO, Vector3(0, -0.4, 0), 0.13, 0.09, DARK)
		return
	_span(Vector3.ZERO, Vector3(0, -0.49, 0), 0.13, 0.09, DARK)
	_span(Vector3(0, -0.33, 0), Vector3(0, -0.65, -0.07), 0.115, 0.105, STEEL)
	_span(Vector3(0, -0.61, 0), Vector3(0, -0.61, -0.22), 0.11, 0.095, DARK, 0.62)


func _boot() -> void:
	_span(Vector3.ZERO, Vector3(0, -0.32, -0.07), 0.115, 0.105, STEEL)
	_span(Vector3(0, -0.28, 0), Vector3(0, -0.28, -0.22), 0.11, 0.095, DARK, 0.62)


func _torso() -> void:
	_band(-0.21, 0.15, 0.34, 0.23, _armor)
	_band(0.12, 0.58, 0.21, 0.35, STEEL if kind == "warden" else _cloth)
	_band(0.04, 0.15, 0.26, 0.25, DARK)
	_band(0.12, 0.15, 0.27, 0.26, _trim)
	_band(0.49, 0.72, 0.39, 0.19, _armor)
	_band(0.6, 0.76, 0.31, 0.28, _cloth)
	if kind == "hero":
		_band(0.73, 1.04, 0.25, 0.23, IVORY)
		_span(Vector3(0, 0.75, -0.15), Vector3(0, 0.99, -0.18), 0.14, 0.13, DARK)
		_span(Vector3(0, 0.81, -0.21), Vector3(0, 1.04, -0.19), 0.14, 0.03, SCARF)
		return
	_band(0.71, 0.97, 0.28, 0.25, DARK)
	match kind:
		"warden":
			_bell_helm()
		"boss":
			_crown()
		"archer":
			_quiver()
		"lancer":
			_crest()
		"cantor":
			_vestments()
		"stalker":
			_antlers()


func _bell_helm() -> void:
	_band(0.73, 0.81, 0.34, 0.27, BRONZE)
	_band(0.88, 1.12, 0.33, 0.19, STEEL)
	_band(0.88, 0.92, 0.34, 0.31, BRONZE)
	_band(1.1, 1.22, 0.2, 0.075, BRONZE)
	_band(1.2, 1.28, 0.055, 0.065, STEEL)


func _crown() -> void:
	_band(0.7, 0.8, 0.21, 0.32, BRONZE)
	_band(0.88, 1.14, 0.34, 0.23, _armor)
	_band(0.88, 0.95, 0.35, 0.33, GOLD)
	_band(1.1, 1.2, 0.28, 0.28, BRONZE)
	for i in 8:
		var ray := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		var peak := 1.58 if i % 2 == 0 else 1.42
		_span(Vector3.UP * 1.11 + ray * 0.24, Vector3.UP * peak + ray * 0.39,
			0.115, 0.005, GOLD, 0.65, 4)
	for side: int in [-1, 1]:
		var bend := Vector3(side * 0.53, 1.07, 0)
		_span(Vector3(side * 0.24, 0.99, 0), bend, 0.137, 0.102, BRONZE)
		_span(bend, Vector3(side * 0.7, 1.44, 0.11), 0.107, 0.005, IVORY)
		_span(Vector3(0, 0.21, -0.26), Vector3(side * 0.29, 0.58, -0.21), 0.041, 0.071, GOLD)
	_span(Vector3(0, 0.5, -0.28), Vector3(0, 0.5, -0.37), 0.117, 0.061, RUST, 1.3, 4)


func _quiver() -> void:
	_band(0.91, 0.98, 0.43, 0.28, ASH)
	_span(Vector3(0, 0.96, 0), Vector3(0, 1.18, 0.19), 0.28, 0.06, ASH)
	_span(Vector3(-0.15, 1.03, 0), Vector3(-0.29, 1.32, 0.38), 0.1, 0.01, IVORY, 0.35)
	var rim := Vector3(0.41, 0.78, 0.35)
	_span(Vector3(-0.17, 0.01, 0.38), rim, 0.13, 0.17, _armor)
	_span(rim, rim + Vector3(0.03, 0.04, 0), 0.18, 0.18, GOLD)
	for i in range(-1, 2):
		var tip := rim + Vector3(0.22 + 0.11 * i, 0.32 - 0.06 * i, 0)
		_span(rim, tip, 0.021, 0.021, ASH)
		_span(tip, tip + (tip - rim) * 0.4, 0.03, 0.056, IVORY, 0.48)


func _crest() -> void:
	_band(0.73, 0.81, 0.21, 0.3, SILVER)
	_band(0.88, 1.12, 0.3, 0.18, STEEL)
	_band(0.88, 0.92, 0.32, 0.32, SILVER)
	_band(1.1, 1.24, 0.17, 0.09, GOLD)
	var crest := Vector3(0, 1.38, 0.12)
	_span(Vector3(0, 1.21, 0), crest, 0.08, 0.14, RUST)
	_span(crest, Vector3(0, 1.16, 0.66), 0.14, 0.08, RUST)
	_span(Vector3(0, 1.16, 0.66), Vector3(0, 0.88, 0.85), 0.085, 0.01, RUST)


func _vestments() -> void:
	_band(-0.65, 0.08, 0.48, 0.22, VIOLET)
	_band(-0.62, -0.56, 0.49, 0.47, GOLD)
	_band(0.88, 1.08, 0.28, 0.31, IVORY)
	_band(1.07, 1.43, 0.32, 0.01, IVORY)
	_band(0.89, 0.96, 0.3, 0.3, GOLD)
	for side: int in [-1, 1]:
		_span(Vector3(0.22 * side, 0.63, -0.22), Vector3(0.14 * side, -0.58, -0.4),
			0.07, 0.1, GOLD, 0.24)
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
	_band(0.88, 1.08, 0.34, 0.23, MOSS)
	_span(Vector3(0, 1.03, 0), Vector3(0, 1.23, 0.49), 0.24, 0.01, MOSS)
	for side: int in [-1, 1]:
		var fork := Vector3(side * 0.58, 1.22, -0.06)
		_span(Vector3(side * 0.2, 0.94, 0), fork, 0.11, 0.073, IVORY)
		_span(fork, Vector3(side * 0.64, 1.52, -0.2), 0.075, 0.002, IVORY)
		_span(fork, Vector3(side * 0.88, 1.37, 0.16), 0.075, 0.002, JADE)


func _glow(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	var slit := BoxMesh.new()
	slit.size = size
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	slit.material = glow
	var eyes := MeshInstance3D.new()
	eyes.mesh = slit
	eyes.position = at
	parent.add_child(eyes)


func _hood_tip() -> void:
	_span(Vector3(0, 0.95, 0), Vector3(0, 1.2, 0.08), 0.24, 0.025, IVORY)


func _sleeve() -> void:
	_span(Vector3.ZERO, Vector3.FORWARD, 0.12, 0.09, DARK)
	_span(Vector3.BACK * 0.26, Vector3.FORWARD * 0.38, 0.13, 0.18, IVORY)
	_span(Vector3.FORWARD * 0.37, Vector3.FORWARD * 0.46, 0.185, 0.16, GOLD)


func _gauntlet() -> void:
	_span(Vector3.BACK * 0.12, Vector3.FORWARD * 0.86, 0.115, 0.08, STEEL)
	_span(Vector3.FORWARD * 0.58, Vector3.FORWARD * 0.75, 0.108, 0.1, GOLD)
	_span(Vector3.FORWARD * 0.78, Vector3.FORWARD * 1.22, 0.105, 0.082, IVORY)


func _arm(armed: bool) -> void:
	var width := 0.26 if kind == "warden" else 0.19
	_band(-0.14, 0.1, width, 0.125, _armor)
	_band(-0.14, -0.1, width + 0.005, width, _trim)
	if kind == "archer":
		_bow(armed)
		return
	if kind == "warden":
		_band(0.07, 0.14, 0.16, 0.08, BRONZE)
	_span(Vector3.ZERO, Vector3(0, -0.36, -0.21), 0.11, 0.1, DARK)
	_span(Vector3(0, -0.24, -0.1), Vector3(0, -0.4, -0.27), 0.13, 0.095, STEEL)
	match kind:
		"boss":
			_band(-0.15, 0.04, 0.29, 0.32, BRONZE)
			_band(0.04, 0.18, 0.33, 0.18, _armor)
			_band(0.16, 0.23, 0.18, 0.12, GOLD)
			if armed:
				_forge_hammer()
			return
		"lancer":
			if not armed:
				_shield()
			return
		"cantor":
			_span(Vector3.ZERO, Vector3(0, -0.38, -0.2), 0.125, 0.22, VIOLET)
			_span(Vector3(0, -0.33, -0.18), Vector3(0, -0.37, -0.2), 0.215, 0.227, GOLD)
			return
		"stalker":
			_claws()
			return
	if not armed:
		return
	_span(Vector3(0, -0.39, 0), Vector3(0, -0.39, -1.19), 0.045, 0.045, _trim)
	var head := Vector3(0, -0.39, -1.24)
	for side: int in [-1, 1]:
		var edge := head + Vector3.UP * 0.24 * side
		_span(head, edge, 0.21, 0.25, STEEL)
		_span(edge, edge + Vector3.UP * 0.07 * side, 0.25, 0.21, BRONZE)
	_span(head - Vector3.UP * 0.05, head + Vector3.UP * 0.05, 0.23, 0.23, BRONZE)


func _forge_hammer() -> void:
	var head := Vector3(0, -0.39, -1.32)
	_span(head, GRIP + Vector3.BACK * 0.38, 0.068, 0.063, BRONZE)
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
	_span(Vector3.ZERO, grip, 0.115, 0.082, _armor)
	_span(grip * 0.65, grip * 0.9, 0.108, 0.095, BRONZE)
	for side: int in [-1, 1]:
		var bend := grip + Vector3(0, side * 0.53, 0.09)
		var tip := grip + Vector3(0, side * 0.88, 0.30)
		_span(grip, bend, 0.056, 0.042, GOLD)
		_span(bend, tip, 0.045, 0.025, IVORY)
		_span(tip, tip + Vector3(0, side * 0.12, -0.05), 0.032, 0.008, GOLD)


func _bracer() -> void:
	_span(Vector3.ZERO, Vector3.FORWARD, 0.105, 0.085, _armor)
	_span(Vector3.FORWARD * 0.72, Vector3.FORWARD * 0.81, 0.097, 0.094, GOLD)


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
	for i in range(-2, 3):
		var hem := Vector3(i * 0.18, -0.93 + absf(i) * 0.05, 0.28 - absf(i) * 0.08)
		var cloth := IVORY if kind == "hero" else _cloth
		if i == 0:
			cloth = SCARF if kind == "hero" else _trim
		_span(Vector3(i * 0.11, 0, 0), hem, 0.085, 0.13, cloth, 0.46)
		var length := 0.19 if i % 2 == 0 else 0.07
		_span(hem, hem + Vector3(0, -length, 0.07), 0.13, 0.005, cloth, 0.46)


func _hound() -> void:
	scale.x = 1.14
	_chest = _joint(_hips, Vector3.ZERO, _hide)
	var head := _joint(_chest, Vector3(0, 0.16, -0.5), _skull)
	_jaw = _joint(head, Vector3(0, -0.06, -0.12), _teeth)
	_tail = _joint(_chest, Vector3(0, 0.05, 0.42), _brush)
	for side: int in [-1, 1]:
		_glow(head, Vector3(0.134 * side, 0.045, -0.213), Vector3(0.11, 0.055, 0.105), Color("ff5322"))
		_legs.append(_joint(_hips, Vector3(0.17 * side, 0, -0.32), _paw.bind(false)))
		_legs.append(_joint(_hips, Vector3(0.16 * side, 0, 0.41), _paw.bind(true)))


func _hide() -> void:
	_span(Vector3(0, 0.01, 0.56), Vector3.ZERO, 0.21, 0.17, DARK)
	_span(Vector3.ZERO, Vector3(0, 0.12, -0.37), 0.17, 0.31, STEEL)
	_span(Vector3(0, 0.12, -0.37), Vector3(0, 0.16, -0.52), 0.33, 0.25, RUST)
	for i in range(-2, 3):
		var ridge := Vector3(i * 0.11, 0.27 - absf(i) * 0.065, -0.34)
		_span(ridge, ridge + Vector3(i * 0.09, 0.27, 0.36), 0.14, 0.001, BRONZE)


func _skull() -> void:
	_span(Vector3.ZERO, Vector3(0, 0, -0.23), 0.235, 0.18, DARK)
	_span(Vector3(0, 0.07, 0), Vector3(0, 0.17, -0.2), 0.2, 0.16, IVORY)
	_span(Vector3(0, 0.1, -0.18), Vector3(0, -0.04, -0.5), 0.127, 0.095, IVORY, 0.7)
	_span(Vector3(0, -0.04, -0.46), Vector3(0, -0.04, -0.54), 0.092, 0.071, DARK, 0.7)
	for side: int in [-1, 1]:
		_span(Vector3(0.12 * side, 0.16, -0.03), Vector3(0.24 * side, 0.48, 0.11), 0.12, 0.002, IVORY)
		_span(Vector3(0.09 * side, -0.04, -0.38), Vector3(0.1 * side, -0.22, -0.43), 0.045, 0.002, GOLD)


func _teeth() -> void:
	_span(Vector3.ZERO, Vector3(0, -0.1, -0.32), 0.13, 0.08, RUST, 0.53)
	_span(Vector3(0, -0.04, 0), Vector3(0, -0.14, -0.32), 0.12, 0.079, IVORY, 0.54)


func _brush() -> void:
	var bend := Vector3(0.09, 0.25, 0.42)
	_span(Vector3.ZERO, bend, 0.088, 0.13, DARK)
	_span(bend, Vector3(0.18, 0.04, 0.76), 0.13, 0.005, RUST)


func _paw(rear: bool) -> void:
	var knee := Vector3(0, -0.24, -0.17 if rear else 0.085)
	var heel := Vector3(0, -0.43, 0.065 if rear else 0.0)
	_span(Vector3.ZERO, knee, 0.145, 0.098, STEEL)
	_span(knee, heel, 0.1, 0.069, DARK)
	_span(heel, Vector3(0, -0.56, -0.03), 0.078, 0.061, BRONZE)
	_span(Vector3(0, -0.55, -0.02), Vector3(0, -0.56, -0.18), 0.093, 0.07, DARK, 0.76)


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


# Ein Netz pro beweglichem Teil, mit flachen Facetten und gemeinsamen Materialwerten.
func _joint(parent: Node3D, pivot: Vector3, build: Callable) -> MeshInstance3D:
	var joint := MeshInstance3D.new()
	parent.add_child(joint)
	joint.position = pivot
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_smooth_group(-1)
	build.call()
	_surface.generate_normals()
	joint.mesh = _surface.commit()
	joint.material_override = _material
	return joint


func _band(bottom: float, top: float, base: float, rim: float, color: Color) -> void:
	_span(Vector3.UP * bottom, Vector3.UP * top, base, rim, color, 0.82)


func _span(a: Vector3, b: Vector3, base: float, rim: float, color: Color,
		depth: float = 1.0, sides: int = 8) -> void:
	var axis := (b - a).normalized()
	var cross := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.99 else Vector3.UP).normalized()
	var tangent := cross.cross(axis)
	_surface.set_color(color)
	var previous := tangent
	for i in range(1, sides + 1):
		var angle := TAU * i / sides
		var radial := tangent * cos(angle) + cross * depth * sin(angle)
		var p := a + previous * base
		var q := a + radial * base
		var r := b + previous * rim
		var s := b + radial * rim
		for vertex in [a, p, q, b, s, r, p, r, q, q, r, s]:
			_surface.add_vertex(vertex)
		previous = radial
