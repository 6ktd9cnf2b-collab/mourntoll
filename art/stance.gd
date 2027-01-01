extends RefCounted

const Weapon = preload("res://art/weapon.gd")
const Loot = preload("res://game/loot.gd")
const Stance = preload("res://art/stance.gd")

const ARM_LENGTH := 0.4
const MAX_REACH := ARM_LENGTH * 2.0 - 0.024

const Move = Loot.Move

var technique: Move
var two_handed: bool
var forward_grip := 0.29
var cadence: float
var step: float
var _ready: Transform3D
var _raised: Transform3D
var _contact: Transform3D
var _follow: Transform3D
var _fallen: Transform3D
var _turn: float
var _release := 0.41
var _brake := 0.22
var _arc := Vector3.ZERO
var _coil := Vector3(0.075, 0.45, -0.11)
var _drive := Vector3(-0.2, -0.44, 0.09)
var _pole_length := 0.0
var _whip := false


func _init(id: String, follow_up := false, handle := "base", finisher := false) -> void:
	two_handed = Weapon.two_handed(id)
	technique = Loot.STRIKES[id].move if id else Move.SPIN
	var reach := Weapon.grip_distance(id, handle)
	var style: StringName = Loot.STRIKES[id].impact if id != "" else &"blade"
	cadence = 14.0
	step = 0.65
	_turn = 0.18
	# Griffpunkte im Beckenraum. Die Spitze zeigt entlang der negativen Z-Achse.
	_fallen = _hold(-0.41, 0.27, -0.07, 0, -PI / 2 if two_handed else PI / 2)
	if style == &"thrust":
		cadence = 12.5
		step = 0.70
		_turn = 0.09
		_pole_length = Loot.STRIKES[id].reach - reach
		forward_grip = 0.34
		_release = 0.49
		_brake = 0.32
		_coil = Vector3(0.063, 0.22, -0.057)
		_drive = Vector3(-0.27, 0.31, -0.078)
		_ready = _hold(-0.43, 0.23, -0.16, 0.36, -0.67)
		_raised = _hold(-0.36, 0.3, -0.086, 0.05, -0.18)
		_contact = _hold(-0.095, 0.44, -reach, 0.02, -0.043)
		_follow = _hold(-0.33, 0.33, -0.21, 0.04, -0.14)
	elif two_handed:
		cadence = 11.0
		step = 0.76
		_turn = 0.11
		_release = 0.5
		_brake = 0.27
		_coil = Vector3(0.085, 0.095, 0.055)
		_drive = Vector3(-0.25, 0.265, 0.12)
		_ready = _hold(-0.25, 0.13, -0.35, 0.52, -1.12)
		if technique == Move.LEAP:
			_raised = _hold(-0.17, 0.776, -0.33, 1.73, 0.24)
			_follow = _hold(0.04, 0.239, -0.47, -0.43, -0.22)
			_arc = Vector3(-0.024, 0.1, -0.081)
		else:
			# Die Schneide geht diagonal über die Schulter, der Hammer senkrecht.
			_raised = _hold(-0.165, 0.684, -0.303, 1.216, 0.92, 0.42)
			_follow = _hold(0.1, 0.22, -0.46, -0.345, -0.73, 0.51)
			_arc = Vector3(-0.062, 0.047, -0.059)
			_release = 0.43
		_contact = _hold(-0.055, 0.459, -reach, -0.085, -0.06, 0.0 if technique == Move.LEAP else 0.5)
	elif technique == Move.LUNGE:
		cadence = 15.5
		step = 0.58
		_release = 0.29
		_brake = 0.19
		_coil = Vector3(-0.025, 0.28, 0.1)
		_drive = Vector3(-0.19, -0.36, -0.038)
		_arc = Vector3(-0.025, -0.052, -0.06)
		_ready = _hold(-0.45, 0.29, -0.43, 0.21, 0.38)
		_raised = _hold(-0.5, 0.166, -0.28, -0.08, 0.1)
		_contact = _hold(-0.084, 0.38, -reach, 0.165, -0.16)
		_follow = _hold(-0.041, 0.546, -0.585, 0.64, -0.46)
	else:
		var chop := technique in [Move.LEAP, Move.SWEEP]
		cadence = 12.5 if style == &"heavy" else 14.0
		_ready = _hold(-0.46, 0.2, -0.37, 0.7 if chop else 0.34, 0.46)
		if chop:
			_raised = _hold(-0.55, 0.793, -0.25, 1.25, 0.86, 0.21)
			_follow = _hold(-0.036, 0.225, -0.58, -0.67, -0.46, 0.34)
			_arc = Vector3(-0.113, 0.095, -0.08)
			_brake = 0.25
		else:
			_raised = _hold(-0.616, 0.585, -0.21, 0.47, 1.213, -0.15)
			_follow = _hold(0.101, 0.29, -0.511, -0.361, -0.997, -0.51)
			_arc = Vector3(-0.132, 0.033, -0.126)
		_contact = _hold(-0.092, 0.417, -reach, -0.061, -0.11, 0.34 if chop else -0.4)
	if id == "firewhip":
		_whip_stroke(follow_up, finisher, reach)
	elif finisher:
		_finishing_stroke(id)
	elif follow_up:
		_second_strike()
	if not finisher:
		_adjust_swing(id, follow_up)


