extends RefCounted

const Stance = preload("res://art/stance.gd")
const Enemy = preload("res://game/enemy.gd")


static func pose(f, stride: float, windup: float, recovery: float) -> void:
	# Die Bahn des Kopfes bleibt beim Verdrehen der Schultern auf das Ziel
	# ausgerichtet. Erst für die Ellbogen in den Brustraum umrechnen.
	var grip := _swing(f.kind, f.target_distance, stride, windup, recovery)
	grip.origin += f._idle.hand
	var hand := Vector3(0.44, 0.1, -0.32 - 0.2 * stride)
	var rest := hand
	var guard := Vector3(0.39, 0.55, -0.58)
	var balance := Vector3(0.89, 0.33, 0.13)
	if recovery >= 0.0:
		hand = balance.lerp(hand, smoothstep(0.14, 0.92, recovery))
	else:
		hand = hand.lerp(guard, smoothstep(0, 0.56, windup))
		hand = hand.lerp(balance, smoothstep(0.68, 1, windup))
	if f._relax > 0.0:
		grip = grip.interpolate_with(_swing(f.kind, f.target_distance, stride, -1, -1), f._relax)
		hand = hand.lerp(rest, f._relax)
	if f._fall > 0.0:
		grip = grip.interpolate_with(_hold(-0.56, 0.21, -0.16, 0, PI / 2), f._fall)
		hand = hand.lerp(Vector3(0.63, 0.12, -0.05), f._fall)
	# Zuckt die Schulter bei einem Gegentreffer zurück, folgt der Griff
	# spätestens kurz vor der vollen Streckung (zweimal 40 cm).
	var shoulder: Vector3 = f._weapon_arm.position
	grip = f._chest.transform.affine_inverse() * grip
	grip.origin = shoulder + (grip.origin - shoulder).limit_length(Stance.MAX_REACH)
	f._weapon.transform = grip
	Stance.reach(f._weapon_arm, f._forearms[0], grip.origin)
	Stance.reach(f._off_arm, f._forearms[1], hand)


static func _hold(x: float, y: float, z: float, pitch: float, yaw: float, roll := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), Vector3(x, y, z))


static func _short_strike(boss: bool, distance: float) -> Transform3D:
	# Bei engem Stand den Stiel quer vor den Körper ziehen. Das größere
	# Modell des Erzgießers braucht dazu einen weiter ausgestellten Arm.
	var reach := clampf((distance - 1.15) / 0.6, 0, 1)
	if boss:
		return _hold(-0.75, 0.85, -0.395, -0.64, -1.09, 0.22).interpolate_with(
			_hold(-0.54, 0.85, -0.43, -0.64, -0.67, 0.22), reach)
	return _hold(-0.78, 0.42, -0.19, 0.02, -0.88, 0.48).interpolate_with(
		_hold(-0.49, 0.42, -0.48, 0.02, -0.47, 0.48), reach)


static func _swing(kind: String, distance: float, stride: float, windup: float, recovery: float) -> Transform3D:
	var rest := _hold(-0.55, 0.22, -0.18 + stride * 0.1, -0.29 - stride * 0.09, 0.93, 0.18)
	if windup < 0 and recovery < 0:
		return rest
	var boss := kind == "boss"
	var long := smoothstep(1.75, Enemy.STATS[kind].reach, distance)
	var impact := _hold(-0.22, 0.11, -0.61, -0.55, -0.28)
	if boss:
		impact = _hold(-0.39, 0.54, -0.56, -0.88, -0.71, 0.18)
	var short := _short_strike(boss, distance)
	impact = short.interpolate_with(impact, long)
	if windup >= 1 or (recovery >= 0 and recovery <= 0.04):
		return impact
	if recovery >= 0:
		# Ein kurzer Rückprall, dann muss der Kopf zurückgezogen werden.
		var rebound := _hold(-0.16, 0.17, -0.57, -0.45, -0.41)
		if boss:
			rebound = _hold(-0.26, 0.44, -0.56, -0.58, -0.94, 0.36)
		short.origin += Vector3(-0.02, 0.15, 0.045)
		rebound = short.interpolate_with(rebound, long)
		var follow := impact.interpolate_with(rebound, smoothstep(0.04, 0.19, recovery))
		return follow.interpolate_with(rest, smoothstep(0.23, 1.0, recovery))
	# Der Hüter hebt den Hammer senkrecht. Der Erzgießer holt weit nach
	# außen aus und trifft diagonal. Beide ziehen erst den Ellbogen vor.
	var raised := _hold(-0.48, 1.08, -0.11, 1.75, 0.12)
	if boss:
		raised = _hold(-0.75, 0.95, -0.11, 0.87, 1.40, 0.48)
	var frame := rest.interpolate_with(raised, smoothstep(0.0, 0.67, windup))
	var drive := smoothstep(0.76, 1.0, windup)
	frame.origin = frame.origin.lerp(impact.origin, drive)
	frame.origin.z -= (0.08 if boss else 0.24) * sin(PI * drive) * long
	frame.basis = frame.basis.slerp(impact.basis, pow(clampf((windup - 0.8) * 5, 0, 1), 1.7))
	return frame
