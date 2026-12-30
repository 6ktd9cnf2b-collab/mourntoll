extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Loot = preload("res://game/loot.gd")
const SOLE := 0.07
const SETTLE := 0.09

var stepped := false
var drive := 0.0
# Eine Einheit zwischen zwei aufeinanderfolgenden Bodenkontakten.
var _steps := 0.0
var _stop := 2.0
var _resume := 1.0
var _ankles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


func reset() -> void:
	_steps = 0.0
	_stop = 2.0
	_resume = 1.0
	stepped = false
	drive = 0.0


func move(f, delta: float, walking: bool, distance: float, lift: float, fatigue: float) -> float:
	var previous_steps := _steps
	var length := _advance(f, delta, walking, distance, lift, fatigue)
	var weight := smoothstep(0.0, 0.36, _steps) * (1.0 - smoothstep(0.0, 2.0, _stop))
	drive = lerpf(drive, weight, _resume)
	var hips := _balance(f, lift, fatigue)
	var left := _ankle(f, 0, length)
	var right := _ankle(f, 1, length)
	if _resume < 1.0:
		var travel := (_steps - previous_steps) * length
		left = _blend(_ankles[0], left, travel)
		right = _blend(_ankles[1], right, travel)
	_ankles[0] = left
	_ankles[1] = right
	hips.y = minf(hips.y, minf(_limit(f, 0, left, hips), _limit(f, 1, right, hips)))
	_bend(f, 0, left, hips)
	_bend(f, 1, right, hips)
	var fallen := 0.23
	if f.armor_id in f.Armor.SHIELDS and f._stance.two_handed:
		fallen += 0.24
	f._hips.position = hips.lerp(Vector3.UP * fallen, f._fall)
	f._hips.rotation.x = f._fall * PI / 2.0
	# Die Waffenhand schwingt mit dem gegenüberliegenden Bein nach vorn.
	return sin(PI * (0.24 - _steps)) * drive * (0.2 if f.kind == "cantor" else 1.0)


func _advance(f, delta: float, walking: bool, distance: float, lift: float, fatigue: float) -> float:
	var speed: float = Encounter.HERO_SPEED if f._stance else Encounter.Enemy.SPEED[f.kind]
	var cadence: float = f._stance.cadence if f._stance else (9.0 if f.kind in ["warden", "boss"] else 14.0)
	var length := speed * PI / cadence
	stepped = false
	if walking and distance != 0.0:
		if _stop == 2.0:
			_steps = 0.0
		elif _stop > 0.0:
			_resume = 0.0
		var travel := distance if distance >= 0.0 else speed * delta
		var next := _steps + travel / length
		stepped = floori(next) != floori(_steps)
		_steps = next
		_stop = 0.0
	else:
		var settle := SETTLE
		if lift > 0.0 and not f.weapon_id.is_empty():
			# Beide Füße nacheinander absetzen und die letzten 10 % des
			# Ausholens auch mit dem schnellen Dolch im festen Stand verbringen.
			settle = minf(SETTLE, 0.45 * Loot.STRIKES[f.weapon_id].windup)
		_stop = minf(2.0, _stop + delta / settle)
		if fatigue >= 1.0 or delta == 0.0:
			_stop = 2.0
	_resume = 1.0 if _stop == 2.0 else minf(1.0, _resume + delta / SETTLE)
	return length / absf(f.scale.z)


func _blend(previous: Vector3, next: Vector3, travel: float) -> Vector3:
	# Bei erneutem Laufbefehl aus der Bremsstellung anschwingen. Einen Fuß,
	# der noch am gleichen Ort aufsetzt, dabei nicht vom Boden lösen.
	if previous.is_equal_approx(next + Vector3.FORWARD * travel):
		return next
	var ankle := previous.lerp(next, _resume)
	ankle.y += 0.018 * sin(PI * _resume)
	return ankle


func _balance(f, lift: float, fatigue: float) -> Vector3:
	var brace := 0.042
	if f.kind == "stalker":
		brace = 0.12
	elif f.kind == "boss" or (f._stance and f._stance.two_handed):
		brace = 0.082
	# Beim Ausholen über dem hinteren Fuß, beim Treffen über dem vorderen.
	var hips := Vector3(0.035 * (lift - fatigue), 0.861 - brace * lift - 0.052 * fatigue,
		0.074 * lift - 0.035 * fatigue)
	var run := Vector3(-0.027 * cos((_steps - 0.22) * PI),
		0.818 - 0.03 * cos((_steps - 0.25) * TAU), 0.0)
	return hips.lerp(run, drive)


