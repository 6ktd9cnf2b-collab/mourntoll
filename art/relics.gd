extends RefCounted

const Room = preload("res://game/room.gd")
const OAK := Color("966342")
const IRON := Color("544f4a")
const BRONZE := Color("bb864d")
const STEEL := Color("a39c90")
const ASH := Color("c3ad83")


static func arrange(f, room: Room, depth: int, seed_value: int) -> void:
	# Die hinteren Wände haben einen 38 cm breiten unbetretbaren Rand.
	# Die lokale Z-Achse zeigt ins Gewölbe. Nur flache Scherben und Spuren
	# reichen über diesen Rand auf die Bodenplatten.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var primary := 1 if rng.randi() % 2 else -1
	for wall in 2:
		var frame := Basis(Vector3.UP, wall * PI / 2)
		var edge := room.bounds.position.y if wall == 0 else room.bounds.position.x
		for side: int in [-1, 1]:
			if f._chamber and wall == 1 and side < 0:
				continue
			var offset := rng.randf_range(3.1, 4.55)
			if wall == 0 and depth == 2:
				# Die Gussrinne durchquert die Halle bei x = ±4,35 m.
				offset = rng.randf_range(2.67, 2.92)
			if wall == 0 and side > 0 and not room.walls.is_empty():
				offset = 5.7
			var site := Transform3D(frame, frame * Vector3(side * offset, 0, edge + 0.219))
			match depth:
				0: _votive(f, site, side == primary, rng)
				1: _pit(f, site, side == primary, rng)
				2: _smithy(f, site, side == primary, rng)


static func _part(f, site: Transform3D, at: Vector3, size: Vector3, color: Color,
		basis := Basis.IDENTITY) -> void:
	f._stone(site * at, size, color, site.basis * basis)


# Der Mantel eines Gefäßes besteht aus geneigten Segmenten. Die Unterkante
# liegt an der Oberkante des vorherigen Rings, auch am Bauch der Urnen.
static func _ring(f, site: Transform3D, low: float, high: float, base: float, rim: float,
		color: Color, sides := 10) -> void:
	var tilt := atan2(rim - base, high - low)
	var length := Vector2(rim - base, high - low).length()
	var width := 2.0 * maxf(base, rim) * tan(PI / sides)
	for i in sides:
		var turn := Basis(Vector3.UP, i * TAU / sides)
		var center := turn * Vector3(0, (high + low) * 0.5, (rim + base) * 0.5)
		_part(f, site, center, Vector3(width, length, 0.019), color, turn * Basis(Vector3.RIGHT, tilt))


static func _votive(f, site: Transform3D, altar: bool, rng: RandomNumberGenerator) -> void:
	if altar:
		# Auf dem Lesepult liegt noch das aufgeschlagene Totenbuch.
		for side: int in [-1, 1]:
			_part(f, site, Vector3(0.39 * side, 0.35, 0), Vector3(0.073, 0.7, 0.19), OAK)
			_part(f, site, Vector3(0.39 * side, 0.07, 0), Vector3(0.106, 0.14, 0.26), BRONZE)
		_part(f, site, Vector3(0, 0.14, 0), Vector3(0.8, 0.074, 0.087), OAK)
		_part(f, site, Vector3(0, 0.74, 0), Vector3(1.04, 0.085, 0.28), OAK)
		for side: int in [-1, 1]:
			var page := site.translated_local(Vector3(0.134 * side, 0.821, 0))
			page = page.rotated_local(Vector3.BACK, side * 0.12)
			_part(f, page, Vector3.ZERO, Vector3(0.27, 0.039, 0.27), Color("803933"))
			_part(f, page, Vector3.UP * 0.036, Vector3(0.255, 0.035, 0.253), ASH)
			for line in 5:
				_part(f, page, Vector3(0, 0.055, line * 0.034 - 0.07),
					Vector3(0.174 if line else 0.123, 0.003, 0.01), IRON)
			_candles(f, site.translated_local(Vector3(side * 0.393, 0.784, 0)), rng, 3)
		_urn(f, site.translated_local(Vector3(-0.74, 0, 0)), BRONZE)
	else:
		_urn(f, site, Color("b76c43"))
		_urn(f, site.translated_local(Vector3(0.33, 0, 0)).scaled_local(Vector3.ONE * 0.73), ASH)
		_candles(f, site.translated_local(Vector3(-0.47, 0, 0)), rng, 7)
		_candles(f, site.translated_local(Vector3(0.72, 0, 0)), rng, 5)
	# Reste herausgerissener Blätter in der Nähe des Pults.
	for i in rng.randi_range(3, 6):
		var leaf := Vector3(rng.randf_range(-0.9, 0.8), 0.005 + i * 0.001, rng.randf_range(0.31, 0.91))
		_part(f, site, leaf, Vector3(0.159, 0.003, 0.219), ASH.darkened(rng.randf_range(0.08, 0.46)),
			Basis(Vector3.UP, rng.randf_range(-1.3, 1.3)))


