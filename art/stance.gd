extends RefCounted

const Weapon = preload("res://art/weapon.gd")
const Loot = preload("res://game/loot.gd")

var two_handed: bool
var cadence: float
var step: float
var _ready: Transform3D
var _raised: Transform3D
var _contact: Transform3D
var _follow: Transform3D
var _fallen: Transform3D
var _turn: float


func _init(id: String) -> void:
	two_handed = Weapon.two_handed(id)
	var reach := Weapon.grip_distance(id)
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
		_ready = _hold(-0.43, 0.23, -0.12, 0.42, -0.78)
		_raised = _hold(-0.47, 0.37, 0.12, 0.08, -0.28)
		_contact = _hold(-0.06, 0.44, -reach, 0.02, -0.03)
		_follow = _hold(-0.22, 0.31, -0.32, 0.03, -0.11)
	elif two_handed:
		cadence = 11.0
		step = 0.76
		_turn = 0.11
		_ready = _hold(-0.27, 0.15, -0.37, 0.75, -0.85)
		_raised = _hold(-0.17, 0.75, -0.32, 1.65, 0.35)
		_contact = _hold(-0.06, 0.48, -reach, -0.08, -0.04)
		_follow = _hold(0.03, 0.24, -0.45, -0.36, -0.41)
	elif id == "dirk":
		cadence = 15.5
		step = 0.58
		_ready = _hold(-0.45, 0.29, -0.43, 0.21, 0.38)
		_raised = _hold(-0.56, 0.13, -0.22, 0.13, 0.18)
		_contact = _hold(-0.08, 0.38, -reach, 0.14, -0.16)
		_follow = _hold(-0.05, 0.54, -0.52, 0.55, -0.54)
	else:
		var heavy := style == &"heavy"
		cadence = 12.5 if heavy else 14.0
		_ready = _hold(-0.46, 0.2, -0.37, 0.70 if heavy else 0.34, 0.46)
		_raised = _hold(-0.58, 0.86 if heavy else 0.63, -0.2, 1.2 if heavy else 0.65, 1.24)
		_contact = _hold(-0.1, 0.44, -reach, -0.05, -0.13)
		_follow = _hold(0.07, 0.24, -0.57, -0.53 if heavy else -0.32, -0.97)


func _hold(x: float, y: float, z: float, pitch: float, yaw: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), Vector3(x, y, z))


func carry(stride: float) -> Transform3D:
	# Im Gespräch bleiben auch lange Spitzen vom Gegenüber abgewandt.
	if two_handed:
		return _hold(-0.19, 0.11, -0.37 + 0.04 * stride, 1.18, -PI / 2)
	return _hold(-0.45, 0.06, -0.09 + 0.12 * stride, -0.96 + 0.06 * stride, 0.51)


func grip(stride: float, windup: float, recovery: float, fall: float) -> Transform3D:
	var rest := _ready
	rest.origin.z += stride * _turn
	rest.basis = Basis(Vector3.RIGHT, -stride * _turn) * rest.basis
	var frame := rest
	# Ohne erneute Quaternion-Interpolation bleibt das Kontaktbild exakt gleich.
	if windup >= 1.0 or (recovery >= 0.0 and recovery <= 0.05):
		frame = _contact
	elif windup >= 0.0:
		var high := 0.64 if two_handed else 0.52
		frame = rest.interpolate_with(_raised, smoothstep(0, high, windup))
		frame = frame.interpolate_with(_contact, smoothstep(high, 1.0, windup))
	elif recovery >= 0.0:
		# Der erste Physikschritt kann schon einen Teil der Erholung enthalten.
		frame = _contact.interpolate_with(_follow, smoothstep(0.05, 0.34, recovery))
		frame = frame.interpolate_with(rest, smoothstep(0.35, 1.0, recovery))
	return frame.interpolate_with(_fallen, fall)


# Beide Arme folgen festen Griffpunkten. Der Ellenbogen liegt auf dem Kreis
# zwischen Schulter und Hand und beugt sich nach außen und unten.
static func reach(arm: Node3D, forearm: Node3D, hand: Vector3) -> void:
	var offset := hand - arm.position
	var side := Vector3(signf(arm.position.x), -1.0, 0.5)
	var bend := side.slide(offset.normalized()).normalized()
	var radius := sqrt(maxf(0.0, 0.4 * 0.4 - offset.length_squared() * 0.25))
	var elbow := arm.position.lerp(hand, 0.5) + bend * radius
	arm.basis = _segment(elbow - arm.position)
	forearm.position = elbow
	forearm.basis = _segment(hand - elbow)


static func _segment(direction: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.FORWARD, direction.normalized())).scaled_local(Vector3(1, 1, direction.length()))
