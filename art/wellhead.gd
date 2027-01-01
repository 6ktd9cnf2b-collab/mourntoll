extends RefCounted

# Die Brunnen sehen entlang ihrer Diagonale in die Spielkamera. Die Bauteile
# werden mit dem Rand in genau eine ausblendbare Gruppe geschrieben.
const Relics = preload("res://art/relics.gd")
const WELLS = preload("res://art/wells.glb")
const BONE := Color("bbad94")
const SALT := Color("c5eeed")
const TEAL := Color("669a9d")

var _room
var _frame: Transform3D


func _init(room, center: Vector3) -> void:
	_room = room
	_frame = Transform3D(Basis(Vector3.UP, PI / 4), center)


func _place(name: StringName, offset := Vector3.ZERO, scale := Vector3.ONE) -> void:
	_room._model(WELLS, name, _frame * offset, _frame.basis * Basis.from_scale(scale))


func ruin() -> void:
	# Auf den niedrigen Stümpfen im Vordergrund bleibt das Motiv des
	# Brunnens erkennbar, auch wenn dieser eine Figur verdecken würde.
	var base := Vector3.UP * 0.58
	var size: float = _room._rng.randf_range(0.82, 1.13)
	_frame = _frame.rotated_local(Vector3.UP, _room._rng.randf_range(-0.54, 0.54))
	match _room._depth:
		0:
			_room._stone(_frame * (base + Vector3.UP * 0.13), Vector3(1.05, 0.26, 0.65), BONE, _frame.basis)
			_cross(base + Vector3(0, 0.91 * size + 0.21, -0.07), 0.52 * size)
			Relics._candles(_room, _frame.translated_local(base + Vector3.BACK * 0.44), _room._rng, 4)
		1:
			_salt(base, 1.09 * size)
		2:
			_flue(base + Vector3.LEFT * 0.314, size)
			_flue(base + Vector3.RIGHT * 0.314, _room._rng.randf_range(0.64, 1.52))


func memorial() -> void:
	_place("Memorial")
	_cross(Vector3(0, 3.26, -0.61), 1.0)
	for side: int in [-1, 1]:
		# Das Glockenrelief ersetzt vier Schriftzeilen. Die Kerzen behalten ihre Seed-Folge.
		for i in 4:
			_room._rng.randf()
		var ledge := _frame.translated_local(Vector3(side * 0.97, 1.05, 0.65))
		Relics._candles(_room, ledge, _room._rng, 5)


func _cross(center: Vector3, scale: float) -> void:
	_place("Cross", center, Vector3.ONE * scale)
	_place("Arms", center, Vector3.ONE * scale)


func hoist() -> void:
	_place("Timbers")
	_place("Hoist")
	for side: int in [-1, 1]:
		_salt(Vector3(side * 0.91, 1.05, 0.61), 0.73)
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
		_room._model(WELLS, "SaltShelf", foot,
			axis * Basis.from_scale(Vector3(width, height, width)), tint.linear_to_srgb())


func casting_rig() -> void:
	_place("Rig")
	_place("Mould", Vector3(0, 2.33, -0.34))
	for side: int in [-1, 1]:
		_flue(Vector3(0.98 * side, 1.05, -0.48), 2.1 if side < 0 else 3.16)


func _flue(base: Vector3, height: float) -> void:
	_place("Flue", base, Vector3(1, height, 1))
