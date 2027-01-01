extends "res://art/wilderness.gd"

const Mill = Dungeon.Mill
const Parts = preload("res://art/village_parts.gd")
const District = preload("res://art/district.gd")
const KIT = District.MECHANISM

var wheel: Node3D
var lock: Parts
var _channels := {}
var _gates: Dictionary[String, MeshInstance3D] = {}


func build(_crypt, room: Room, value: int) -> void:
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
		Models.place(self, KIT, "Pier", foot)
	lock = Parts.new()
	add_child(lock)
	match room.variant:
		Dungeon.ENTRY: _bar(Vector2i.UP)
		Dungeon.HUB:
			_weir()
			_bar(Vector2i.UP)
		Dungeon.EXIT:
			_machine()
			# Beim Trockenlegen gibt nur eine Uferseite den Schlamm frei.
			for side in [-1, 1]:
				var bank := Vector2(4.09 * side, -1.96)
				if room.walkable(bank):
					_flotsam(side < 0, Vector3(bank.x, 0, bank.y))
			_bar(Vector2i.LEFT)
		Dungeon.CACHE: _boardwalk(room)
	lock._finish()
	_finish()


func sync(mill: Mill) -> void:
	lock.visible = mill.bank.is_empty() if _channels else not mill.released
	for side in _channels:
		_channels[side].visible = side != mill.bank
		_gates[side].position.y = 0.0 if side == mill.bank else 0.29


func _quay(room: Room) -> void:
	var masonry := Architecture.Parts.new()
	var timbers := Architecture.Parts.new()
	var posts := [Architecture.Parts.new(), Architecture.Parts.new()]
	var surface := Models.Sculpture.raiment()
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
				var pos := foot + Vector3.UP * (0.44 * j - 0.13)
				var tint := STONE.darkened(_rng.randf_range(0.0, 0.32))
				masonry.add(Transform3D(frame, pos), tint.linear_to_srgb())
			if i % 4 == 0:
				posts[int(rows == 6)].add(Transform3D(frame, foot), Color.WHITE)
	masonry.build(self, Models.mesh(KIT, "QuarryBlock"), surface)
	for i in 2:
		posts[i].build(self, Models.mesh(KIT, "HighPost" if i else "LowPost"), surface)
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
				var turn := Basis(Vector3.UP, -side.angle())
				timbers.add(Transform3D(turn, Vector3(p.x, 0, p.y)), Color.WHITE)
	if not timbers.transforms.is_empty():
		timbers.build(self, Models.mesh(KIT, "BankEdge"), surface)


func _bar(direction: Vector2i) -> void:
	var p := Vector2(direction) * _half
	var center := Vector3(p.x, 0.68, p.y)
	var frame := Basis(Vector3.UP, -Vector2(direction).orthogonal().angle())
	Models.place(lock, KIT, "Barrier", center, frame)


func _weir() -> void:
	Models.place(self, KIT, "Sluice", Vector3.ZERO)
	for side: String in Mill.BANKS:
		var x := -1.0 if side == Mill.WEST else 1.0
		var water := Parts.new()
		water._box(Vector3(x, 0.89, 0), Vector3(1.62, 0.06, 2.92), Color("208790"), Basis.IDENTITY, true)
		water._finish(1.4)
		_channels[side] = water
		add_child(water)
		_gates[side] = Models.place(self, KIT, "Gate", Vector3(x, 0.29, -0.8))
		_gates[side].name = "Gate_" + side
		_flotsam(side == Mill.WEST, Vector3(x * 2.81, 0, 2.17))
	_light(Vector3(0, 2.7, 0), _tint, 3.0, 6.0)


func _flotsam(west: bool, at: Vector3) -> void:
	var turn := Basis(Vector3.UP, 0.64 if west else -0.4)
	var mud := Models.Sculpture.raiment()
	mud.set_shader_parameter("fill", 0.43)
	Models.place(self, STORY_PROPS, "Straw" if west else "DoorIron", at, turn, mud)
	_contact(at, 2.67, 1.64, turn)


func _machine() -> void:
	wheel = District.waterwheel()
	wheel.position = Vector3(0, 1.94, -9.5)
	add_child(wheel)
	Models.place(self, KIT, "MachineBed", Vector3(0, 0, wheel.position.z))
	for sign_value in [-1, 1]:
		_post(Vector3(1.96 * sign_value, 2.85, -9.5), 0.23, 0.1, 0.33, _tint, 44, true)
	Models.place(lock, KIT, "WheelStop", Vector3(0, 1.26, -8.44))
	lock._box(Vector3(0, 1.26, -8.3), Vector3(0.41, 0.54, 0.09), Color("fc902c"), Basis.IDENTITY, true)
	_light(Vector3(0, 3.2, -7.7), Color("ffc071"), 5.2, 6.5)


func _boardwalk(room: Room) -> void:
	var planks := Architecture.Parts.new()
	var edge := -room.hall.gaps[0].end.y
	var length := room.bounds.end.y + edge
	var rows := ceili(length / 0.4)
	for i in rows:
		var tint := Color.WHITE.darkened(_rng.randf_range(0, 0.18))
		# Beide Schenkel des Stegs enden genau an der begehbaren Uferkante.
		var depth := minf(0.4, length - i * 0.4)
		var z := i * 0.4 + depth * 0.5 - edge
		var width := room.bounds.end.x + edge if z < edge else edge * 2.0
		var point := Vector3(width * 0.5 - edge, 0, z)
		planks.add(Transform3D(Basis.from_scale(Vector3(width, 1, depth / 0.4)), point), tint.linear_to_srgb())
	planks.build(self, Models.mesh(KIT, "Plank"), Models.Sculpture.raiment())
