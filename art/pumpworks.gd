extends "res://art/wilderness.gd"

const Mill = Dungeon.Mill
const Parts = preload("res://art/village_parts.gd")
const District = preload("res://art/district.gd")
const COPPER := Color("bd7441")
const DARK := Color("283541")

var wheel: Node3D
var lock: Parts
var _channels := {}


func build(crypt, room: Room, value: int, is_exit: bool) -> void:
	name = "Pumpworks"
	_rng.seed = value
	_tint = Color("7fe5e6")
	_half = room.bounds.end
	_ground(room)
	_water(room)
	var water := get_node("Water").material_override as ShaderMaterial
	water.set_shader_parameter("shallow", Color("308695"))
	water.set_shader_parameter("deep", Color("09203b"))
	_quay(room)
	for pier in room.hall.piers:
		var foot := Vector3(pier.get_center().x, 0, pier.get_center().y)
		_box(foot + Vector3.UP * 0.85, Vector3(1.38, 1.7, 1.38), STONE)
		for height in [0.17, 1.37, 1.73]:
			_box(foot + Vector3.UP * height, Vector3(1.48, 0.12, 1.48), COPPER)
		_post(foot + Vector3.UP * 1.78, 0.5, 0.34, 0.18, DARK)
	lock = Parts.new()
	add_child(lock)
	match room.variant:
		Dungeon.ENTRY: _bar(Vector2i.UP)
		Dungeon.HUB:
			_weir()
			_bar(Vector2i.UP)
		Dungeon.EXIT:
			_machine()
			_bar(Vector2i.LEFT)
		Dungeon.CACHE: _boardwalk(room)
	lock._finish()
	_finish()
	if room.hall.gate.has_area():
		for step in room.hall.treads:
			Gallery._step(crypt, step)
		crypt._batch()
		Gallery._gate(crypt, room.hall, is_exit)


func sync(mill: Mill) -> void:
	lock.visible = mill.bank.is_empty() if _channels else not mill.released
	for side in _channels:
		_channels[side].visible = side != mill.bank


func _quay(room: Room) -> void:
	for direction: Vector2i in Dungeon.DIRECTIONS:
		var axis := Vector2(direction)
		var side := axis.orthogonal()
		var center := axis * _half
		var span := roundi(side.abs().dot(_half))
		var door := direction in room.doors
		if door:
			_door(center, axis)
		for i in range(-span, span):
			if door and i >= -2 and i < 2:
				continue
			var edge := center + side * (i + 0.5) + axis * 0.45
			var foot := Vector3(edge.x, 0, edge.y)
			var frame := Basis(Vector3.UP, -side.angle())
			var rows := 6 if direction in [Vector2i.UP, Vector2i.LEFT] else 2
			for j in rows:
				_box(foot + Vector3.UP * (0.44 * j - 0.13), Vector3(0.98, 0.42, 0.86),
					STONE.darkened(_rng.randf_range(0.0, 0.32)), frame)
			if i % 4 == 0:
				_post(foot, 0.42, 0.34, rows * 0.43, BARK)
				_post(foot + Vector3.UP * (rows * 0.43), 0.4, 0.4, 0.12, COPPER)
	# Die Kaimauer folgt genau der Kante zwischen Stein und Wasser.
	for gap in room.hall.gaps:
		for direction: Vector2i in Dungeon.DIRECTIONS:
			var side := Vector2(direction).orthogonal()
			var center := gap.get_center() + Vector2(direction) * gap.size * 0.5
			var length := roundi(side.abs().dot(gap.size))
			for i in length:
				var p := center + side * (i + 0.5 - length * 0.5)
				var land := p + Vector2(direction) * 0.25
				if not room.bounds.has_point(land) or room.hall.gaps.any(func(g): return g.has_point(land)):
					continue
				_box(Vector3(p.x, -0.22, p.y), Vector3(0.98, 0.49, 0.25), WOOD, Basis(Vector3.UP, -side.angle()))


func _bar(direction: Vector2i) -> void:
	var p := Vector2(direction) * _half
	var center := Vector3(p.x, 0.68, p.y)
	var frame := Basis(Vector3.UP, -Vector2(direction).orthogonal().angle())
	for s in [-1, 1]:
		lock._box(center, Vector3(3.43, 0.21, 0.16), WOOD, frame * Basis(Vector3.BACK, s * 0.26))
	lock._box(center, Vector3(0.52, 0.53, 0.21), COPPER, frame)


func _weir() -> void:
	_box(Vector3(0, 0.4, 0), Vector3(4.2, 0.8, 3.1), STONE)
	for side: String in Mill.BANKS:
		var x := -1.0 if side == Mill.WEST else 1.0
		var water := Parts.new()
		water._box(Vector3(x, 0.89, 0), Vector3(1.62, 0.06, 2.92), Color("208790"), Basis.IDENTITY, true)
		water._finish(1.4)
		_channels[side] = water
		add_child(water)
		_box(Vector3(x, 0.83, 0), Vector3(1.62, 0.05, 2.92), WOOD)
		_box(Vector3(x, 1.09, -0.8), Vector3(1.67, 0.57, 0.18), BARK)
		_post(Vector3(x, 1.32, -0.8), 0.09, 0.09, 0.56, COPPER)
		_post(Vector3(x, 1.86, -0.8), 0.32, 0.32, 0.12, BRASS)
	for x in [-1.97, 0.0, 1.97]:
		_box(Vector3(x, 1.0, 0), Vector3(0.24, 0.44, 3.17), COPPER)
	_light(Vector3(0, 2.7, 0), _tint, 3.0, 6.0)


func _machine() -> void:
	wheel = District.waterwheel()
	wheel.position = Vector3(0, 1.94, -9.5)
	add_child(wheel)
	_box(Vector3(0, 0.1, -9.5), Vector3(4.4, 0.25, 2.45), DARK)
	for sign_value in [-1, 1]:
		_beam(Vector3(1.47 * sign_value, 0.16, -8.67), Vector3(0, 2.02, -8.67), 0.24, BARK)
		_post(Vector3(1.96 * sign_value, 0, -9.5), 0.27, 0.23, 2.85, COPPER)
		_post(Vector3(1.96 * sign_value, 2.85, -9.5), 0.23, 0.1, 0.33, _tint, 8, true)
	lock._box(Vector3(0, 1.26, -8.44), Vector3(4.27, 0.28, 0.22), COPPER)
	lock._box(Vector3(0, 1.26, -8.3), Vector3(0.41, 0.54, 0.09), Color("fc902c"), Basis.IDENTITY, true)
	_light(Vector3(0, 3.2, -7.7), Color("ffc071"), 5.2, 6.5)


func _boardwalk(room: Room) -> void:
	for i in 25:
		var wood := WOOD.darkened(_rng.randf_range(0, 0.32))
		if i >= 5:
			_box(Vector3(0, -0.04, i * 0.4 - 1.8), Vector3(4, 0.1, 0.38), wood)
		if i < 10:
			_box(Vector3(3.5, -0.04, i * 0.4 - 1.8), Vector3(room.bounds.end.x + 2, 0.1, 0.38), wood)
