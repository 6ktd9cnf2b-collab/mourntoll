extends RefCounted

# Die Brunnen sehen entlang ihrer Diagonale in die Spielkamera. Die Bauteile
# werden mit dem Rand in genau eine ausblendbare Gruppe geschrieben.
const Relics = preload("res://art/relics.gd")
const IVORY := Color("e6d9bb")
const BONE := Color("bbad94")
const BRASS := Color("cca060")
const COAL := Color("242028")
const STEEL := Color("777986")
const RUST := Color("ab643d")
const OAK := Color("b47649")
const SALT := Color("c5eeed")
const TEAL := Color("669a9d")

var _room
var _frame: Transform3D


func _init(room, center: Vector3) -> void:
	_room = room
	_frame = Transform3D(Basis(Vector3.UP, PI / 4), center)


func _block(at: Vector3, size: Vector3, tint: Color, tilt := 0.0) -> void:
	_room._stone(_frame * at, size, tint, _frame.basis * Basis(Vector3.BACK, tilt))


func _rim(center: Vector3, radius: float, width: float, thickness: float, tint: Color) -> void:
	for i in 20:
		var turn := TAU * i / 20
		var point := center + Vector3.RIGHT.rotated(Vector3.BACK, turn) * radius
		_block(point, Vector3(width, (radius + 0.5 * width) * 0.315, thickness), tint, turn)


func ruin() -> void:
	# Auf den niedrigen Stümpfen im Vordergrund bleibt das Motiv des
	# Brunnens erkennbar, auch wenn dieser eine Figur verdecken würde.
	var base := Vector3.UP * 0.58
	var size: float = _room._rng.randf_range(0.82, 1.13)
	_frame = _frame.rotated_local(Vector3.UP, _room._rng.randf_range(-0.54, 0.54))
	match _room._depth:
		0:
			_block(base + Vector3.UP * 0.13, Vector3(1.05, 0.26, 0.65), BONE)
			_cross(base + Vector3(0, 0.91 * size + 0.21, -0.07), 0.52 * size)
			Relics._candles(_room, _frame.translated_local(base + Vector3.BACK * 0.44), _room._rng, 4)
		1:
			_salt(base, 1.09 * size)
		2:
			_flue(base + Vector3.LEFT * 0.314, size)
			_flue(base + Vector3.RIGHT * 0.314, _room._rng.randf_range(0.64, 1.52))


func memorial() -> void:
	# Zwei aufgebrochene Grabplatten tragen noch die Reste des Messingreifs.
	for side: int in [-1, 1]:
		var sill := Vector3(side * 0.69, 1.17, -0.83)
		_block(sill, Vector3(1.05, 0.24, 0.4), BONE)
		var height := 1.73 if side < 0 else 1.16
		var slab := sill + Vector3.UP * (0.12 + height * 0.5)
		_block(slab, Vector3(0.73, height, 0.26), BONE.darkened(0.36))
		_block(slab + Vector3.BACK * 0.14, Vector3(0.56, height - 0.2, 0.04), COAL)
		for i in 4:
			_block(slab + Vector3(0, -0.21 + 0.104 * i, 0.17),
				Vector3(_room._rng.randf_range(0.21, 0.46), 0.036, 0.026), BONE)
		_block(slab + Vector3(0, height * 0.5, 0), Vector3(0.73, 0.24, 0.3), BONE, side * 0.28)
		var ledge := _frame.translated_local(Vector3(side * 0.97, 1.05, 0.65))
		Relics._candles(_room, ledge, _room._rng, 5)
	var foot := Vector3(0, 1.05, -0.91)
	for i in 3:
		_block(foot + Vector3.UP * (i * 0.19 + 0.095), Vector3(1.05 - i * 0.17, 0.18, 0.63), BONE)
	var center := Vector3(0, 3.26, -0.61)
	_rim(center - Vector3.BACK * 0.2, 0.88, 0.115, 0.14, BRASS)
	_rim(center - Vector3.BACK * 0.19, 0.765, 0.034, 0.11, BRASS)
	_cross(center, 1.0)


func _cross(center: Vector3, scale: float) -> void:
	_block(center + Vector3.DOWN * 0.31 * scale, Vector3(0.36, 2.92, 0.31) * scale, IVORY)
	_block(center, Vector3(2.46, 0.34, 0.3) * scale, IVORY)
	for side: int in [-1, 1]:
		_block(center + Vector3.RIGHT * side * 1.14 * scale, Vector3(0.18, 0.48, 0.35) * scale, BONE)
	_block(center + Vector3.UP * 1.09 * scale, Vector3(0.49, 0.17, 0.37) * scale, BONE)
	_block(center + Vector3.BACK * 0.17 * scale, Vector3(0.41, 0.41, 0.09) * scale, BRASS, PI / 4)
	_block(center + Vector3.BACK * 0.23 * scale, Vector3(0.24, 0.24, 0.05) * scale, COAL, PI / 4)