static func _urn(f, site: Transform3D, clay: Color) -> void:
	_ring(f, site, 0, 0.05, 0.094, 0.084, BRONZE)
	_ring(f, site, 0.05, 0.245, 0.08, 0.127, clay)
	_ring(f, site, 0.245, 0.31, 0.127, 0.122, ASH)
	_ring(f, site, 0.31, 0.41, 0.122, 0.061, clay)
	_ring(f, site, 0.41, 0.48, 0.063, 0.063, clay)
	_ring(f, site, 0.48, 0.511, 0.076, 0.081, BRONZE)
	_part(f, site, Vector3.UP * 0.451, Vector3(0.103, 0.009, 0.103), Color("251b18"))
	for side: int in [-1, 1]:
		var grip := Vector3(side * 0.102, 0.419, 0)
		_part(f, site, grip, Vector3(0.113, 0.035, 0.034), BRONZE)
		_part(f, site, grip + Vector3(side * 0.036, -0.05, 0), Vector3(0.027, 0.119, 0.029),
			BRONZE, Basis(Vector3.BACK, side * -0.29))


static func _candles(f, site: Transform3D, rng: RandomNumberGenerator, count: int) -> void:
	for i in count:
		var height := rng.randf_range(0.064, 0.245 if count == 3 else 0.35)
		var spread := (i - (count - 1) * 0.5) * 0.076 + rng.randf_range(-0.013, 0.013)
		var at := Vector3(spread, 0, rng.randf_range(0.018, 0.069) * (-1 if i % 2 else 1))
		var wax := Color("f2deb4")
		for angle: float in [0, PI / 4]:
			_part(f, site, at + Vector3.UP * height * 0.5, Vector3(0.059, height, 0.059),
				wax, Basis(Vector3.UP, angle))
		_part(f, site, at + Vector3(0.017, height * 0.83, 0.025), Vector3(0.015, height * 0.34, 0.02), wax)
		if i % 3 != 1:
			_part(f, site, at + Vector3.UP * (height + 0.035), Vector3(0.032, 0.05, 0.03), f.EMBER)
			_part(f, site, at + Vector3.UP * (height + 0.065), Vector3(0.015, 0.043, 0.014),
				f.EMBER, Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)))


static func _pit(f, site: Transform3D, winch: bool, rng: RandomNumberGenerator) -> void:
	if winch:
		# Über der Welle läuft das Seil aus. Die Kurbel hängt an der Stirnseite.
		for side: int in [-1, 1]:
			var post := Vector3(0.36 * side, 0.41, 0)
			_part(f, site, post, Vector3(0.11, 0.82, 0.2), OAK)
			_part(f, site, post + Vector3.UP * 0.28, Vector3(0.137, 0.17, 0.229), IRON)
		_part(f, site, Vector3(0, 0.68, 0), Vector3(1.05, 0.092, 0.092), STEEL)
		var spindle := site.translated_local(Vector3.UP * 0.68).rotated_local(Vector3.BACK, PI / 2)
		for i in range(-5, 6):
			_ring(f, spindle, i * 0.049 - 0.022, i * 0.049 + 0.022, 0.106, 0.107,
				ASH.darkened(0.04 * absi(i)), 8)
		_part(f, site, Vector3(0.15, 0.33, 0.109), Vector3(0.031, 0.67, 0.032), ASH)
		_part(f, site, Vector3(0.49, 0.54, 0), Vector3(0.065, 0.36, 0.068), BRONZE)
		_part(f, site, Vector3(0.59, 0.39, 0), Vector3(0.26, 0.065, 0.069), OAK)
	else:
		for i in 4:
			var height := rng.randf_range(0.81, 1.16)
			var plank := Vector3(0.164 * i - 0.29, height * 0.49, 0)
			var lean := Basis(Vector3.RIGHT, -0.22 / height) * Basis(Vector3.BACK, -0.1)
			_part(f, site, plank, Vector3(0.151, height, 0.042), OAK.lightened(i * 0.047), lean)
		_cask(f, site.translated_local(Vector3(0.55, 0, 0)))
	_cask(f, site.translated_local(Vector3(-0.68, 0, 0)))
	for i in 5:
		var splinter := Vector3(rng.randf_range(-0.68, 0.61), 0.007 + i * 0.002, rng.randf_range(0.32, 0.76))
		_part(f, site, splinter, Vector3(rng.randf_range(0.12, 0.55), 0.012, 0.053), OAK,
			Basis(Vector3.UP, rng.randf_range(-0.9, 0.9)))


