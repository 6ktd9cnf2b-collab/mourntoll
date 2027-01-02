extends RefCounted

const Encounter = preload("res://game/encounter.gd")
const Loot = preload("res://game/loot.gd")
const Stance = preload("res://art/stance.gd")
const SOLE := 0.07
const SETTLE := 0.09

var stepped := false
var drive := 0.0
var roll := 0.0
var twist := 0.0
# Eine Einheit zwischen zwei aufeinanderfolgenden Bodenkontakten.
var _steps := 0.0
var _stop := 2.0
var _resume := 1.0
var _resting := false
var _wide_stance := false
var _ankles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _frame := Transform3D.IDENTITY
var _tracking := false
var _supports: Array[Support] = [Support.new(), Support.new()]


class Support:
	var yaw := 0.0
	var offset := Vector3.ZERO
	var weight := 0.0

	func reset() -> void:
		yaw = 0.0
		offset = Vector3.ZERO
		weight = 0.0

	func plant(previous: Vector3, target: Vector3, hip: Vector3, frame: Transform3D,
			turn: float, delta: float, stop: float) -> Vector3:
		if stop < 1.0 and previous.y <= SOLE + 0.003 and target.y <= SOLE + 0.003:
			# Der Anker bleibt in der Bewegungsebene. Erst nach dem
			# Fixieren beider Standpunkte folgt die Höhe je Fuß.
			var anchor := frame * previous
			anchor.y = SOLE
			weight = 1.0
			# Vor einem Überkreuzen der Beine oder Verdrehen des Knies abstoßen.
			if anchor.x * hip.x > 0.0 and absf(yaw + turn) < 0.95 \
					and Vector2(anchor.x - hip.x, anchor.z - hip.z).length() < 0.39:
				offset = anchor - target
				yaw += turn
				return anchor
		# Beim Abheben den Versatz weich in die normale Flugbahn zurückführen.
		weight = minf(2.0 - stop, move_toward(weight, 0.0, delta / SETTLE))
		if weight == 0.0:
			reset()
			return target
		return target + offset * smoothstep(0.0, 1.0, weight) + Vector3.UP * 0.055 * sin(PI * weight)


func reset() -> void:
	_steps = 0.0
	_stop = 2.0
	_resume = 1.0
	_resting = false
	_tracking = false
	for support in _supports:
		support.reset()
	stepped = false
	drive = 0.0
	roll = 0.0
	twist = 0.0