func hoist() -> void:
	# Eine geneigte Holzkonstruktion hält die Seilscheibe über der Sole.
	for side: int in [-1, 1]:
		var tilt := side * 0.34
		var post := Vector3(0.66 * side, 2.18, -0.59)
		_block(post, Vector3(0.28, 2.5, 0.37), OAK, tilt)
		for distance: float in [-0.99, -0.81, 0.42, 0.55]:
			var band := post + Vector3.UP.rotated(Vector3.BACK, tilt) * distance
			_block(band, Vector3(0.32, 0.089, 0.42), COAL, tilt)
			_block(band + Vector3.BACK * 0.22, Vector3.ONE * 0.071, BRASS, PI / 4)
		_salt(Vector3(side * 0.91, 1.05, 0.61), 0.73)
	var axle := Vector3(0, 3.16, 0.06)
	_block(axle + Vector3(0, 0, -0.65), Vector3(1.29, 0.22, 0.47), OAK)
	_block(axle + Vector3(0, 0, -0.33), Vector3(0.24, 0.24, 1.13), STEEL)
	_rim(axle, 0.743, 0.152, 0.19, COAL)
	_rim(axle + Vector3.BACK * 0.103, 0.743, 0.092, 0.038, BRASS)
	for i in 4:
		_block(axle, Vector3(0.085, 1.45, 0.093), OAK, PI * (i + 0.21) / 4)
	_block(axle + Vector3.BACK * 0.14, Vector3(0.24, 0.24, 0.12), BRASS, PI / 4)
	# Die beiden Seilenden führen zur vollen Mulde.
	for side: int in [-1, 1]:
		_block(Vector3(side * 0.65, 2.465, 0.058), Vector3(0.054, 1.395, 0.067), BONE)
		_block(Vector3(side * 0.56, 1.59, 0.058), Vector3(0.076, 0.43, 0.094), STEEL, -side * 0.45)
	for i in 3:
		_block(Vector3(0, 1.22 + 0.15 * i, 0.058), Vector3(0.68 + 0.18 * i, 0.14, 0.6),
			OAK if i == 1 else COAL)
	_salt(Vector3(0, 1.58, 0.058), 1.0)


func _salt(base: Vector3, scale: float) -> void:
	# Tafelige Spaltflächen mit hellen Säumen entlang der letzten Wachstumsstufe.
	var rng: RandomNumberGenerator = _room._rng
	for i in range(-2, 3):
		var height := (rng.randf_range(0.68, 1.21) - absi(i) * 0.23) * scale
		var tilt := -0.21 * i + rng.randf_range(-0.12, 0.12)
		var axis := _frame.basis * Basis(Vector3.BACK, tilt) * Basis(Vector3.UP, rng.randf_range(-0.7, 0.7))
		var foot := _frame * (base + Vector3(0.102 * i, -0.052, 0.102 * (i % 2)) * scale)
		var tint := TEAL.lerp(SALT, rng.randf_range(0.42, 0.96))
		var width := rng.randf_range(0.19, 0.28) * scale
		_room._stone(foot + axis.y * height * 0.5, Vector3(width, height, width), tint, axis)
		_room._stone(foot + axis.y * height, Vector3(width, 0.045, width), SALT, axis)
		var shelf := foot + axis.z * width * 0.7
		_room._stone(shelf + axis.y * height * 0.26, Vector3(width, height * 0.54, width * 0.65), TEAL, axis)


func casting_rig() -> void:
	# Eine der beiden Abzugshauben ist abgerissen. Unter dem Querträger
	# hängt die noch glühende, gesprungene Glockenform über dem Kühlwasser.
	for side: int in [-1, 1]:
		var foot := Vector3(0.98 * side, 1.05, -0.48)
		_flue(foot, 2.1 if side < 0 else 3.16)
	_block(Vector3(0, 3.04, -0.48), Vector3(2.42, 0.25, 0.32), STEEL)
	for y in [2.91, 3.17]:
		_block(Vector3(0, y, -0.48), Vector3(2.52, 0.064, 0.35), RUST)
	for i in 5:
		var link := Vector3(0, 2.9 - i * 0.112, -0.32)
		_block(link, Vector3(0.15 if i % 2 else 0.066, 0.16, 0.14), BRASS)
	var crown := Vector3(0, 2.33, -0.34)
	_block(crown, Vector3(0.46, 0.19, 0.46), RUST)
	for i in 6:
		var radius := 0.31 + 0.012 * i * i
		var at := crown - Vector3.UP * i * 0.182
		for j in 12:
			var plate := _frame.basis * Basis(Vector3.UP, TAU * j / 12)
			var p := _frame * at + plate.z * (radius - 0.06)
			_room._stone(p, Vector3(radius * 0.54, 0.185, 0.12), RUST if i % 5 == 0 else STEEL, plate)
		_block(at + Vector3(0.076 * sin(i * 1.6), 0, radius + 0.012),
			Vector3(0.047, 0.244, 0.019), _room.EMBER, 0.59 * cos(i * 1.6))
	_room._stone(_frame * (crown + Vector3.DOWN * 1.01), Vector3(0.84, 0.052, 0.86),
		_room.EMBER, _frame.basis * Basis(Vector3.UP, PI / 4))


func _flue(base: Vector3, height: float) -> void:
	_block(base + Vector3.UP * height * 0.5, Vector3(0.43, height, 0.43), COAL)
	for i in 4:
		var rib := base + Vector3(-0.175 + i * 0.116, height * 0.37, 0.218)
		_block(rib, Vector3(0.055, height * 0.39, 0.037), _room.EMBER)
	for y: float in [0.07, 0.15, 0.61, 0.92, 1.0]:
		var band := base + Vector3.UP * height * y
		_block(band, Vector3(0.58, 0.117, 0.58), STEEL if y > 0.9 else RUST)
		for side: int in [-1, 1]:
			_block(band + Vector3(side * 0.195, 0, 0.3), Vector3.ONE * 0.069, BRASS, PI / 4)