static func _cask(f, site: Transform3D) -> void:
	_ring(f, site, 0, 0.265, 0.105, 0.125, OAK)
	_ring(f, site, 0.265, 0.525, 0.125, 0.105, OAK)
	for h: float in [0.028, 0.235, 0.461]:
		var radius := 0.137 if h == 0.235 else 0.12
		_ring(f, site, h, h + 0.042, radius, radius, IRON)
	for i in range(-2, 3):
		_part(f, site, Vector3(0.042 * i, 0.511, 0), Vector3(0.041, 0.018, 0.21 - 0.023 * i * i), OAK)


static func _smithy(f, site: Transform3D, anvil: bool, rng: RandomNumberGenerator) -> void:
	if anvil:
		# Auf dem Holzklotz sitzt der Amboss mit Stauchfläche und Horn.
		_part(f, site, Vector3.UP * 0.24, Vector3(0.47, 0.48, 0.28), OAK)
		for y: float in [0.047, 0.41]:
			_part(f, site, Vector3.UP * y, Vector3(0.49, 0.066, 0.311), IRON)
		_part(f, site, Vector3.UP * 0.52, Vector3(0.48, 0.09, 0.28), IRON)
		_part(f, site, Vector3.UP * 0.638, Vector3(0.21, 0.155, 0.18), IRON)
		_part(f, site, Vector3.UP * 0.78, Vector3(0.65, 0.14, 0.238), STEEL)
		for i in 6:
			var edge := Vector3(-0.35 - i * 0.051, 0.783 + i * 0.01, 0)
			_part(f, site, edge, Vector3(0.052, 0.125 - i * 0.021, 0.206 - i * 0.036), STEEL)
		_part(f, site, Vector3(0.17, 0.937, 0), Vector3(0.138, 0.183, 0.112), IRON)
		_part(f, site, Vector3(-0.035, 0.926, 0), Vector3(0.64, 0.053, 0.051), OAK)
	else:
		# Zwei Hämmer und eine gekreuzte Schmiedezange lehnen an der Ofenwand.
		for i in 2:
			var h := rng.randf_range(0.78, 0.89) + 0.21 * i
			var shaft := site.translated_local(Vector3(i * 0.34 - 0.62, h * 0.483, 0.031))
			shaft = shaft.rotated_local(Vector3.RIGHT, -0.16 / h).rotated_local(Vector3.BACK, -0.14)
			_part(f, shaft, Vector3.ZERO, Vector3(0.064, h, 0.076), OAK)
			var head := Vector3.UP * (h * 0.5 - 0.051)
			_part(f, shaft, head, Vector3(0.224, 0.133, 0.141), IRON)
			for side: int in [-1, 1]:
				_part(f, shaft, head + Vector3.RIGHT * side * 0.113, Vector3(0.043, 0.102, 0.119), STEEL)
			_part(f, shaft, head + Vector3.DOWN * 0.109, Vector3(0.078, 0.04, 0.082), BRONZE)
		var tongs := site.translated_local(Vector3(0.212, 0.25, 0.054)).rotated_local(Vector3.RIGHT, -0.23)
		for side: int in [-1, 1]:
			var leg := tongs.rotated_local(Vector3.BACK, side * 0.17)
			_part(f, leg, Vector3(0, 0.22, side * 0.02), Vector3(0.04, 0.94, 0.039), STEEL)
		_part(f, tongs, Vector3.ZERO, Vector3(0.093, 0.086, 0.115), BRONZE)
	for row in 4:
		for i in 4 - row:
			var bar := Vector3(0.57 + 0.13 * i + 0.065 * row, 0.044 + row * 0.086, 0)
			_part(f, site, bar, Vector3(0.122, 0.086, 0.279), BRONZE.darkened(0.091 * i))
	for i in 9:
		var chip := Vector3(rng.randf_range(-0.86, 0.88), 0.009, rng.randf_range(0.25, 0.84))
		_part(f, site, chip, Vector3(0.049, 0.017, rng.randf_range(0.023, 0.075)), IRON if i % 3 else f.EMBER,
			Basis(Vector3.UP, rng.randf_range(-1.0, 1.0)))