func move(f, delta: float, walking: bool, distance: float, lift: float, fatigue: float,
		windup: float = -1.0, recovery: float = -1.0) -> float:
	# Erst nach dem Abbremsen sind die Beine starr. Die schwebenden
	# Zauberer verschieben ihr Becken nach jedem Aufruf erneut.
	var resting: bool = (not walking and _stop == 2.0 and f._fall == 0.0
		and windup < 0.0 and recovery < 0.0 and lift == 0.0 and fatigue == 0.0
		and f.kind != "mage" and f.kind != "cantor"
		and f._response.shift == Vector3.ZERO and f._response.step == Vector3.ZERO)
	if resting:
		var wide: bool = f._stance and f._stance.two_handed
		if _resting and wide == _wide_stance:
			return 0.0
		_wide_stance = wide
	_resting = resting
	var previous_steps := _steps
	var length := _advance(f, delta, walking, distance, lift, fatigue)
	var weight := smoothstep(0.0, 0.36, _steps) * (1.0 - smoothstep(0.0, 2.0, _stop))
	drive = lerpf(drive, weight, _resume)
	# In der Mitte der Stützphase trägt ein Bein das Gewicht. Beim
	# Abstoßen kommt die andere Hüfte nach vorn, ehe der Fuß aufsetzt.
	var support := minf(1.0, (0.4 + f._stance.step * 0.26 if f._stance else 0.55) / length)
	var phase := (_steps - support * 0.5) * PI
	var stride := -sin(phase) * drive * (0.2 if f.kind == "cantor" else 1.0)
	var grounded: bool = f.kind not in ["mage", "cantor"]
	roll = -0.062 * cos(phase) * drive if grounded else 0.0
	twist = -0.077 * stride if grounded else 0.0
	f._hips.rotation = Vector3(0, twist, roll)
	var hips := _balance(f, phase, lift, fatigue, windup, recovery)
	var left := _ankle(f, 0, length, support)
	var right := _ankle(f, 1, length, support)
	var spin := 0.0
	var air := 0.0
	if (f.follow_up or f.combo == 3) and f._stance and not f._peaceful and f._fall == 0.0:
		var planted: float = (1.0 - drive) * (1.0 - f._relax)
		var press := smoothstep(0.1, 0.82, windup) if recovery < 0 else 1.0 - smoothstep(0.15, 0.85, recovery)
		var motion: int = f._stance.technique
		match f.combo:
			2: motion = Stance.Move.SWEEP
			3: motion = Stance.Move.SPIN
			4:
				if motion == Stance.Move.SPIN and f._stance.two_handed:
					motion = Stance.Move.LEAP
		match motion:
			Stance.Move.SPIN:
				spin = TAU * _pivot_progress(recovery)
				if windup >= 0.0:
					left.y += 0.085 * sin(PI * press) * planted
				right.y += 0.14 * sin(spin * 0.5) * planted
			Stance.Move.LEAP:
				var flight := clampf((windup - 0.11) / 0.89, 0.0, 1.0)
				air = 4.0 * flight * (1.0 - flight) * 0.24 * planted
				right.y += air * 0.64
				left.z -= air * 0.5
			Stance.Move.LUNGE, Stance.Move.THRUST:
				var extension := press * planted
				left.z -= 0.22 * extension
				left.y += 0.07 * sin(PI * press) * planted
				hips += Vector3(-0.035, -0.07, -0.045) * extension
			Stance.Move.SWEEP:
				right.y += 0.08 * sin(PI * press) * planted
				hips.x -= press * planted * 0.08
	if _resume < 1.0:
		var travel := (_steps - previous_steps) * length
		left = _blend(_ankles[0], left, travel)
		right = _blend(_ankles[1], right, travel)
	_plant_feet(f, left, right, delta)
	left = _ankles[0]
	right = _ankles[1]
	if f._response.active:
		hips += f._response.shift
		# Nur der Fuß auf der Ausweichseite löst sich vom Boden.
		var step: Vector3 = f._response.step
		if step.x + step.z < 0.0:
			left += step
		else:
			right += step
	if f.ground_height.is_valid():
		left.y += _ground_offset(f, left)
		right.y += _ground_offset(f, right)
	hips.y = minf(hips.y, minf(_limit(f, 0, left, hips), _limit(f, 1, right, hips)))
	_bend(f, 0, left, hips)
	_bend(f, 1, right, hips)
	var fallen := 0.23
	if f.armor_id in f.Armor.SHIELDS and f._stance.two_handed:
		fallen += 0.24
	# Die Drehung schwenkt um den vorderen Fuß. Der Waffenarm und der
	# hintere Fuß folgen derselben Bewegung, ohne den Standfuß zu versetzen.
	if spin > 0.0:
		var pivot := Vector3(left.x, 0.0, left.z)
		hips = pivot + (hips - pivot).rotated(Vector3.UP, spin)
	hips.y += air
	f._hips.position = hips.lerp(Vector3.UP * fallen, f._fall)
	if f._fall > 0.0 or spin > 0.0:
		f._hips.basis = Basis.from_euler(Vector3(f._fall * PI / 2.0, spin, 0.0)) * f._hips.basis
	return stride


# Über die ganze Erholung um den Standfuß drehen. Der kurze Dolchhieb
# braucht die gleichmäßige Mitte, sonst reißt der freie Arm seitlich aus.
static func _pivot_progress(t: float) -> float:
	const RAMP := 0.14
	t = clampf(t, 0.0, 1.0)
	var edge := minf(t, 1.0 - t)
	var distance := edge * edge / (2 * RAMP) if edge < RAMP else edge - RAMP / 2
	var part := distance / (1.0 - RAMP)
	return part if t < 0.5 else 1.0 - part


func _ground_offset(f, ankle: Vector3) -> float:
	var point: Vector3 = f.transform * ankle
	var floor_y: float = f.ground_height.call(Vector2(point.x, point.z))
	return (floor_y - f.position.y) / f.scale.y


func _plant_feet(f, left: Vector3, right: Vector3, delta: float) -> void:
	var track: bool = _stop < 2.0 and delta > 0.0 and f._fall == 0.0 \
		and f.shuffle.is_zero_approx()
	if track and _tracking:
		var turn: float = f.basis.z.signed_angle_to(_frame.basis.z, Vector3.UP)
		if not is_zero_approx(turn) or _supports[0].weight > 0.0 or _supports[1].weight > 0.0:
			var relative: Transform3D = f.transform.affine_inverse() * _frame
			left = _supports[0].plant(_ankles[0], left, f._legs[0].position, relative, turn, delta, _stop)
			right = _supports[1].plant(_ankles[1], right, f._legs[1].position, relative, turn, delta, _stop)
	elif _tracking:
		for support in _supports:
			support.reset()
	_tracking = track
	if track:
		_frame = f.transform
	_ankles[0] = left
	_ankles[1] = right


