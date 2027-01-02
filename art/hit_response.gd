extends RefCounted

# Eine laufende Reaktion pro Figur. Folgetreffer ersetzen den Impuls.
var active := false
var turn := Vector3.ZERO
var gaze := Vector3.ZERO
var shift := Vector3.ZERO
var step := Vector3.ZERO
var hop := 0.0
var land := 0.0
var _age := 0.0
var _duration := 0.0
var _weight := 0.0
var _balance := 0.0
var _heavy := false
var _thrust := false
var _planted := false


func reset() -> void:
	active = false
	turn = Vector3.ZERO
	gaze = Vector3.ZERO
	shift = Vector3.ZERO
	step = Vector3.ZERO
	hop = 0.0
	land = 0.0


func start(kind: String, cue: StringName, grouped: bool) -> void:
	active = true
	_age = 0.0
	_balance = 1.0
	_heavy = cue == &"heavy"
	_thrust = cue == &"thrust"
	# Bei leichten Treffern bleiben die Füße der Skeletttrupps stehen.
	# So können sie auch beim Wanken die vorberechnete Beinstellung behalten.
	_planted = grouped and not _heavy
	step = Vector3.ZERO
	shift = Vector3.ZERO
	_duration = 0.94 if _heavy else 0.46 if _thrust else 0.58
	_weight = 1.0 if _heavy else 0.43 if _thrust else 0.64
	if kind in ["troll", "bridge_troll", "boss", "bell_golem", "root_elder", "ash_drake", "stag"]:
		_duration *= 1.19
		_weight *= 0.66
	elif kind.begins_with("skeleton"):
		_weight *= 1.22


func _pulse(t: float, start_at: float, peak: float, end: float) -> float:
	return smoothstep(start_at, peak, t) * (1.0 - smoothstep(peak, end, t))


func advance(f, delta: float, moving: bool, attacking: bool) -> void:
	_age += delta
	if _age >= _duration or f._fall > 0.0:
		reset()
		return
	var t := _age / _duration
	var local: Vector3 = f.basis.orthonormalized().transposed() * f._impulse
	var axis := local.normalized()
	# Hände und Standfuß müssen beim Gegenangriff wieder frei sein.
	_balance = move_toward(_balance, 0.0 if moving or attacking else 1.0, delta * 9.0)
	var force := _weight * (0.25 if attacking else 0.72 if moving else 1.0)
	var snap := _pulse(t, 0.0, 0.13, 0.44)
	var catch := _pulse(t, 0.17, 0.43, 0.83)
	var settle := _pulse(t, 0.48, 0.72, 1.0)
	var side := axis.x + axis.z * (-0.32 if _heavy else 0.24)
	var sway := side * (snap - 0.86 * catch + 0.32 * settle) * force
	var lean := (0.42 * snap - 0.31 * catch + 0.09 * settle) * force
	var lag := (_pulse(t, 0.07, 0.21, 0.4) - catch) * force
	# Der kurze Kontakt bleibt auch im Lauf spürbar. Bei einem Stoß in
	# den Rücken hält der Pilger den Kopf hinter dem Waffengriff.
	var p: float = 1.0 - f._recoil
	var pulse := (0.09 + 0.91 * smoothstep(0.0, 0.24, p)) * (1.0 - smoothstep(0.24, 1.0, p))
	var pitch := local.z * pulse + axis.z * lean
	if f.kind == "hero" and axis.z < 0.0:
		pitch *= 0.32
	var roll := -local.x * pulse - 0.42 * sway
	if _thrust:
		roll *= 1.0 - smoothstep(0.12, 0.24, _age)
	turn = Vector3(pitch, local.x * 0.48 * pulse + 0.53 * sway, roll)
	gaze = Vector3(0.24 * lag * axis.z, -0.39 * sway, -0.2 * lag * axis.x)
	if _planted:
		return
	var retreat := _pulse(t, 0.01, 0.27, 0.9)
	shift = (axis * (0.27 * retreat) - Vector3.UP * (0.13 * catch + 0.05 * snap)) * _weight * _balance
	if f.kind == "hound":
		hop = _pulse(t, 0.0, 0.17, 0.37) * force
		land = _pulse(t, 0.18, 0.36, 0.78) * force
		shift *= 1.45
		turn.x = axis.z * (0.36 * hop - 0.23 * land + 0.22 * pulse)
	elif _heavy:
		var plant := smoothstep(0.04, 0.26, t) - smoothstep(0.62, 0.94, t)
		step = (axis * (0.34 * plant) + Vector3.UP * (0.11 * sin(PI * plant))) * _weight * _balance


func paw(i: int) -> Vector3:
	var front := i % 2 == 0
	var t := _age / _duration - (0.05 if i >= 2 else 0.0)
	var plant := _pulse(t, 0.0 if front else 0.06, 0.29, 0.94)
	var lift := sin(PI * plant) * (0.17 if front else 0.08)
	return Vector3(0, lift * _weight * _balance, shift.z * 1.09)