func _ankle(f, i: int, length: float) -> Vector3:
	var side := -1.0 if i == 0 else 1.0
	var width := 0.2 if f._stance and f._stance.two_handed else 0.17
	var guard := Vector3(side * width, SOLE, side * 0.145)
	if _stop == 2.0:
		return guard
	# Im Standabschnitt bleibt die Sohle in Weltkoordinaten fest. Beim Sprint
	# ist dieser Abschnitt kürzer als ein Schritt, beide Füße lösen sich kurz.
	var t := fmod(_steps + i, 2.0)
	var support := minf(1.0, (0.4 + f._stance.step * 0.26 if f._stance else 0.55) / length)
	var push := support * length
	var foot := Vector3(0.13 * side, SOLE, f._legs[i].position.z + 0.035 - 0.5 * push)
	# Beim Antritt stößt der vordere Fuß aus der bestehenden Stellung ab.
	if _steps < 1.5 and i == 0:
		var start := (guard.z - foot.z) / length
		var blend := smoothstep(support - start, maxf(1.0, support + 0.39), t)
		t += start * (1.0 - blend)
		foot.x = lerpf(guard.x, foot.x, blend)
	if t <= support:
		foot.z += t * length
	else:
		var u := (t - support) / (2.0 - support)
		var arc := sin(u * PI)
		var sprint := smoothstep(0.45, 1.05, length)
		foot.y += arc * (0.092 + sprint * 0.164)
		foot.z += push * (1.0 - smoothstep(0.15, 0.97, u))
		foot.z += length * (2.0 - support) * u * (1.0 - u) * (1.0 - 2.0 * u)
	if _steps < 0.42 and i == 1:
		foot = guard.lerp(foot, smoothstep(0.0, 0.42, _steps))
		foot.y += 0.035 * sin(PI * _steps / 0.42)
	# Beim Bremsen zuerst das Schwungbein und dann das Standbein absetzen.
	var stop := clampf(_stop - (1.0 if t < 1.0 else 0.0), 0.0, 1.0)
	foot = foot.lerp(guard, smoothstep(0.0, 1.0, stop))
	foot.y += 0.048 * sin(PI * stop)
	return foot


func _limit(f, i: int, ankle: Vector3, hips: Vector3) -> float:
	# Bei weitem Ausfallschritt das Becken senken, kein Gelenk strecken.
	var reach: float = f._boots[i].position.length() + f._feet[i].position.length() - 0.004
	var offset: Vector3 = ankle - hips - f._legs[i].position
	return ankle.y + sqrt(maxf(0.0, reach * reach - offset.x ** 2 - offset.z ** 2))


func _bend(f, i: int, ankle: Vector3, hips: Vector3) -> void:
	var thigh: Node3D = f._legs[i]
	var shin: Node3D = f._boots[i]
	var foot: Node3D = f._feet[i]
	var axis := ankle - hips - thigh.position
	var direction := axis.normalized()
	# Dreieck aus Hüfte, Knie und Knöchel. Das Knie weist immer nach vorn.
	var along := (shin.position.length_squared() - foot.position.length_squared()
		+ axis.length_squared()) / (2.0 * axis.length())
	var radius := sqrt(maxf(0.0, shin.position.length_squared() - along * along))
	var knee := direction * along + Vector3.FORWARD.slide(direction).normalized() * radius
	var upper := Basis(Quaternion(shin.position.normalized(), knee.normalized()))
	var lower := Basis(Quaternion(foot.position.normalized(), (axis - knee).normalized()))
	var toe := Basis(Vector3.RIGHT, -2.35 * (ankle.y - SOLE))
	if f._fall > 0.0:
		upper = upper.slerp(Basis.IDENTITY, f._fall)
		lower = lower.slerp(Basis.IDENTITY, f._fall)
		toe = toe.slerp(Basis.IDENTITY, f._fall)
	thigh.basis = upper
	shin.basis = upper.transposed() * lower
	foot.basis = lower.transposed() * toe