func _advance(f, delta: float, walking: bool, distance: float, lift: float, fatigue: float) -> float:
	var speed: float = Encounter.HERO_SPEED if f.kind == "hero" else Encounter.Enemy.SPEED[f.kind]
	var cadence: float = 9.0 if f.kind in ["warden", "boss", "troll"] else 14.0
	if f.kind == "hero" or f.kind == "gnome":
		cadence = f._stance.cadence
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
		if lift > 0.0 and f.kind == "hero" and not f.weapon_id.is_empty():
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


func _balance(f, phase: float, lift: float, fatigue: float, windup: float, recovery: float) -> Vector3:
	var hips := Vector3.UP * 0.861
	if f.kind != "cantor" and (windup >= 0.0 or recovery >= 0.0):
		hips += _transfer(f, windup, recovery) * (1.0 - f._relax)
	elif lift > 0.0 or fatigue > 0.0:
		# Der schwebende Kantor folgt weiter dem Heben des Stabs.
		hips += Vector3(0.035 * (lift - fatigue), -0.042 * lift - 0.052 * fatigue,
			0.074 * lift - 0.035 * fatigue)
	var heavy: bool = f.kind in ["warden", "boss", "troll"]
	var width := 0.054 if heavy else 0.042
	var spring := 0.021 if heavy else 0.032
	var run := Vector3(-width * cos(phase), 0.818 - spring * cos(2.0 * phase), 0.0)
	return hips.lerp(run, drive)


func _transfer(f, windup: float, recovery: float) -> Vector3:
	# Becken relativ zum Stand. Positives Z belastet das rechte, hintere Bein.
	var loaded := Vector3(0.042, -0.052, 0.085)
	var impact := Vector3(-0.046, -0.061, -0.07)
	var release := 0.47 if f._stance else 0.68
	var spring := 0.018
	var style: StringName = Loot.STRIKES[f.weapon_id].impact if f.weapon_id in Loot.STRIKES else &"blade"
	if f._stance and f._stance.technique == Stance.Move.LUNGE:
		loaded = Vector3(0.029, -0.031, 0.072)
		impact = Vector3(-0.035, -0.041, -0.055)
		release = 0.49
		spring = 0.011
	elif f.kind == "lancer" or style == &"thrust":
		loaded = Vector3(0.032, -0.058, 0.09)
		impact = Vector3(-0.045, -0.106, -0.096)
		spring = 0.021
	elif f.kind in ["warden", "boss"] or (f._stance and f._stance.two_handed):
		loaded = Vector3(0.058, -0.091, 0.098)
		impact = Vector3(-0.054, -0.073, -0.08)
		release = 0.52 if f._stance else 0.64
		spring = 0.03
	elif style == &"heavy":
		loaded = Vector3(0.048, -0.067, 0.089)
		impact = Vector3(-0.049, -0.066, -0.074)
		release = 0.5
		spring = 0.023
	elif f.kind == "stalker":
		loaded = Vector3(0.035, -0.12, 0.074)
	elif f.kind in ["archer", "skeleton_axe"]:
		loaded = Vector3(0.034, -0.039, 0.069)
		impact = Vector3(-0.021, -0.038, -0.05)
		spring = 0.01
	return _swing(loaded, impact, release, spring, windup, recovery)


func _swing(loaded: Vector3, impact: Vector3, release: float, spring: float,
		windup: float, recovery: float) -> Vector3:
	if windup >= 1.0 or (recovery >= 0.0 and recovery <= 0.05):
		return impact
	if recovery >= 0.0:
		# Das vordere Knie federt nach. Erst dann zieht der Kämpfer die Hüfte zurück.
		var sink := smoothstep(0.05, 0.18, recovery) * (1.0 - smoothstep(0.18, 0.49, recovery))
		var rise := smoothstep(0.32, 0.72, recovery) * (1.0 - smoothstep(0.72, 1.0, recovery))
		return impact * (1.0 - smoothstep(0.16, 0.91, recovery)) + spring * (
			Vector3(-0.25, -1.0, -0.36) * sink + Vector3(0.08, 0.36, 0.27) * rise)

	# Das hintere Bein drückt den Körper hoch, bevor die Waffe durchschwingt.
	var draw := loaded * smoothstep(0.0, release, windup)
	var push := smoothstep(release - 0.05, release + 0.19, windup)
	push *= 1.0 - smoothstep(release + 0.19, 1.0, windup)
	return draw.lerp(impact, smoothstep(release, 1.0, windup)) + Vector3.UP * spring * 1.52 * push


