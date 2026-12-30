extends Node3D

const Room = preload("res://game/room.gd")
const GRAVITY := 12.0
enum Mode { CRUMPLE, IMPACT, SPIRAL, CUT, HURL, BURST }

var _pieces: Array[Piece] = []
var _time := 0.0
var _material: ShaderMaterial
var _flash := 0.0
var _bow: MeshInstance3D
var _draw := 0.0
var _floor: Callable


# Jede Wache hat pro Abstieg eine andere Variante, auch nach erneutem Laden.
# Dieser Generator beeinflusst weder die Raumfolge noch die Beute.
static func order(seed_value: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var result: Array[int] = [Mode.CRUMPLE, Mode.IMPACT, Mode.SPIRAL]
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := result[i]
		result[i] = result[j]
		result[j] = swap
	return result


func release(f, mode: int, seed_value: int, floor_height: Callable, room: Room) -> void:
	# Die Flugbahnen benutzen Weltachsen relativ zum Standort der Wache.
	global_transform = Transform3D(Basis.IDENTITY, f.global_position)
	_floor = floor_height
	_material = f._material
	_flash = f._recoil if f.bright else 0.0
	f.anatomy.detach(self)
	if f.anatomy.helmet:
		f.anatomy.helmet.reparent(self, true)
	if f._arrow:
		_bow = f._weapon
		_draw = _bow.get_blend_shape_value(0)
		if f._arrow.visible:
			f._arrow.reparent(self, true)
	f._weapon.reparent(self, true)
	f._hips.hide()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var push: Vector3 = f._impulse.slide(Vector3.UP).normalized()
	if push.is_zero_approx():
		push = f.global_basis.z.normalized()
	for part: MeshInstance3D in get_children():
		var piece := Piece.new(part)
		piece.launch(mode, push, rng, part == f._weapon)
		if room:
			piece.limit_travel(room, global_position)
			if part == f._weapon or part == f._arrow:
				piece.fit_weapon(room, global_position, _height)
		piece.land(_height(piece.target))
		_pieces.append(piece)


func _height(point: Vector3) -> float:
	if not _floor.is_valid():
		return 0.0
	var world := global_position + point
	return _floor.call(Vector2(world.x, world.z)) - global_position.y


func advance(delta: float) -> void:
	if _pieces.is_empty() or delta <= 0.0:
		return
	_time += delta
	_material.set_shader_parameter("flash", maxf(0.0, _flash - _time * 5.0) ** 2)
	if _bow:
		_bow.set_blend_shape_value(0, _draw * (1.0 - smoothstep(0.0, 0.09, _time)))
	for i in range(_pieces.size() - 1, -1, -1):
		if _pieces[i].move(_time, _height):
			_pieces.remove_at(i)


# Die Zeit seit dem Treffer bestimmt Fall, Rückprall und Ausrollen. Dadurch
# braucht die Szene keine 206 dauerhaft aktiven starren Körper pro Wache.
class Piece:
	var part: MeshInstance3D
	var center: Vector3
	var half: Vector3
	var start: Vector3
	var target: Vector3
	var initial: Basis
	var flat: Basis
	var scale: Vector3
	var delay := 0.0
	var rise := 0.0
	var flight: float
	var rebound: float
	var spin := 0.0
	var twist := 0.0
	var slide: Vector3
	var heavy := false
	var padding := 0.0


	func _init(mesh: MeshInstance3D) -> void:
		part = mesh
		var bounds := mesh.mesh.get_aabb()
		center = bounds.get_center()
		half = bounds.size * 0.5
		# Bei Waffen liegt der Ursprung am Griff. Um die Mitte fallen lassen.
		start = mesh.transform * center
		scale = mesh.basis.get_scale()
		initial = mesh.basis.orthonormalized()


	func launch(mode: int, push: Vector3, rng: RandomNumberGenerator, weapon: bool) -> void:
		heavy = weapon
		var radial := Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(-PI, PI))
		var level := clampf(start.y / 1.8, 0.0, 1.0)
		var scatter := radial * rng.randf_range(0.12, 0.57)
		var travel := Vector3.ZERO
		match mode:
			Mode.CRUMPLE:
				# Erst geben die Füße nach, zuletzt zerfällt der Schädel.
				delay = 0.21 * level + rng.randf_range(0.0, 0.035)
				travel = scatter + push * level * 0.22
			Mode.IMPACT:
				# Der Oberkörper fliegt in Schlagrichtung über die Beine hinweg.
				delay = 0.08 * (1.0 - level)
				rise = rng.randf_range(0.45, 1.45)
				travel = scatter * 1.5 + push * (0.32 + level * rng.randf_range(1.0, 2.1))
			Mode.SPIRAL:
				# Die gelösten Teile steigen auf und drehen sich aus der Mitte.
				rise = rng.randf_range(1.65, 2.55)
				twist = rng.randf_range(2.6, 3.4)
				travel = radial * rng.randf_range(0.62, 1.43) - start.slide(Vector3.UP)
			Mode.CUT:
				# Der Schnitt trennt den Oberkörper auf Hüfthöhe ab.
				var upper := start.y > 0.89
				rise = 1.45 if upper else 0.38
				travel = push * level + scatter * 0.72
				travel += push.cross(Vector3.UP) * (0.85 if upper else -0.22)
			Mode.HURL:
				rise = 1.0 + 1.7 * level
				travel = push * (1.45 + 1.95 * level) + scatter
			Mode.BURST:
				rise = rng.randf_range(1.7, 3.8)
				travel = radial * rng.randf_range(0.6, 2.45) + push * 0.52
		if weapon:
			delay = 0.0
			rise *= 0.42
			twist *= 0.24
			travel = travel * 0.45 + push.cross(Vector3.UP) * 0.56
		elif mode != Mode.CRUMPLE:
			spin = TAU if rng.randi() % 2 else -TAU
		target = start + travel
		slide = travel * (0.11 if weapon else 0.18)
		# Die flache Seite der Klinge bzw. des Knochens liegt auf dem Stein.
		var normal := initial[half.min_axis_index()]
		if normal.y < 0:
			normal = -normal
		var yaw := rng.randf_range(-0.74, 0.74) * (1.0 if weapon else 3.7)
		flat = Basis(Vector3.UP, yaw) * Basis(Quaternion(normal, Vector3.UP)) * initial


	func limit_travel(room: Room, origin: Vector3) -> void:
		var from := Vector2(origin.x, origin.z)
		var landing := origin + target
		for attempt in 6:
			var to := Vector2(landing.x, landing.z)
			if room.walkable(to) and room.clear(from, to):
				break
			landing = landing.lerp(origin, 0.35)
			twist = 0.0
			slide *= 0.65
		target = landing - origin


	# Bei langen Waffen auch die beiden Enden prüfen. Auf einer Treppe die
	# Waffe möglichst entlang der Stufenkante ausrichten.
	func fit_weapon(room: Room, origin: Vector3, floor_height: Callable) -> void:
		var long_axis := half.max_axis_index()
		var width_axis := 3 - long_axis - half.min_axis_index()
		var axis := flat[long_axis]
		var across := axis.signed_angle_to(Vector3.RIGHT, Vector3.UP)
		var from := Vector2(origin.x, origin.z)
		var best := INF
		var preferred := target
		var original := flat
		for place in [preferred, preferred * 0.5, Vector3.ZERO]:
			for angle: float in [0.0, across, across + PI / 2.0, PI / 4.0, -PI / 4.0]:
				var turn := Basis(Vector3.UP, wrapf(angle, -PI / 2.0, PI / 2.0))
				var candidate := turn * original
				var end := candidate[long_axis] * half[long_axis]
				var edge := candidate[width_axis] * half[width_axis]
				for shift: float in [0.0, 1.0, -1.0]:
					var middle: Vector3 = place + edge * shift
					var clearance := _clearance(room, from, middle, end, edge, floor_height)
					if clearance < best:
						best = clearance
						flat = candidate
						target = middle
						padding = clearance
						if is_zero_approx(best):
							return
			if best < INF:
				return


	# Bei einer breiten Parierstange über mehreren Stufen bestimmt der
	# höchste Auflagepunkt den Abstand der Waffenmitte vom Boden.
	func _clearance(room: Room, from: Vector2, middle: Vector3, end: Vector3,
			edge: Vector3, floor_height: Callable) -> float:
		var height: float = floor_height.call(middle)
		var upper := height
		for step in range(-4, 5):
			var at := middle + end * (step * 0.25)
			for corner in [at + edge, at, at - edge]:
				if not room.clear(from, from + Vector2(corner.x, corner.z)):
					return INF
				upper = maxf(upper, floor_height.call(corner))
		return upper - height


	func land(ground: float) -> void:
		target.y = ground + _support(flat.scaled(scale))
		var drop := maxf(0.0, start.y - target.y)
		var speed := sqrt(rise * rise + 2.0 * GRAVITY * drop)
		flight = maxf(0.12, (rise + speed) / GRAVITY)
		rebound = maxf(0.06, 2.0 * speed * (0.16 if heavy else 0.24) / GRAVITY)


	func _support(rotation: Basis) -> float:
		return rotation.transposed().y.abs().dot(half) + 0.003 + padding


	func move(time: float, floor_height: Callable) -> bool:
		var elapsed := time - delay
		if elapsed <= 0.0:
			return false
		var t := minf(elapsed / flight, 1.0)
		var point := start.lerp(target - slide, t)
		var rotation := initial.slerp(flat, t)
		if t < 1.0:
			if twist != 0.0:
				# Erst aus der Trefferpose herausdrehen. Ein fester Startwinkel
				# würde die ausgestreckten Arme auf die Gegenseite versetzen.
				point = start.rotated(Vector3.UP, twist * t).lerp(
					(target - slide).rotated(Vector3.UP, twist * (t - 1.0)), t)
			point.y += 0.5 * GRAVITY * flight * flight * t * (1.0 - t)
			rotation = Basis(Vector3.UP, spin * t) * rotation
		else:
			var bounce := (elapsed - flight) / rebound
			var glide := minf(1.0, bounce / 1.44)
			point += slide * (1.0 - (1.0 - glide) ** 2)
			var phase := bounce if bounce < 1.0 else minf(1.0, (bounce - 1.0) / 0.44)
			var duration := rebound if bounce < 1.0 else rebound * 0.44
			point.y = 0.5 * GRAVITY * duration * duration * phase * (1.0 - phase)
			rotation = Basis(Vector3.RIGHT, 0.16 * sin(PI * bounce) * (1.0 - glide)) * flat
		rotation = rotation.scaled(scale)
		var contact: float = floor_height.call(point) + _support(rotation)
		point.y = maxf(point.y, contact) if t < 1.0 else contact + point.y
		part.transform = Transform3D(rotation, point - rotation * center)
		return elapsed >= flight + 1.44 * rebound
