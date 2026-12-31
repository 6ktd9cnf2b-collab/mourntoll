extends RefCounted

const Enemy = preload("res://game/enemy.gd")
const Wardrobe = preload("res://art/wardrobe.gd")
# Die Kennung der Hornwache bleibt für bestehende Abstiege erhalten.
const IDS := {"skeleton_sword": "greatsword", "skeleton_pike": "pike", "skeleton_axe": "longbow"}
const PARTS := {"greatsword": "Greatsword", "pike": "WarSpear", "longbow": "Longbow"}
const NOCK := Vector3(0.033, 0.058, 0.18)
const DRAW_LENGTH := 0.51
static var _spear_rest := _hold(0.30, 0.23, -0.07, 0.42, 0.87, 0.81)
static var _spear_high := _hold(0.32, 0.32, 0.12, 0.08, 0.35, 0.53)
static var _spear_back := _hold(0.47, 0.12, 0.03, -0.26, 0.61, 0.31)
static var _spear_hit := _hold(0.20, 0.245, -0.29, 0.015, 0.105, 0.57)
static var _sword_rest := _hold(0.135, 0.17, -0.33, 0.80, 1.08, 1.22)
static var _sword_high := _hold(0.36, 0.72, -0.25, 1.31, -0.72, 0.56)
static var _sword_back := _hold(0.42, 0.21, -0.38, -0.23, -1.42, -0.4)
static var _sword_hit := _hold(0.045, 0.415, -0.49, -0.08, 0.025, 0.96)
static var _bow_rest := _hold(-0.20, 0.27, -0.45, 0.09, 0.05, -0.46)
static var _bow_aim := _hold(0.105, 0.61, -0.77, 0, 0, -0.10)


static func equip(f) -> void:
	f.weapon_id = IDS[f.kind]
	f._weapon = Wardrobe.attach(f._hips, PARTS[f.weapon_id], f._material)
	if f.weapon_id == "longbow":
		f._arrow = Wardrobe.attach(f._weapon, "Arrow", f._material)


static func turn(f, lift: float, contact: float) -> Vector3:
	match f.weapon_id:
		"longbow":
			return Vector3(0.04, -0.84, 0.0) * (lift + contact)
		"pike":
			var draw := Vector3(-0.15, -0.66, 0.18) if f.follow_up else Vector3(0.07, -0.45, 0.02)
			return draw * lift + Vector3(-0.15, -0.62, 0.04) * contact
		_:
			if f.follow_up:
				return Vector3(-0.08, -0.68, 0.12) * lift + Vector3(-0.18, 0.42, -0.13) * contact
			return Vector3(0.09, 0.52, -0.08) * lift + Vector3(-0.18, -0.37, 0.09) * contact


static func _hold(x: float, y: float, z: float, pitch: float, yaw: float, roll: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), Vector3(x, y, z))


static func pose(f, stride: float, windup: float, recovery: float, lift: float, contact: float) -> void:
	if f.weapon_id == "longbow":
		_bow(f, stride, windup, recovery, lift + contact)
		return

	var spear: bool = f.weapon_id == "pike"
	var frame := _spear_rest if spear else _sword_rest
	frame.origin.y += stride * 0.039
	frame.origin.z += stride * 0.045
	if lift + contact > 0.0:
		var high := _spear_high if spear else _sword_high
		if f.follow_up:
			high = _spear_back if spear else _sword_back
		var hit := _spear_hit if spear else _sword_hit
		var swing := smoothstep(0.65 if f.follow_up else 0.52, 1.0, windup) if recovery < 0 else 1.0
		frame = frame.interpolate_with(high.interpolate_with(hit, swing), lift + contact)
	if not spear and not f._interrupted and recovery > 0.0:
		var through := smoothstep(0.0, 0.22, recovery) * (1.0 - smoothstep(0.22, 0.78, recovery))
		var angle := 1.22 if f.follow_up else -0.68
		frame.basis = Basis(Vector3.UP, angle * through) * frame.basis
	if f.deflection > 0.0:
		# Beide Griffe folgen der beiseitegeschlagenen Waffe.
		frame.basis = Basis(Vector3.UP, 0.8 * f.deflection) * frame.basis
	var axis := -frame.basis.z
	_hold_with_hands(f, frame, Vector3.FORWARD * (0.36 if spear else 0.145), Vector3.ZERO, axis)