func _ankle(f, i: int, length: float, support: float) -> Vector3:
	var side := -1.0 if i == 0 else 1.0
	var width := 0.2 if f._stance and f._stance.two_handed else 0.17
	var guard := Vector3(side * width, SOLE, side * 0.145)
	if _stop == 2.0:
		return guard
	# Im Standabschnitt bleibt die Sohle in Weltkoordinaten fest. Beim Sprint
	# ist dieser Abschnitt kürzer als ein Schritt, beide Füße lösen sich kurz.
	var t := fmod(_steps + i, 2.0)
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
	# Bei einer Kehrtwende erst aufsetzen, wenn die Füße zum Ziel zeigen.
	if f._remaining_turn != 0.0:
		stop = minf(stop, 0.84)
	foot = foot.lerp(guard, smoothstep(0.0, 1.0, stop))
	foot.y += 0.048 * sin(PI * stop)
	if not f.shuffle.is_zero_approx():
		# Kurze Nachstellschritte quer oder rückwärts mit Blick zum Gegner.
		var travel := clampf(guard.z - foot.z, -0.15, 0.15)
		foot.x = guard.x + f.shuffle.x * travel
		foot.z = guard.z + f.shuffle.y * travel
	return foot


func _limit(f, i: int, ankle: Vector3, hips: Vector3) -> float:
	# Bei weitem Ausfallschritt das Becken senken, kein Gelenk strecken.
	var reach: float = f._boots[i].position.length() + f._feet[i].position.length() - 0.004
	var joint: Vector3 = f._hips.basis * f._legs[i].position
	var offset := ankle - hips - joint
	return ankle.y - joint.y + sqrt(maxf(0.0, reach * reach - offset.x ** 2 - offset.z ** 2))


func _bend(f, i: int, ankle: Vector3, hips: Vector3) -> void:
	var thigh: Node3D = f._legs[i]
	var shin: Node3D = f._boots[i]
	var foot: Node3D = f._feet[i]
	# Das Becken dreht die Beinansätze. Knie und Sohle weiter im
	# Bezugssystem der Figur lösen, damit der Standfuß fest bleibt.
	var pelvis: Basis = f._hips.basis
	var axis := ankle - hips - pelvis * thigh.position
	var direction := axis.normalized()
	# Dreieck aus Hüfte, Knie und Knöchel. Das Knie weist immer nach vorn.
	var along := (shin.position.length_squared() - foot.position.length_squared()
		+ axis.length_squared()) / (2.0 * axis.length())
	var radius := sqrt(maxf(0.0, shin.position.length_squared() - along * along))
	var knee := direction * along + Vector3.FORWARD.slide(direction).normalized() * radius
	var upper := Basis(Quaternion(shin.position.normalized(), knee.normalized()))
	var lower := Basis(Quaternion(foot.position.normalized(), (axis - knee).normalized()))
	# Nur die Schwungphase rollt den Fuß ab, die Bodenhöhe hebt das ganze Bein.
	var toe := Basis(Vector3.RIGHT, -2.35 * (_ankles[i].y - SOLE))
	var support: Support = _supports[i]
	if support.weight > 0.0:
		# Wachen und Trolle sind quer breiter als längs. Die Sohle um
		# die Weltachse drehen, damit ihre Spitze den Bodenpunkt behält.
		var pivot := Basis(Vector3.UP, support.yaw * smoothstep(0.0, 1.0, support.weight))
		toe = pivot.scaled_local(f.scale).scaled(f.scale.inverse()) * toe
	if f._fall > 0.0:
		upper = upper.slerp(Basis.IDENTITY, f._fall)
		lower = lower.slerp(Basis.IDENTITY, f._fall)
		toe = toe.slerp(Basis.IDENTITY, f._fall)
	thigh.basis = pelvis.transposed() * upper
	shin.basis = upper.transposed() * lower
	foot.basis = lower.transposed() * toe
