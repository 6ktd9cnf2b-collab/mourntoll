extends RefCounted

const Wardrobe = preload("res://art/wardrobe.gd")
const FORE := 0.61
const HIND := 0.65
const STRIDE := 2.08
var _arms: Array[Node3D] = []
var _fans: Array[Node3D] = []
var _step := 0.0
var _drive := 0.0


func _init(f) -> void:
	var stag: bool = f.kind == "stag"
	var beast := "Stag" if stag else "Owl"
	f._chest = Wardrobe.attach(f._hips, beast + "Body", f._material)
	f._head = Wardrobe.attach(f._chest, beast + "Head", f._material)
	f._head.position = Vector3(0, 0.79, -0.81) if stag else Vector3(0, 0.675, -0.067)
	f._material.set_shader_parameter("glow", Color("9effae" if stag else "acdeff"))
	f._material.set_shader_parameter("radiance", 0.024)
	for side: int in [-1, 1]:
		if stag:
			f._glow(f._head, Vector3(0.236 * side, 0.046, -0.331),
				Vector3(0.108, 0.055, 0.099), Color(0.48, 2.7, 1.22))
			_leg(f, side, false)
			_leg(f, side, true)
		else:
			f._glow(f._head, Vector3(0.261 * side, 0.021, -0.644),
				Vector3(0.177, 0.177, 0.082), Color(2.8, 1.11, 0.23))
			f._glow(f._head, Vector3(0.261 * side, 0.03, -0.681),
				Vector3(0.083, 0.104, 0.029), Color("171421"))
			f._glow(f._head, Vector3(0.24 * side, 0.056, -0.699),
				Vector3(0.031, 0.031, 0.028), Color(2.7, 2.7, 2.7))
			var label := "Left" if side < 0 else "Right"
			var wing := Wardrobe.attach(f._chest, label + "Wing", f._material)
			wing.position = Vector3(0.429 * side, 0.328, 0)
			_arms.append(wing)
			var fan := Wardrobe.attach(wing, label + "Fan", f._material)
			fan.position = Vector3(0.85 * side, 0, 0)
			_fans.append(fan)


func _leg(f, side: int, rear: bool) -> void:
	var label := "Hind" if rear else "Fore"
	var thigh := Wardrobe.attach(f._hips, label + "Thigh", f._material)
	thigh.position = Vector3(0.213 * side, 0.0, 0.553 if rear else -0.438)
	f._legs.append(thigh)
	var shin := Wardrobe.attach(thigh, label + "Shin", f._material)
	shin.position.y = -HIND if rear else -FORE
	f._boots.append(shin)
	var hoof := Wardrobe.attach(shin, "Hoof", f._material)
	hoof.position.y = shin.position.y
	f._feet.append(hoof)


func pose(f, delta: float, moving: bool, distance: float, lift: float, strike: float) -> void:
	var target := 1.0 if moving else 0.0
	_drive = move_toward(_drive, target, delta * 6.0) if delta > 0 else target
	if f.kind == "stag":
		if moving:
			_step = fposmod(_step + maxf(distance, 0.0) / STRIDE, 1.0)
		elif _drive == 0.0:
			_step = 0.0
		_trot(f, lift, strike)
	else:
		_flight(f, lift, strike)
	f._head.rotation += f._response.gaze
	if f._peaceful:
		_watch(f)


func _watch(f) -> void:
	var t: float = f._time
	if f.kind == "owl":
		# Kurze Kopfdrehungen mit langen Blickpausen.
		var glance := smoothstep(-0.15, 0.15, sin(t * 0.94 - 1.97))
		f._head.rotation.y = lerpf(0.39, -0.84, glance) + sin(t * 1.7) * 0.05
		f._head.rotation.z = 0.21 * sin(t * 2.3) * glance
	else:
		var dip := smoothstep(0.36, 0.94, sin(t * 0.78 - 1.52))
		f._head.rotation.x -= 0.65 * dip
		f._head.rotation.y += 0.34 * sin(t * 0.98) * (1.0 - dip)
		f._chest.rotation.x -= 0.065 * dip


func _trot(f, lift: float, strike: float) -> void:
	var fall: float = smoothstep(0, 1, f._fall)
	var stomp := lift if f.follow_up else 0.0
	var bow := 0.0 if f.follow_up else lift
	var bob := 0.043 * sin(TAU * _step * 2.0) * _drive
	var h := 1.276 + bob - 0.12 * bow - 0.102 * strike
	f._hips.position = Vector3.UP * lerpf(h, 0.36, fall) + f._response.shift
	f._chest.position.y = 0.09 + 0.14 * stomp
	f._chest.rotation = Vector3(0.35 * stomp - 0.18 * bow - 0.21 * strike, 0.0, fall * 1.39)
	f._chest.rotation += f._response.turn
	f._head.rotation = Vector3(-0.02 + 0.043 * sin(3 * f._time) - bow * 0.84 + strike * 0.19,
		0.113 * sin(1.47 * f._time) + 0.25 * strike, 0.065 * sin(1.87 * f._time))
	for i in 4:
		var rear := i % 2 == 1
		var cycle := fposmod(_step + (0.5 if i in [1, 2] else 0.0), 1.0)
		# Diagonale Paare traben gemeinsam. In der Stützphase gleichen
		# die Hufe genau die zurückgelegte Strecke des Körpers aus.
		var z := 0.0
		var rise := 0.0 if rear else 0.38 * stomp
		if cycle < 0.42:
			z = STRIDE * (cycle - 0.21)
		else:
			var swing := (cycle - 0.42) / 0.58
			z = STRIDE * 0.21 * cos(PI * swing)
			rise += 0.232 * sin(PI * swing) * _drive
		z *= _drive
		z -= f._response.shift.z
		var drop := lerpf(h, 0.379, fall) - 0.157 - rise
		drop += f._response.shift.y
		var length := HIND if rear else FORE
		var bend := acos(clampf(Vector2(drop, z).length() / (2 * length), 0.0, 1.0))
		bend *= 1.0 if rear else -1.0
		var angle := atan2(-z, drop)
		f._legs[i].rotation.x = angle + bend
		f._boots[i].rotation.x = -2 * bend
		f._feet[i].rotation.x = bend - angle - rise * 0.87


func _flight(f, lift: float, strike: float) -> void:
	var fall: float = smoothstep(0, 1, f._fall)
	var beat := sin(9.0 * f._time)
	var glide := _drive * (1.0 - fall)
	var h := 1.083 + 0.019 * sin(f._time * 3.0) + (0.41 - 0.097 * beat) * glide + 0.49 * lift
	f._hips.position = Vector3.UP * lerpf(h, 0.32, fall) + f._response.shift
	f._chest.rotation = Vector3(-0.37 * glide + 0.18 * lift - 0.32 * strike, 0, -fall * 1.42)
	f._chest.rotation += f._response.turn
	f._head.rotation = Vector3(0.22 * glide + 0.128 * strike, sin(f._time * 2.3) * 0.24,
		sin(1.7 * f._time) * 0.14 * (1.0 - lift))
	var spread := maxf(glide, minf(1, lift + strike))
	var sweep := -0.42 * (1.0 - spread) + 0.53 * beat * glide + 0.89 * lift - 0.25 * strike
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation = Vector3(-0.21, -side * (1.0 - spread) * 0.52, side * sweep)
		_fans[i].rotation = Vector3(0, -side * 1.34 * (1.0 - spread),
			side * (0.42 * sin(9.0 * f._time - 0.98) * glide - 0.25 * lift))