func _adjust_swing(id: String, backhand: bool) -> void:
	# Die Kopfform bestimmt, von welcher Seite der Hieb in den Stoß übergeht.
	match id:
		"fork", "trident", "trishula":
			if backhand:
				_raised = _hold(-0.46, 0.28, -0.28, -0.29, 0.83, 0.94)
				_follow = _hold(-0.27, 0.44, -0.27, 0.32, -0.46)
			else:
				_raised = _hold(-0.31, 0.52, -0.15, 0.23, -0.38, -0.35)
				_follow = _hold(-0.39, 0.24, -0.21, -0.13, 0.24)
		"ruyi":
			if backhand:
				_raised = _hold(-0.39, 0.64, -0.23, 0.2, -0.95, -0.94)
				_follow = _hold(-0.53, 0.28, -0.26, 0.27, 0.66)
			else:
				_raised = _hold(-0.46, 0.47, -0.29, 0.47, 0.72, 0.69)
				_follow = _hold(-0.34, 0.24, -0.23, 0.16, -0.82)
		"halberd":
			if backhand:
				_raised = _hold(-0.28, 0.29, -0.22, 0.15, -1.26, -0.93)
				_follow = _hold(-0.39, 0.39, -0.28, 0.25, 0.68)
			else:
				_raised = _hold(-0.32, 0.61, -0.12, 0.71, 0.43, 0.42)
				_arc = Vector3(-0.12, 0.1, 0.034)
		"mace", "rostam", "vajra", "heracles":
			if backhand:
				_raised = _hold(-0.11, 0.48, -0.51, 0.38, -1.18, -0.81)
				_follow = _hold(-0.46, 0.3, -0.43, 0.17, 0.83, 0.52)
				_coil = Vector3(-0.06, -0.51, 0.17)
				_brake = 0.35
			else:
				_raised = _hold(-0.51, 0.35, -0.36, 0.04, 1.17, 0.64)
				_follow = _hold(0.01, 0.61, -0.45, 0.45, -0.71, 0.33)
				_arc = Vector3(-0.1, -0.09, -0.11)


func _whip_stroke(backhand: bool, finisher: bool, reach: float) -> void:
	# Erst die Schlaufe seitlich anheben, dann mit vorgestreckter Faust
	# durchziehen. Die Schnur bleibt beim Zurückholen vom Gesicht weg.
	_whip = true
	_ready = _hold(-0.49, 0.22, -0.32, 0.57, 0.34)
	_contact = _hold(-0.09, 0.43, -reach, -0.036, -0.061)
	_coil = Vector3(0.06, 0.37, -0.08)
	_release = 0.38
	_brake = 0.32
	_arc = Vector3(-0.1, 0.09, -0.07)
	if finisher:
		_raised = _hold(-0.48, 0.84, -0.29, 1.42, 0.41, 0.28)
		_follow = _hold(-0.09, 0.19, -0.51, -0.23, -0.25)
		_drive = Vector3(-0.29, -0.38, 0.13)
		_release = 0.49
	elif backhand:
		_raised = _hold(-0.045, 0.38, -0.62, 0.17, -0.77, -0.61)
		_follow = _hold(-0.57, 0.43, -0.31, 0.23, 0.92, 0.29)
		_coil = Vector3(-0.09, -0.44, 0.15)
		_arc = Vector3(0.05, 0.04, -0.05)
	else:
		_raised = _hold(-0.69, 0.38, -0.19, 0.25, 1.08, 0.67)
		_follow = _hold(0.09, 0.35, -0.45, 0.05, -0.84)


