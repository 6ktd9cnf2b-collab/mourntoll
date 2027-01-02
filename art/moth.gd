extends RefCounted

const Wardrobe = preload("res://art/wardrobe.gd")
var _fore: Array[Node3D] = []
var _rear: Array[Node3D] = []
var _drive := 0.0


func _init(f) -> void:
	f._chest = Wardrobe.attach(f._hips, "MothBody", f._material)
	f._head = Wardrobe.attach(f._chest, "MothHead", f._material)
	f._head.position = Vector3(0, 0.16, -0.62)
	f._material.set_shader_parameter("glow", Color("ff9359"))
	f._material.set_shader_parameter("radiance", 0.021)
	for side: int in [-1, 1]:
		f._glow(f._head, Vector3(0.235 * side, 0.061, -0.258),
			Vector3(0.153, 0.18, 0.149), Color(1.25, 0.38, 0.08))
		f._glow(f._head, Vector3(0.23 * side, 0.12, -0.392),
			Vector3(0.034, 0.05, 0.032), Color(2.42, 2.04, 0.57))
		var label := "Left" if side < 0 else "Right"
		var wing := Wardrobe.attach(f._chest, "MothFore" + label, f._material)
		wing.position = Vector3(0.22 * side, 0.215, -0.24)
		_fore.append(wing)
		var tail := Wardrobe.attach(f._chest, "MothRear" + label, f._material)
		tail.position = Vector3(0.21 * side, 0.086, 0.27)
		_rear.append(tail)


func pose(f, delta: float, moving: bool, lift: float, strike: float) -> void:
	var target := 1.0 if moving or f._peaceful else 0.0
	_drive = move_toward(_drive, target, 4.5 * delta) if delta > 0 else target
	var t: float = f._time
	var fall: float = smoothstep(0, 1, f._fall)
	var flight := sin(13.3 * t + sin(t * 0.87))
	var hover := 1.24 + 0.042 * sin(t * 3.2) + (0.32 - 0.088 * flight) * _drive
	f._hips.position = Vector3.UP * lerpf(hover + 0.29 * lift - 0.18 * strike, 0.34, fall) + f._response.shift
	f._chest.rotation = Vector3(-0.15 * _drive - 0.035 * flight + 0.32 * lift - 0.28 * strike,
		0.04 * sin(t * 1.83), 0.089 * sin(t * 3.5) * _drive)
	f._chest.rotation = f._chest.rotation.lerp(Vector3(-0.16, 0, 0.064), fall) + f._response.turn
	f._head.rotation = Vector3(-0.15 * lift + 0.09 * strike, sin(t * 2.0) * 0.16, 0) + f._response.gaze
	# Die hinteren Flügel schlagen leicht verzögert. Beim Ausholen
	# richten sich zuerst die Vorderflügel mit den Augenflecken auf.
	var ripple := 0.084 + _drive * 0.39
	var front := 0.38 + ripple * flight + 0.64 * lift - 0.58 * strike
	var back := 0.23 + ripple * sin(13.3 * t + sin(t * 0.87) - 0.57) + 0.18 * lift - 0.31 * strike
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_fore[i].rotation.z = side * lerpf(front, -0.16, fall)
		_rear[i].rotation.z = side * lerpf(back, -0.21, fall)
