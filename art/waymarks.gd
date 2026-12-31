extends "res://art/village_parts.gd"

const Room = preload("res://game/room.gd")
const ASH := Color("231a1b")
const COAL := Color("fc7a39")
const HONEY := Color("ffdb83")
const LIGHT := Color("b7efff")

var markers := PackedVector2Array()


func tracks(door: Vector2, room: Room) -> void:
	# Glühende Sohlenabdrücke führen zur Wache, die Spitzen zeigen zur Tür.
	name = "BootPrints"
	var axis := door.normalized()
	for i in range(1, floori(door.length() / 0.72) - 1):
		var foot := 1 if i % 2 else -1
		var at := axis * (0.72 * i) + axis.orthogonal() * (foot * 0.17)
		if not room.walkable(at):
			continue
		markers.append(at)
		_place(at, -axis.angle() - PI * 0.5 + foot * 0.10)
		_box(Vector3(0, 0.03, 0.025), Vector3(0.25, 0.03, 0.47), ASH)
		_box(Vector3(0, 0.05, 0.16), Vector3(0.15, 0.015, 0.11), COAL, Basis.IDENTITY, true)
		for row in 3:
			_box(Vector3(0, 0.05, -0.06 * row), Vector3(0.18, 0.012, 0.038), COAL, Basis.IDENTITY, true)
	_place(door - axis * 0.98, -axis.angle() - PI * 0.5)
	for side in [-1, 1]:
		var tilt := Basis(Vector3.UP, side * 0.65)
		_box(Vector3.UP * 0.04, Vector3(0.17, 0.03, 1.65), ASH, tilt)
		_box(Vector3.UP * 0.06, Vector3(0.067, 0.02, 1.64), HONEY, tilt, true)
		_box(Vector3.UP * 0.06 + tilt.z * 0.48, Vector3(0.44, 0.02, 0.08), COAL, tilt, true)
	_finish(1.6)


func fissure(at: Vector2) -> void:
	name = "LightSeam"
	markers.append(at)
	_place(at, -at.angle() - PI * 0.5)
	# Der Lichtspalt liegt bündig im Boden vor der noch geschlossenen Wand.
	var last := Vector3(0, 0.04, -1.65)
	for i in 12:
		var end := Vector3(sin(i * 5.2) * 0.19, 0.04, -1.38 + i * 0.27)
		var basis := Basis.looking_at(end - last)
		var length := last.distance_to(end)
		var center := (last + end) / 2
		_box(center, Vector3(0.18, 0.036, length + 0.12), ASH, basis)
		_box(center + Vector3.UP * 0.025, Vector3(0.072, 0.02, length + 0.05), LIGHT, basis, true)
		last = end
	for i in 8:
		var tilt := Basis(Vector3.UP, i * PI / 4)
		_box(tilt.z * 0.75 + Vector3.UP * 0.05, Vector3(0.34, 0.025, 0.087), HONEY, tilt, true)
	_finish(2.0)


func shrine(at: Vector2) -> void:
	name = "StarInlay"
	markers.append(at)
	_place(at)
	for i in 24:
		var tilt := Basis(Vector3.UP, i * PI / 12)
		_box(tilt.z * 1.35 + Vector3.UP * 0.03, Vector3(0.33, 0.035, 0.1), HONEY, tilt, true)
		if i % 3 == 0:
			_box(tilt.z * 0.88 + Vector3.UP * 0.03, Vector3(0.08, 0.03, 0.66), LIGHT, tilt, true)
			_box(tilt.z * 1.65 + Vector3.UP * 0.03, Vector3(0.17, 0.03, 0.17), HONEY,
				tilt * Basis(Vector3.UP, PI / 4), true)
	_finish(1.6)