func _finishing_stroke(id: String) -> void:
	# Dritte Bahn für den vierten Treffer. Das Schlagende übernimmt die
	# Reichweite des ersten Hiebs, der Körper setzt aus der Gegenlage an.
	match technique:
		Move.SPIN:
			if two_handed:
				_raised = _hold(-0.245, 0.82, -0.37, 1.68, 0.23)
				_follow = _hold(-0.07, 0.19, -0.47, -0.38, -0.26)
				_coil = Vector3(0.12, 0.21, 0.04)
			else:
				_raised = _hold(-0.52, 0.21, -0.32, -0.27, 1.53, 1.32)
				_follow = _hold(0.065, 0.54, -0.51, 0.31, -1.17, 1.2)
				_arc = Vector3(-0.08, -0.09, -0.09)
				_coil = Vector3(-0.16, 0.52, -0.23)
		Move.LUNGE:
			_raised = _hold(-0.48, 0.69, -0.32, 0.21, 0.52, 0.75)
			_follow = _hold(-0.19, 0.31, -0.47, 0.1, -0.16)
			_arc = Vector3(-0.01, 0.03, -0.07)
			_release = 0.34
			_brake = 0.13
		Move.SWEEP:
			_raised = _hold(-0.14, 0.34, -0.425, 0.24, -0.94, -1.32)
			_follow = _hold(-0.48, 0.52, -0.29, 0.51, 1.38, -1.12)
			_coil = Vector3(-0.13, -0.51, 0.17)
			_arc = Vector3(0.04, -0.09, -0.05)
			_contact.basis *= Basis(Vector3.BACK, -1.71)
			_brake = 0.36
		Move.LEAP:
			_raised = _hold(-0.48, 0.57, -0.34, 0.77, 1.39, 0.81)
			_follow = _hold(0.03, 0.18, -0.45, -0.28, -0.67, 0.31)
			_coil = Vector3(0.02, 0.48, -0.11)
			_arc = Vector3(-0.15, 0.13, -0.09)
			_release = 0.46
		Move.THRUST:
			_raised = _hold(-0.41, 0.64, -0.18, -0.21, -0.57, -0.48)
			_follow = _hold(-0.32, 0.19, -0.33, 0.25, -0.33)
			_coil = Vector3(-0.055, 0.07, -0.18)
			_arc = Vector3(0.04, 0.068, -0.04)
			if id in ["fork", "trident", "trishula"]:
				_follow = _hold(-0.43, 0.51, -0.3, 0.39, 0.54, 0.48)
			elif id == "ruyi":
				_raised = _hold(-0.43, 0.18, -0.19, -0.28, 0.58, 0.87)


func _second_strike() -> void:
	# Die zweite Bahn führt durch denselben Zielpunkt wie der erste Hieb.
	# Die Rückhand kommt von der Gegenseite und dreht über den Treffer hinaus.
	match technique:
		Move.SPIN:
			_raised = _hold(0.13, 0.23, -0.48, -0.16, -1.32, -0.56)
			_follow = _hold(-0.42, 0.53, -0.44, 0.22, 0.74, 0.2)
			_coil = Vector3(-0.14, -0.65, 0.15)
			_drive = Vector3(-0.14, 0.32, -0.07)
			_arc = Vector3(0.04, -0.07, -0.09)
			_release = 0.44
		Move.LUNGE:
			_raised = _hold(-0.345, 0.49, -0.395, 0.31, -0.68, -0.73)
			_follow = _hold(-0.37, 0.27, -0.52, -0.18, 0.55, 0.61)
			_brake = 0.36
			_coil = Vector3(-0.14, -0.47, 0.22)
			_drive = Vector3(-0.33, -0.15, 0.12)
			_release = 0.41
		Move.SWEEP:
			_raised = _hold(-0.5, 0.31, -0.26, 0.18, 1.65, 1.33)
			_follow = _hold(0.08, 0.39, -0.42, 0.08, -1.34, 1.46)
			_coil = Vector3(-0.08, 0.73, -0.14)
			_drive = Vector3(-0.18, -0.08 if two_handed else -0.44, 0.17)
			_contact.basis *= Basis(Vector3.BACK, 1.13)
			_arc = Vector3(-0.14, -0.07, -0.09)
		Move.LEAP:
			_raised = _hold(-0.51 if two_handed else -0.33, 0.85, -0.33, 1.93, 0.61, 0.16)
			_follow = _hold(-0.1, 0.19, -0.42, -0.50, 0.12)
			_coil = Vector3(0.19, 0.22, -0.09)
			_drive = Vector3(-0.37, -0.16, 0.06)
			_release = 0.55
			_arc = Vector3(-0.02, 0.12, -0.095)
		Move.THRUST:
			_raised = _hold(-0.52, 0.54, -0.17, 0.27, 0.81, 0.78)
			_follow = _hold(-0.29, 0.17, -0.26, 0.11, -0.72, -0.34)
			_coil = Vector3(0.09, 0.54, -0.14)
			_arc = Vector3(-0.09, 0.03, -0.06)


