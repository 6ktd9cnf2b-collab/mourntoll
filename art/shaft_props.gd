extends "res://art/village_parts.gd"

const Story = preload("res://game/shaft_story.gd")
const OAK := Color("b88653")
const PINE := Color("855840")
const IRON := Color("535965")
const DARK := Color("34333e")
const SILVER := Color("aec3cd")
const BRASS := Color("d4a759")
const CHALK := Color("ffe6ae")
const WATER := Color("6297a7")

var _time := 0.0
var _ripples: Node3D


func build(story: Story, floor_no: int, room: int) -> void:
	for child in get_children():
		child.free()
	_ripples = null
	var tools := story.controls(floor_no, room)
	for i in tools.size():
		var tool := tools[i]
		# Der Griff liegt vor dem Werkstück. So verdeckt die Figur beim
		# Ankommen weder das nächste Werkzeug noch die Spur am Boden.
		_place(tool.point - Story.RIGHT.orthogonal() * 1.65, PI / 4)
		_contact(_frame.origin, 2.45, 1.8)
		if tool.active:
			_notches(1, Vector3(0, 0.04, 0.88), 0.55)
		match tool.kind:
			"key": _door(i + 1, tool.used)
			"bolt": _door(0, tool.used)
			"raft": _planks(tool.used)
			"ladder": _ladder(tool.used)
			"basket", "tub": _basket(tool.kind == "tub", tool.used)
			"drawing": _drawing(tool.used)
	_frame = Transform3D.IDENTITY
	_finish(1.45)


func advance(delta: float) -> void:
	_time += delta
	if _ripples:
		_ripples.position.x = sin(_time * 3.1) * 0.035
		_ripples.position.z = sin(_time * 2.7) * 0.07


func _notches(count: int, center: Vector3, height: float) -> void:
	for i in count:
		var offset := (i - (count - 1) * 0.5) * 0.13
		var size := Vector3(0.06, height, 0.04) if center.y > 0.1 else Vector3(height, 0.02, 0.06)
		_box(center + Vector3.RIGHT * offset, size, CHALK, Basis.IDENTITY, true)


func _door(count: int, open: bool) -> void:
	for side: int in [-1, 1]:
		_box(Vector3(0.72 * side, 1, 0), Vector3(0.18, 2, 0.26), PINE)
		_box(Vector3(0.72 * side, 0.16, 0), Vector3(0.23, 0.32, 0.31), IRON)
	_box(Vector3(0, 2.02, 0), Vector3(1.76, 0.22, 0.29), OAK)
	_box(Vector3(0, 0.07, 0), Vector3(1.55, 0.06, 0.21), WATER, Basis.IDENTITY, true)
	var frame := _frame
	if open:
		_frame = frame.translated_local(Vector3.LEFT * 0.6).rotated_local(Vector3.UP, 1.3)
		_frame = _frame.translated_local(Vector3.RIGHT * 0.6)
	for i in 6:
		_box(Vector3((i - 2.5) * 0.21, 1.05, 0), Vector3(0.2, 1.72, 0.13), OAK.darkened(0.05 * (i % 3)))
	for y: float in [0.42, 1.59]:
		_box(Vector3(-0.15, y, 0.08), Vector3(1.18, 0.1, 0.045), IRON)
	if count > 0:
		_box(Vector3(0, 1.08, 0.12), Vector3(0.77, 0.48, 0.06), DARK)
		_notches(count, Vector3(0, 1.08, 0.165), 0.32)
		_box(Vector3(0.48, 0.93, 0.19), Vector3(0.08, 0.14, 0.26), BRASS)
	else:
		_box(Vector3(0.05 if open else 0.37, 0.94, 0.19), Vector3(1.08, 0.16, 0.12), BRASS)
		for x: float in [-0.08, 0.45]:
			_box(Vector3(x, 0.94, 0.24), Vector3(0.1, 0.27, 0.14), SILVER)
	_frame = frame


func _planks(secured: bool) -> void:
	_box(Vector3(0, 0.04, 0), Vector3(2.55, 0.03, 1.65), Color("254554"))
	var x := 0.0 if secured else -0.55
	for i in 6:
		_box(Vector3(x, 0.12, (i - 2.5) * 0.29), Vector3(1.25, 0.13, 0.274), OAK.darkened(0.05 * (i % 3)))
	for side: int in [-1, 1]:
		_box(Vector3(x + side * 0.45, 0.19, 0), Vector3(0.06, 0.04, 1.9), BRASS)
		_post(Vector3(0.81 * side, 0, -0.75), 0.12, 0.1, 0.72, PINE)
		_post(Vector3(0.81 * side, 0.6, -0.75), 0.12, 0.12, 0.09, SILVER)
	_ripples = Node3D.new()
	add_child(_ripples)
	var ripples := Architecture.Parts.new()
	for i in 6:
		var at := Vector3(0.85 + 0.04 * (i % 2), 0.066, -0.56 + i * 0.21)
		var size := Vector3(0.17 + 0.08 * (i % 3), 0.015, 0.03)
		ripples.add(_frame * Transform3D(Basis.from_scale(size), at), WATER)
	ripples.build(_ripples, _cube, _luminous())


func _ladder(lowered: bool) -> void:
	var turn := Basis(Vector3.RIGHT, -PI / 2 if lowered else -0.13)
	var frame := _frame
	_frame = frame.translated_local(Vector3(0, 0.14, 0.61)) * Transform3D(turn, Vector3.ZERO)
	for side: int in [-1, 1]:
		_box(Vector3(0.47 * side, 1.2, 0), Vector3(0.12, 2.4, 0.15), OAK)
	for i in 7:
		var point := Vector3(0, 0.24 + i * 0.315, 0)
		_box(point, Vector3(0.94, 0.085, 0.09), PINE)
		_box(point + Vector3.BACK * 0.052, Vector3(0.64, 0.036, 0.018), SILVER, Basis.IDENTITY, true)
	_frame = frame


func _basket(tub: bool, used: bool) -> void:
	var width := 0.79 if tub else 0.56
	_post(Vector3.ZERO, width * 0.8, width, 0.83, PINE, 14)
	for i in 4:
		var r := width * (0.84 + 0.058 * i)
		_post(Vector3(0, 0.08 + i * 0.22, 0), r, r + 0.01, 0.05, IRON if tub else OAK, 14)
	_post(Vector3.UP * 0.83, width, width, 0.04, BRASS, 14)
	_post(Vector3.UP * 0.87, width * 0.89, width * 0.89, 0.01, WATER if tub else DARK, 14)
	if not used:
		_box(Vector3(0.1, 0.98, 0.11), Vector3(0.2, 0.42, 0.19), CHALK, Basis(Vector3.BACK, -0.35))


func _drawing(open: bool) -> void:
	_box(Vector3(0, 0.4, 0), Vector3(1.55, 0.8, 0.7), PINE)
	var frame := _frame
	_frame = frame.translated_local(Vector3.UP * 0.85).rotated_local(Vector3.RIGHT, -0.31 if open else -1.35)
	_box(Vector3(0, 0.48, 0), Vector3(1.28, 0.96, 0.09), CHALK)
	_box(Vector3(0, 0.61, 0.06), Vector3(0.88, 0.09, 0.05), DARK)
	for side: int in [-1, 1]:
		_box(Vector3(0.31 * side, 0.41, 0.06), Vector3(0.065, 0.43, 0.05), DARK)
	_frame = frame