static func _bow(f, stride: float, windup: float, recovery: float, aim: float) -> void:
	var frame := _bow_rest
	frame.origin.z += stride * 0.045
	if aim > 0.0:
		frame = frame.interpolate_with(_bow_aim, aim)
	var drawn: float = smoothstep(0.36, 0.74, windup) * (1.0 - f._relax) if recovery < 0 else aim
	var pull := drawn * (1.0 - smoothstep(0.82, 0.88, windup)) if recovery < 0 else 0.0
	if f._weapon.get_blend_shape_value(0) != pull:
		f._weapon.set_blend_shape_value(0, pull)
	# Die Sehne und der Pfeil teilen sich den Nockpunkt bis zum Lösen.
	var nock := NOCK + Vector3.BACK * DRAW_LENGTH * pull
	var draw := NOCK + Vector3.BACK * DRAW_LENGTH * drawn
	_hold_with_hands(f, frame, Vector3.ZERO, draw, frame.basis.y)
	f._arrow.visible = windup > 0.03 and windup < 1.0 and not f._interrupted
	f._arrow.position = nock
	if windup > 0.88 and f._arrow.visible:
		var distance := minf(f.target_distance, Enemy.STATS[f.kind].reach)
		var length: float = -f._arrow.mesh.get_aabb().position.z
		var tip: float = -(f._hips.transform * f._weapon.transform * (nock + Vector3.FORWARD * length)).z
		f._arrow.position.z -= smoothstep(0.88, 1.0, windup) * maxf(0, distance - tip)


# Die Waffen bleiben im unskalierten Beckenraum. Erst die Handgelenke in
# den leicht vergrößerten Oberkörper umrechnen, dann beide Arme beugen.
static func _hold_with_hands(f, frame: Transform3D, left: Vector3, right: Vector3, axis: Vector3) -> void:
	frame.origin += f._idle.hand
	var chest: Transform3D = f._chest.transform
	var inverse := chest.affine_inverse()
	var local := inverse * frame
	var shaft := (inverse.basis * axis).normalized()
	var wrists: Array[Transform3D] = []
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var x := shaft * side
		var y := -local.basis.y.normalized() * side
		if f.weapon_id == "pike":
			y = Vector3(side, 0.27, 0.56).slide(x).normalized()
		elif f.weapon_id == "longbow":
			y = (local.basis.z + local.basis.x * side * 0.82).normalized()
		var basis := Basis(x, y, x.cross(y)) * Basis(Vector3.RIGHT, -0.56)
		var center := local * (left if i == 0 else right)
		wrists.append(Transform3D(basis, center - basis * Vector3(side * 0.008, -0.064, -0.04)))
	var shift := _fit(f, wrists)
	frame.origin += chest.basis * shift
	f._weapon.transform = frame
	for i in 2:
		var arm: Node3D = f._weapon_arm if i == 0 else f._off_arm
		_reach(arm, f._forearms[i], f.anatomy.hands[i], wrists[i].translated(shift), f.weapon_id == "pike")


# Beide Griffe gemeinsam verschieben, bis sie für beide Arme erreichbar sind.
# Ein leicht gebeugter Ellenbogen verhindert ein Umschlagen bei voller Streckung.
static func _fit(f, wrists: Array[Transform3D]) -> Vector3:
	var shift := Vector3.ZERO
	for pass_index in 4:
		var before := shift
		for i in 2:
			var arm: Node3D = f._weapon_arm if i == 0 else f._off_arm
			var offset := wrists[i].origin + shift - arm.position
			var reach: float = f._forearms[i].position.length() + f.anatomy.hands[i].position.length()
			shift += offset.limit_length(reach - 0.002) - offset
		if shift.is_equal_approx(before):
			break
	return shift


static func _reach(arm: Node3D, elbow: Node3D, hand: Node3D, wrist: Transform3D, spear: bool) -> void:
	var offset := wrist.origin - arm.position
	var direction := offset.normalized()
	var along := (elbow.position.length_squared() + offset.length_squared()
		- hand.position.length_squared()) / (2.0 * offset.length())
	var radius := sqrt(maxf(0.0, elbow.position.length_squared() - along * along))
	var pole := Vector3(signf(arm.position.x), -0.47 if spear else -1.0, 0.38).slide(direction).normalized()
	var upper := direction * along + pole * radius
	var lower := offset - upper
	arm.basis = Basis(Quaternion(elbow.position.normalized(), upper.normalized()))
	var forearm := Basis(Quaternion(hand.position.normalized(), lower.normalized()))
	elbow.basis = arm.basis.transposed() * forearm
	hand.basis = forearm.transposed() * wrist.basis