func guard() -> Transform3D:
	# Die Schneide oder der Schaft liegt schräg vor dem Gesicht.
	return _hold(-0.34, 0.38, -0.53, 0.58, -1.32, 0.56)


# Der vorstehende Kopf und die Hauer des Trolls brauchen Platz beim Ausholen.
func fit_club() -> void:
	_ready = _hold(-0.3, 0.12, -0.437, 0.45, -1.07)
	_raised = _hold(-0.48, 0.706, -0.413, 1.22, 0.6)
	_arc = Vector3(-0.2, -0.09, -0.123)
	_contact = _hold(-0.055, 0.245, -0.61, -0.23, -0.06)
	_follow = _hold(0.04, 0.177, -0.518, -0.49, -0.22)


func _hold(x: float, y: float, z: float, pitch: float, yaw: float, roll := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), Vector3(x, y, z))


# Die Schultern beginnen mit der Drehung, während die Waffe noch ausholt.
func torso(windup: float, recovery: float, next: Stance = null, lead := 0.0) -> Vector3:
	if windup >= 1.0:
		return _drive
	var prepared := next._coil * lead if lead > 0.0 else Vector3.ZERO
	if recovery >= 0:
		var unload := smoothstep(_brake * 0.55, 0.91, recovery)
		var dip := sin(PI * minf(recovery / (_brake * 1.4), 1.0))
		return _drive * (1.0 - unload + dip * 0.21) + prepared * unload
	var coil := prepared.lerp(_coil, smoothstep(0.0, _release, windup))
	return coil.lerp(_drive, smoothstep(_release - 0.065, 0.972, windup))


func carry(stride: float) -> Transform3D:
	# Im Gespräch bleiben auch lange Spitzen vom Gegenüber abgewandt.
	if _whip:
		return _hold(-0.44, 0.12, -0.14 + 0.1 * stride, -0.49, 0.37)
	if two_handed:
		return _hold(-0.21, 0.13, -0.49 + 0.035 * stride, 1.13, -1.32)
	# Die Spitze hängt seitlich nach hinten, der Knauf bleibt vor dem Ärmel.
	return _hold(-0.45, 0.06, -0.09 + 0.12 * stride, -0.69 + 0.04 * stride, 2.56)


func grip(stride: float, windup: float, recovery: float, fall: float,
		next: Stance = null, lead := 0.0) -> Transform3D:
	var rest := _ready
	rest.origin.z += stride * _turn
	rest.basis = Basis(Vector3.RIGHT, -stride * _turn) * rest.basis
	if lead > 0.0:
		rest = rest.interpolate_with(next._raised, lead)
	var frame := rest
	if windup >= 1.0 or recovery == 0.0:
		frame = _contact
	elif windup >= 0.0:
		frame = _swing(rest, windup)
	elif recovery > 0.0:
		frame = _return_to_guard(rest, recovery)
	return frame.interpolate_with(_fallen, fall)


func _swing(rest: Transform3D, windup: float) -> Transform3D:
	# Hand und Handgelenk zeitlich versetzen. Die Waffenspitze bewegt
	# sich am Kontakt noch mit Schwung und folgt einer gekrümmten Bahn.
	var hand := smoothstep(_release, 1.0, windup)
	if _pole_length > 0.0:
		var extension := clampf((windup - _release) / (1.0 - _release), 0.0, 1.0)
		hand = extension * extension * (2.43 - 1.43 * extension)
	var turn := _release + 0.055
	var t := clampf((windup - turn) / (1.0 - turn), 0.0, 1.0)
	var wrist := t * t * (2.12 - 1.12 * t)
	var frame := rest.interpolate_with(_raised, smoothstep(0, _release, windup))
	frame.origin = frame.origin.lerp(_contact.origin, hand) + _arc * sin(PI * hand)
	frame.basis = frame.basis.slerp(_contact.basis, wrist)
	return frame


func _return_to_guard(rest: Transform3D, recovery: float) -> Transform3D:
	var t := minf(1.0, recovery / _brake)
	var brake := t * (2.0 - t)
	# Die Stange wird gleich zurückgezogen. Hiebwaffen schwingen erst
	# am Ziel vorbei, dann führt die Hand sie tief in die Deckung zurück.
	var frame := _contact.interpolate_with(_follow, brake)
	var back := smoothstep(_brake, 1.0, recovery)
	frame = frame.interpolate_with(rest, back)
	if _pole_length == 0.0:
		frame.origin += Vector3(-0.067, -0.064, -0.05) * sin(back * PI)
	return frame


# Greift der Gegner in den Stoß hinein, schiebt der Pilger die Hände
# weiter am Schaft nach vorn. Die Spitze bleibt auf der Angriffslinie.
func slide(distance: float, windup: float, recovery: float) -> float:
	if _pole_length == 0.0:
		return 0.0
	var short := clampf(_pole_length - _contact.origin.z + 0.09 - distance, 0.0, _pole_length - 1.0)
	var load := smoothstep(0.0, _release, windup) if recovery < 0 else 1.0 - smoothstep(0.22, 0.97, recovery)
	return short * load


func aim(grip: Transform3D, slide_distance: float) -> Transform3D:
	# Das hintere Ende neben der Hüfte vorbeiführen.
	var shift := 0.29 * smoothstep(0.0, 0.55, slide_distance)
	var outward := shift * smoothstep(-0.4, -0.095, grip.origin.x)
	grip.origin.x -= outward
	grip.basis = Basis(Vector3.UP, -atan2(outward, _pole_length - slide_distance)) * grip.basis
	return grip


# Auch beim Zurückweichen bleibt die Waffe starr zwischen beiden Händen.
# Die vordere Schulter begrenzt den hinteren Griff im Abstand des Schafts.
func fit(grip: Transform3D, rear: Vector3, front: Vector3) -> Transform3D:
	grip.origin = rear + (grip.origin - rear).limit_length(MAX_REACH)
	if two_handed:
		var center := front + grip.basis.z * forward_grip
		grip.origin = center + (grip.origin - center).limit_length(MAX_REACH)
	return grip


# Beide Arme folgen festen Griffpunkten. Der Ellenbogen liegt auf dem Kreis
# zwischen Schulter und Hand und beugt sich nach außen und unten.
static func reach(arm: Node3D, forearm: Node3D, hand: Vector3, pommel := Vector3.ZERO) -> void:
	var offset := hand - arm.position
	# Mit dem Arm geführte Beugeebene. Eine feste Raumachse kann bei
	# Stangenwaffen parallel zum Griff liegen und den Ellbogen umklappen.
	var axis := offset.normalized()
	var swing := Quaternion(Vector3.FORWARD, axis)
	var bend := swing * Vector3(signf(arm.position.x) * 0.74, -1.0, 0).normalized()
	var radius := sqrt(maxf(0.0, ARM_LENGTH * ARM_LENGTH - offset.length_squared() * 0.25))
	if not pommel.is_zero_approx():
		# Zeigt der Knauf zum Ärmel, den Ellenbogen auf demselben Kreis
		# nach außen führen. Die Hand und beide Armlängen bleiben fest.
		var alignment := (bend * radius - offset * 0.5).dot(pommel) / ARM_LENGTH
		var side := axis.cross(bend).dot(pommel)
		var swivel := clampf(1.25 * alignment + 0.55 * side, 0.0, PI * 0.5)
		bend = bend.rotated(axis, swivel)
	var elbow := arm.position.lerp(hand, 0.5) + bend * radius
	arm.basis = _segment(elbow - arm.position)
	forearm.position = elbow
	forearm.basis = _segment(hand - elbow)


static func _segment(direction: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.FORWARD, direction.normalized())).scaled_local(Vector3(1, 1, direction.length()))
