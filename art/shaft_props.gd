extends "res://art/village_parts.gd"

const Figure = preload("res://art/figure.gd")
const Resident = preload("res://art/resident.gd")
const Story = preload("res://game/shaft_story.gd")
const MODEL_OFFSET := Vector2(-Story.RIGHT.y, Story.RIGHT.x) * 1.65
const OAK := Color("b88653")
const PINE := Color("855840")
const IRON := Color("535965")
const DARK := Color("34333e")
const SILVER := Color("aec3cd")
const BRASS := Color("d4a759")
const CHALK := Color("ffe6ae")
const WATER := Color("6297a7")

var _bearer: Figure
var _time := 0.0
var _ripples: Node3D
var _spindle: Node3D
var _hammers: Array[Node3D] = []
var _rings: Array[Node3D] = []
var _story: Story
var _carts: Array[Node3D] = []
var _oars: Array[Node3D] = []


func build(story: Story, floor_no: int, room: int) -> void:
	for child in get_children():
		child.free()
	_bearer = null
	_ripples = null
	_spindle = null
	_story = story
	_time = 0.0
	_carts.clear()
	_oars.clear()
	_hammers.clear()
	_rings.clear()
	var tools := story.controls(floor_no, room)
	for i in tools.size():
		var tool := tools[i]
		# Der Griff liegt vor dem Werkstück. So verdeckt die Figur beim
		# Ankommen weder das nächste Werkzeug noch die Spur am Boden.
		_place(tool.point + MODEL_OFFSET, PI / 4)
		_contact(_frame.origin, 2.45, 1.8)
		if tool.active:
			_notches(1, Vector3(0, 0.04, 0.88), 0.55)
		match tool.kind:
			"coupling", "pin": _coupling(tool.used)
			"ghost": _drive("wheel", true, true)
			"brake": _drive("wheel", true, not tool.used)
			"candle": _candle(tool.used)
			"tongs": _tongs(tool.used)
			"stool": _stool()
			"quiet": _bowl(not tool.used and story.waiting() > 0.0)
			"crank", "rest": _bench_crank(tool.used and tool.kind == "crank" and not story.handed_over())
			"threshold": _crossing(story.handed_over())
			"bread": _bread()
			"buoy": _buoy(tool.mark, tool.used)
			"tilt": _sample(tool.used)
			"wall", "leak", "level": _mark(i + 1, tool.kind == "leak", tool.used)
			"tide", "ebb": _arrow(tool.kind == "ebb")
			"gate", "open": _sluice(tool.kind == "open")
			"shoots": _shoots(tool.used)
			"oars": _bench(1 + 10 * (floor_no - 29) + 5 * i, false, tool.used)
			"shoes": _shoes()
			"ladle": _ladle()
			"coin", "bell", "boat": _coin(tool.kind)
			"page", "proof", "coal": _sheet(floor_no, i, tool)
			"steam": _steam(tool.used)
			"press": _press(tool.used)
			"chain", "wet": _chain(tool.kind == "wet", tool.used)
			"spoon": _spoon()
			"bench": _bench(story.seats(floor_no, room)[i * 5], tool.used)
			"cleat": _cleat(tool.used)
			"plate", "wax": _plate(tool.kind == "plate" or tool.used)
			"ramp": _ramp(tool.used)
			"cart", "blanket", "trial": _cart(tool.kind, tool.used)
			"track", "gap": _track(tool.kind == "track", tool.used)
			"strut": _strut(tool.used)
			"hands": _hands()
			"seal", "fish": _seal(i, tool.kind == "seal")
			"wedge": _wedge(tool.used)
			"hammer": _hammer(story, i, tool.used)
			"bowl", "crack": _bowl(tool.kind == "crack")
			"helmet": _helmet()
			"beam", "notch", "template": _beam_end(tool.kind, tool.used)
			"bird": _bird(0.0)
			"blank": _blank(i)
			"apron": _apron(tool.used)
			"mold", "groove": _mold(i, tool.used, story.contracts & 1)
			"cog", "wheel", "belt":
				var active: bool = floor_no == 12 and room == 10 and tools[1].used
				_drive(tool.kind, tool.used, active and (tool.kind == "wheel" or (tool.kind == "belt" and tool.used)))
			"wheat", "millstone", "hook": _hook(tool.kind, tool.used)
			"channel": _channel(tool.used)
			"sieve": _sieve(i)
			"grain", "meal": _grain(tool.kind == "grain", tool.used)
			"shovel": _shovel(tool.used)
			"key": _door(i + 1, tool.used)
			"bolt": _door(0, tool.used)
			"raft": _planks(tool.used)
			"ladder": _ladder(tool.used)
			"basket", "tub": _basket(tool.kind == "tub", tool.used)
			"drawing": _drawing(tool.used)
	_frame = Transform3D.IDENTITY
	if floor_no == 20 and room == 10:
		_free_bearer(tools[0].used)
	if story.level == 8 and room == 10:
		show_witnesses()
	if story.level == 5 and room in Story.HALLS and story.next_slot(floor_no, room) < 0:
		_family()
	_finish(1.45)


func advance(delta: float) -> void:
	_time += delta
	for oar in _oars:
		oar.rotation.x = 0.24 * sin(_time * 2.8)
	for cart in _carts:
		var start: Vector3 = cart.get_meta("start")
		cart.position = start + cart.basis.z * (1.45 * smoothstep(0.0, 1.15, _time) - 1.45)
	for head in _hammers:
		var slot: int = head.get_meta("slot")
		head.position.y = 1.25 * _story.hammer_lift(slot)
	for ring in _rings:
		var radius := 0.1 + 0.38 * fposmod(_time, 1.0)
		ring.scale = Vector3(radius, 1, radius)
		if _story.level == 10 and _story.waiting() <= 0.0:
			ring.hide()
	if _bearer and _time - delta < 1.4:
		_lower_arms(_time)
	if _spindle:
		_spindle.rotation.z = -_time * 1.7
	if _ripples:
		_ripples.position.x = sin(_time * 3.1) * 0.035
		_ripples.position.z = sin(_time * 2.7) * 0.07


# Außerhalb des Lampenkegels muss das Werkstück hinter dem hellen
# Griff zu erkennen sein. Nur die Werkstücke fangen das Streulicht.
func _block_material() -> ShaderMaterial:
	var material := Ashlar.material()
	material.set_shader_parameter("depth", -1)
	material.set_shader_parameter("bounce_tint", Vector3(1.42, 1.53, 1.64))
	return material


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


func _hook(kind: String, used: bool) -> void:
	for side: int in [-1, 1]:
		_box(Vector3(0.61 * side, 1.08, 0), Vector3(0.13, 2.16, 0.15), PINE)
	_box(Vector3(0, 2, 0), Vector3(1.7, 0.18, 0.22), OAK)
	_box(Vector3(0, 1.41, 0), Vector3(1.1, 1.09, 0.16), DARK)
	if kind == "wheat":
		_box(Vector3(0, 1.38, 0.12), Vector3(0.04, 0.79, 0.04), CHALK, Basis.IDENTITY, true)
		for j in 3:
			for side: int in [-1, 1]:
				_box(Vector3(side * 0.11, 1.33 + j * 0.19, 0.12),
					Vector3(0.25, 0.09, 0.06), CHALK, Basis(Vector3.BACK, side * 0.78), true)
	elif kind == "millstone":
		for j in 12:
			var turn := Basis(Vector3.BACK, TAU * j / 12)
			_box(Vector3(0, 1.4, 0.11) + turn.y * 0.31, Vector3(0.15, 0.22, 0.05), SILVER, turn, true)
	else:
		_box(Vector3(0, 1.43, 0.11), Vector3(0.09, 0.71, 0.05), SILVER)
		_box(Vector3(0.13, 1.1, 0.11), Vector3(0.34, 0.09, 0.05), SILVER)
		_box(Vector3(0.27, 1.18, 0.11), Vector3(0.09, 0.21, 0.05), SILVER)
	if used:
		_grain(kind == "wheat", false)


func _channel(clear: bool) -> void:
	for side: int in [-1, 1]:
		_box(Vector3(side * 0.48, 0.17, 0), Vector3(0.17, 0.34, 2.7), IRON)
	_box(Vector3(0, 0.12, 0), Vector3(0.82, 0.04, 2.63), Color("284458"), Basis.IDENTITY, true)
	if not clear:
		for i in 12:
			var turn := Basis(Vector3.UP, sin(i * 3.7))
			_box(Vector3(0, 0.17 + i * 0.03, i * 0.08 - 0.45), Vector3(0.9, 0.06, 0.06), OAK, turn)


func _sieve(index: int) -> void:
	var frame := _frame
	_frame = _frame.translated_local(Vector3.UP * 0.67).rotated_local(Vector3.BACK, 0.44 - 0.88 * index)
	for side: int in [-1, 1]:
		_box(Vector3(side * 0.78, 0, 0), Vector3(0.1, 0.19, 1.33), OAK)
		_box(Vector3(0, 0, side * 0.61), Vector3(1.5, 0.19, 0.1), OAK)
	for i in range(-4, 5):
		_box(Vector3(i * 0.16, 0, 0), Vector3(0.027, 0.03, 1.24), SILVER, Basis.IDENTITY, true)
		_box(Vector3(0, 0, i * 0.13), Vector3(1.52, 0.03, 0.027), SILVER, Basis.IDENTITY, true)
	_frame = frame


func _grain(whole: bool, lifted: bool) -> void:
	_post(Vector3.ZERO, 0.35, 0.5, 0.45, PINE, 16)
	_post(Vector3.UP * 0.41, 0.51, 0.51, 0.04, BRASS, 16)
	_post(Vector3.UP * 0.45, 0.48, 0.48, 0.02, DARK, 16)
	if lifted:
		return
	for i in 24:
		var turn := Basis(Vector3.UP, i * 2.4)
		var point := turn.x * (0.014 * i) + Vector3.UP * (0.6 - i * 0.003)
		var size := Vector3(0.21, 0.09, 0.09) if whole else Vector3(0.09, 0.07, 0.09)
		_box(point, size, BRASS if whole else SILVER, turn)


func _shovel(used: bool) -> void:
	_box(Vector3(0, 0.34, 0), Vector3(0.68, 0.65, 0.09), SILVER)
	if not used:
		_box(Vector3(0, 1.16, 0), Vector3(0.1, 1.64, 0.12), OAK)
		_box(Vector3(0, 1.91, 0), Vector3(0.47, 0.12, 0.12), BRASS)


func _beam_end(kind: String, used: bool) -> void:
	for i in 3:
		var height := 0.14 + i * 0.26
		var length := 1.13 if kind == "notch" and i == 2 else 1.8
		_box(Vector3(0, height, 0), Vector3(length, 0.25, 0.52), OAK.darkened(0.08 * i))
		_box(Vector3(0, height, 0.267), Vector3(length * 0.7, 0.024, 0.02), PINE)
	if kind != "beam":
		_notches(2 if kind == "template" else 1, Vector3(0, 0.54, 0.29), 0.42)
	if used:
		_box(Vector3(0, 0.84, 0), Vector3(1.95, 0.06, 0.6), SILVER)


func _bird(tilt: float) -> void:
	var frame := _frame
	_frame = frame.translated_local(Vector3(-0.15, 1.06, 0)).rotated_local(Vector3.BACK, tilt)
	_frame = _frame.translated_local(Vector3.LEFT * 0.34)
	_box(Vector3(-0.13, 0.12, 0), Vector3(0.71, 0.39, 0.36), BRASS, Basis(Vector3.BACK, -0.12))
	_box(Vector3(-0.53, 0.24, 0), Vector3(0.47, 0.12, 0.25), OAK, Basis(Vector3.BACK, -0.44))
	_post(Vector3(0.15, 0.1, 0), 0.21, 0.18, 0.45, BRASS)
	_box(Vector3(0.21, 0.45, 0.17), Vector3.ONE * 0.07, DARK)
	_box(Vector3(0.56, 0.32, 0), Vector3(0.63, 0.11, 0.16), SILVER, Basis.IDENTITY, true)
	for x: float in [0.34, 0.78]:
		_box(Vector3(x, 0.13, 0), Vector3(0.07, 0.33, 0.1), BRASS, Basis.IDENTITY, true)
	_frame = frame


func _blank(index: int) -> void:
	_box(Vector3(0, 0.37, 0), Vector3(2.08, 0.74, 0.68), PINE)
	var separation := 0.28 + 0.16 * index
	for side: int in [-1, 1]:
		var x := -0.15 + (separation if side > 0 else 0.0)
		_box(Vector3(x, 0.88, 0), Vector3(0.14, 0.28, 0.21), IRON)
		_box(Vector3(x, 1.02, 0), Vector3(0.15, 0.04, 0.24), CHALK, Basis.IDENTITY, true)
	_bird(0.17 * absi(index - 1))


func _apron(strung: bool) -> void:
	for side: int in [-1, 1]:
		_post(Vector3(side * 0.82, 0, 0), 0.08, 0.08, 1.76, OAK)
	for i in 7:
		var height := 0.85 if strung else 0.35
		var amount := 1.12 if strung else 0.4
		_box(Vector3((i - 3) * 0.22, height - 0.03 * (i % 3), 0),
			Vector3(0.22, amount, 0.08), PINE.darkened((i % 3) * 0.14))


func _mold(mark: int, hot: bool, recovered: bool) -> void:
	_box(Vector3(0, 0.32, 0), Vector3(1.7, 0.64, 1.1), IRON if recovered else PINE)
	_box(Vector3(0, 0.63, 0), Vector3(1.48, 0.05, 0.89), DARK)
	_notches(mark, Vector3(0, 0.35, 0.56), 0.39)
	if hot:
		_box(Vector3(0, 0.68, 0), Vector3(0.43, 0.06, 0.83), Color("e7944a"), Basis.IDENTITY, true)


func _drive(kind: String, used: bool, spinning: bool) -> void:
	if spinning:
		_finish(1.45)
	var start := get_child_count()
	for i in 12:
		var turn := Basis(Vector3.BACK, i * TAU / 12)
		var at := Vector3(0, 1, 0) + turn.y * 0.69
		_box(at, Vector3(0.38, 0.11, 0.13), PINE if kind == "belt" else IRON, turn)
		if kind == "cog" and (i != 0 or used):
			_box(at + turn.y * 0.12, Vector3(0.15, 0.14, 0.16), BRASS, turn)
		if i % 3 == 0:
			_box(at - turn.y * 0.33, Vector3(0.1, 0.69, 0.1), OAK, turn)
		if i == 0 and spinning:
			_box(at + turn.z * 0.08, Vector3(0.31, 0.065, 0.045), CHALK, turn, true)
	if spinning:
		_finish(1.45)
		# Nach Abziehen des Riemens dreht sich nur sein Abdruck weiter.
		_spindle = _group(start, Vector3.UP)


func _group(start: int, center: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.transform = _frame.translated_local(center)
	var pieces := get_children().slice(start)
	add_child(pivot)
	for piece: Node3D in pieces:
		piece.reparent(pivot, false)
		piece.transform = pivot.transform.affine_inverse() * piece.transform
	return pivot


func _seal(index: int, bear: bool) -> void:
	_box(Vector3(0, 0.83, 0), Vector3(1.72, 1.66, 0.35), DARK)
	if bear:
		for side: int in [-1, 1]:
			_box(Vector3(side * 0.44, 1.41, 0.2), Vector3(0.28, 0.28, 0.12), BRASS)
			_box(Vector3(side * 0.23, 1.12, 0.2), Vector3(0.08, 0.08, 0.12), CHALK, Basis.IDENTITY, true)
	var facing := 1 if bear or index == 1 else -1
	_box(Vector3(0, 0.69, 0.22), Vector3(0.92, 0.31, 0.12), SILVER)
	_box(Vector3(-0.49 * facing, 0.69, 0.23), Vector3(0.29, 0.29, 0.1), BRASS, Basis(Vector3.BACK, PI / 4))
	_box(Vector3(0.32 * facing, 0.72, 0.29), Vector3.ONE * 0.08, DARK)


func _wedge(used: bool) -> void:
	for i in 6:
		var x := 0.1 * i
		var height := 0.14 + 0.1 * i
		_box(Vector3(x, height / 2.0, 0.08), Vector3(0.1, height, 0.5), IRON if used else OAK)


func _hammer(story: Story, slot: int, secured: bool) -> void:
	_box(Vector3(0, 0.19, 0), Vector3(1.74, 0.38, 0.95), IRON)
	_box(Vector3(0, 1.28, -0.37), Vector3(0.18, 2.56, 0.18), OAK)
	_box(Vector3(0, 2.12, -0.34), Vector3(0.86, 0.085, 0.21), CHALK, Basis.IDENTITY, true)
	if secured:
		_wedge(true)
	_finish()
	var start := get_child_count()
	_box(Vector3(0, 0.63, 0), Vector3(1.25, 0.5, 0.7), IRON)
	_box(Vector3(0, 0.87, 0), Vector3(1.33, 0.05, 0.74), SILVER)
	_notches(slot + 1, Vector3(0, 0.64, 0.37), 0.26)
	_finish()
	var head := _group(start, Vector3.ZERO)
	head.position.y = 1.25 * (1.0 if secured else story.hammer_lift(slot))
	if not secured:
		head.set_meta("slot", slot)
		_hammers.append(head)
		_bowl(true)


func _bowl(running: bool) -> void:
	var center := Vector3(0, 0, 0.91)
	_post(center, 0.38, 0.59, 0.38, BRASS, 24)
	_post(center + Vector3.UP * 0.38, 0.54, 0.54, 0.02, WATER, 24)
	if running:
		_box(center + Vector3.BACK * 0.5 + Vector3.UP * 0.21, Vector3(0.065, 0.4, 0.1),
			DARK, Basis(Vector3.BACK, -0.4))
		_finish()
		var start := get_child_count()
		for i in 20:
			var turn := Basis(Vector3.UP, i * TAU / 20)
			_box(center + turn.x + Vector3.UP * 0.42, Vector3(0.08, 0.025, 0.32), CHALK, turn, true)
		_finish(1.2)
		var ring := _group(start, center)
		ring.scale = Vector3(0.3, 1.0, 0.3)
		_rings.append(ring)


func _helmet() -> void:
	_post(Vector3.ZERO, 0.68, 0.57, 1.21, IRON, 12)
	_box(Vector3(0, 0.87, 0.6), Vector3(0.6, 0.07, 0.04), DARK)
	_box(Vector3(0.51, 0.65, 0.34), Vector3(0.3, 0.29, 0.09), DARK, Basis(Vector3.UP, 0.86))


func _ramp(lowered: bool) -> void:
	for step in 7:
		var z := 0.86 - 0.34 * step
		var height := 0.08 + step * (0.09 if lowered else 0.21)
		var turn := Basis(Vector3.RIGHT, 0.26 if lowered else 0.0)
		_box(Vector3(0, height, z), Vector3(1.48, 0.1, 0.35), OAK, turn)
		_box(Vector3(0, height + 0.046, z + 0.12), Vector3(1.48, 0.025, 0.048), SILVER, turn, true)


func _cart(kind: String, released: bool) -> void:
	_finish()
	var start := get_child_count()
	_box(Vector3(0, 0.5, 0), Vector3(1.28, 0.13, 1.51), PINE)
	for side: int in [-1, 1]:
		_box(Vector3(side * 0.61, 0.72, 0), Vector3(0.1, 0.41, 1.53), OAK)
		for j in 10:
			var turn := Basis(Vector3.RIGHT, j * TAU / 10)
			var at := Vector3(0.73 * side, 0.42, 0) + turn.y * 0.39
			_box(at, Vector3(0.11, 0.071, 0.26), IRON, turn)
			if j % 2 == 0:
				_box(at - turn.y * 0.195, Vector3(0.072, 0.4, 0.065), BRASS, turn)
	if kind == "trial":
		_post(Vector3(0, 0.57, 0), 0.36, 0.53, 0.61, OAK, 14)
		_post(Vector3(0, 1.18, 0), 0.49, 0.49, 0.012, DARK, 14)
	elif kind == "blanket" and not released:
		for i in 7:
			_box(Vector3(i * 0.2 - 0.6, 0.6, 0.63 + i * 0.01), Vector3(0.21, 0.91, 0.13),
				Color("a5bac1").darkened((i % 3) * 0.1), Basis(Vector3.RIGHT, -0.5))
	_finish()
	if released and kind != "blanket":
		var cart := _group(start, Vector3.ZERO)
		cart.set_meta("start", cart.position)
		_carts.append(cart)


func _track(broad: bool, placed: bool) -> void:
	_box(Vector3(0, 0.04, 0), Vector3(1.95, 0.08, 2.56), DARK)
	for side: int in [-1, 1]:
		var width := 0.25 if broad else 0.057
		for i in 8:
			var point := Vector3(0.58 * side, 0.091, (i - 3.5) * 0.31)
			_box(point, Vector3(width, 0.015, 0.27), SILVER, Basis.IDENTITY, true)
	if placed:
		_wedge(false)


func _strut(placed: bool) -> void:
	_box(Vector3(0, 0.12, 0), Vector3(1.24, 0.24, 1.31), IRON)
	_box(Vector3(0, 0.26, 0), Vector3(0.68, 0.05, 0.68), DARK)
	var turn := Basis(Vector3.BACK, 0.0 if placed else 1.38)
	_box(Vector3(0, 1.22 if placed else 0.56, 0), Vector3(0.32, 1.87, 0.32), OAK, turn)


func _hands() -> void:
	for side: int in [-1, 1]:
		var palm := Vector3(side * 0.38, 0.18, 0)
		_box(palm, Vector3(0.51, 0.24, 0.49), OAK)
		for i in 4:
			_box(palm + Vector3((i - 1.5) * 0.12, 0.11, -0.44),
				Vector3(0.097, 0.15, 0.45), BRASS, Basis(Vector3.RIGHT, 0.33))
		_box(palm + Vector3(-0.25 * side, 0.12, 0), Vector3(0.09, 0.31, 0.11), BRASS)


# Das Holz trägt jetzt den Bogen. Der Träger steht unbewaffnet dahinter.
func _free_bearer(departed: bool) -> void:
	_bearer = Figure.new(true, "troll")
	_bearer.name = "Bearer"
	_bearer._weapon.hide()
	_bearer._material.set_shader_parameter("fill", 0.8)
	_bearer.position = Vector3(0, 0, -3.18)
	_bearer.rotation.y = PI
	add_child(_bearer)
	_box(Vector3(0, 3.28, -3.18), Vector3(4.8, 0.38, 0.7), OAK)
	for x in [-2.0, 0.0, 2.0]:
		_box(Vector3(x, 1.55, -3.41), Vector3(0.35, 3.1, 0.35), OAK)
	_lower_arms(1.4 if departed else 0.0)
	if departed:
		_bearer = null


func _lower_arms(seconds: float) -> void:
	var turn := smoothstep(0.0, 1.4, seconds) * PI
	for i in 2:
		var arm := _bearer._weapon_arm if i == 0 else _bearer._off_arm
		var hand := Vector3(-0.49 if i == 0 else 0.49, 0.41 + 0.69 * cos(turn), -0.05 - 0.63 * sin(turn))
		Figure.Stance.reach(arm, _bearer._forearms[i], hand)


func _family() -> void:
	# Bewohner sind reine Darstellung. Die Zielsuche kennt nur Wachen.
	var family := Node3D.new()
	family.name = "Family"
	family.rotation.y = PI / 4
	family.position = family.basis * Vector3(-1.3, 0, -3.72)
	add_child(family)
	for i in 2:
		var role := Resident.Role.MERCHANT if i else Resident.Role.MILLER
		var person := Resident.new().model(role, Color("a99e82"))
		person.position = Vector3(i * 0.82, 0, 0)
		person.scale = Vector3.ONE * (0.59 if i else 0.71)
		family.add_child(person)


func _chain(wet: bool, taut: bool) -> void:
	var turn := Basis(Vector3.BACK, PI / 4)
	for i in 7:
		var y := 0.27 if taut else 0.24 + absf(i - 3) * 0.19
		var point := Vector3((i - 3) * 0.26, y, 0)
		_box(point, Vector3(0.33, 0.33, 0.09), BRASS if i == 6 else SILVER, turn)
		_box(point + Vector3.BACK * 0.052, Vector3(0.17, 0.17, 0.035), DARK, turn)
	if wet:
		_box(Vector3(0, 0.18, 0), Vector3(2.4, 0.02, 0.96), WATER, Basis.IDENTITY, true)


func _spoon() -> void:
	_box(Vector3(0, 0.4, 0), Vector3(1.86, 0.8, 0.84), PINE)
	_post(Vector3(-0.49, 0.82, 0), 0.11, 0.26, 0.17, BRASS)
	_box(Vector3(0.13, 0.96, 0), Vector3(0.93, 0.056, 0.13), BRASS)
	_box(Vector3(0.59, 1.03, 0), Vector3(0.12, 0.18, 0.13), BRASS)
	_box(Vector3(0.49, 1.11, 0), Vector3(0.3, 0.06, 0.13), BRASS)


func _bench(first: int, tied: bool, resting := false) -> void:
	for i in 5:
		var point := Vector3((i - 2) * 0.48, 0.43, 0)
		_box(point, Vector3(0.43, 0.15, 1.53), OAK)
		for side: int in [-1, 1]:
			_box(point + Vector3(0, -0.22, side * 0.56), Vector3(0.16, 0.42, 0.12), PINE)
		var pin := point + Vector3(0, 0.11, -0.52)
		if resting:
			_box(pin + Vector3.UP * 0.035, Vector3(0.35, 0.075, 0.12), CHALK, Basis.IDENTITY, true)
		else:
			_post(pin, 0.06, 0.06, 0.46, BRASS)
			if i == 4:
				_post(pin + Vector3.UP * 0.34, 0.104, 0.104, 0.08, CHALK, 8, true)
		_number(first + i, point + Vector3(0, 0.26, 0.61))
	if resting:
		return
	if tied:
		_box(Vector3(0, 0.78, -0.52), Vector3(2.35, 0.046, 0.046), CHALK, Basis.IDENTITY, true)
	_finish()
	var start := get_child_count()
	for i in 5:
		var point := Vector3((i - 2) * 0.48 + 0.09, 0.75, -0.68)
		_box(point, Vector3(0.056, 0.056, 1.42), OAK)
		_box(point + Vector3.FORWARD * 0.88, Vector3(0.18, 0.055, 0.49), SILVER)
	_finish()
	_oars.append(_group(start, Vector3(0, 0.75, -0.48)))


func _number(value: int, point: Vector3) -> void:
	var tag := Label3D.new()
	tag.font = preload("res://art/fonts/Mourntoll-Glockenguss.ttf")
	tag.name = "Seat%d" % value
	tag.text = str(value)
	tag.font_size = 34
	tag.pixel_size = 0.0065
	tag.modulate = CHALK
	tag.outline_size = 9
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = _frame * point
	add_child(tag)


func _cleat(tied: bool) -> void:
	_box(Vector3(0, 0.44, 0), Vector3(0.41, 0.88, 0.43), IRON)
	_box(Vector3(0, 0.81, 0), Vector3(1.72, 0.21, 0.43), BRASS)
	if tied:
		for side: int in [-1, 1]:
			_box(Vector3(0, 0.79, 0.24), Vector3(1.48, 0.055, 0.05), CHALK, Basis(Vector3.BACK, side * 0.29), true)


func _plate(marked: bool) -> void:
	_box(Vector3(0, 0.75, 0), Vector3(1.7, 1.18, 0.25), PINE)
	_box(Vector3(0, 0.75, 0.13), Vector3(1.57, 1.07, 0.05), DARK)
	if marked:
		for row in 4:
			_notches(10, Vector3(0, 0.39 + 0.24 * row, 0.16), 0.18)


func _coin(kind: String) -> void:
	_box(Vector3(0, 0.4, 0), Vector3(0.22, 0.8, 0.22), PINE)
	var center := Vector3.UP * 1.21
	for i in 20:
		var turn := Basis(Vector3.BACK, i * TAU / 20)
		_box(center + turn.y * 0.54, Vector3(0.19, 0.17, 0.14), BRASS, turn)
	if kind == "boat":
		_box(center + Vector3.DOWN * 0.09, Vector3(0.64, 0.11, 0.045), CHALK, Basis.IDENTITY, true)
		_box(center + Vector3.UP * 0.08, Vector3(0.036, 0.39, 0.045), CHALK, Basis.IDENTITY, true)
		_box(center + Vector3(0.11, 0.13, 0), Vector3(0.22, 0.19, 0.045), CHALK, Basis.IDENTITY, true)
	elif kind == "bell":
		_post(center + Vector3.DOWN * 0.16, 0.26, 0.11, 0.43, CHALK, 12, true)
		_post(center + Vector3.DOWN * 0.24, 0.05, 0.05, 0.11, CHALK, 8, true)


func _sheet(floor_no: int, index: int, tool: Dictionary) -> void:
	var row := index + 1 if tool.kind == "proof" else floor_no - 24
	_box(Vector3(0, 0.79, 0), Vector3(1.37, 1.58, 0.18), PINE)
	_box(Vector3(0, 0.88, 0.11), Vector3(1.26, 1.36, 0.04), SILVER if tool.used else Color("cda76d"))
	for i in 10:
		var width := 0.51 + 0.11 * ((i + row) % 4)
		var y := 0.29 + i * 0.094
		_box(Vector3(-0.49 + width / 2.0, y, 0.15), Vector3(width, 0.038, 0.035), DARK)
		_box(Vector3(0.46, y, 0.15), Vector3(0.058, 0.052, 0.035), IRON)
	_box(Vector3(0, 1.37, 0.15), Vector3(0.83, 0.24, 0.05), DARK)
	_notches(row, Vector3(0, 1.37, 0.19), 0.17)


func _steam(open: bool) -> void:
	_post(Vector3.ZERO, 0.31, 0.25, 1.12, IRON)
	_post(Vector3.UP * 1.12, 0.28, 0.28, 0.07, BRASS)
	if open:
		for i in 6:
			_post(Vector3(0.09 * sin(1.1 * i), 1.24 + i * 0.11, 0), 0.18 + i * 0.04, 0.23 + i * 0.04, 0.021, SILVER)


func _press(raised: bool) -> void:
	for side: int in [-1, 1]:
		_box(Vector3(side * 0.84, 0.84, 0), Vector3(0.17, 1.68, 0.57), OAK)
	_box(Vector3(0, 1.74, 0), Vector3(2.07, 0.22, 0.66), PINE)
	_box(Vector3(0, 0.44, 0), Vector3(1.68, 0.26, 1.15), PINE)
	var lift := 0.56 if raised else 0.0
	_box(Vector3(0, 0.69 + lift, 0), Vector3(1.4, 0.19, 1.04), IRON)
	_post(Vector3.UP * (0.78 + lift), 0.091, 0.091, 1.24, BRASS)
	_box(Vector3(0, 1.98 + lift, 0), Vector3(1.29, 0.062, 0.071), BRASS)


func show_witnesses() -> void:
	var witnesses := Node3D.new()
	witnesses.name = "Witnesses"
	witnesses.rotation.y = PI / 4
	add_child(witnesses)
	for side: int in [-1, 1]:
		var role := Resident.Role.SEXTON if side < 0 else Resident.Role.MERCHANT
		var witness := Resident.new().model(role)
		witness.rotation.y = -0.5 * side
		witness.position = Vector3(3.3 * side, 0, -4.01)
		witnesses.add_child(witness)


func _shoes() -> void:
	for side: int in [-1, 1]:
		_box(Vector3(0.23 * side, 0.12, 0), Vector3(0.36, 0.24, 0.88), PINE)
		_box(Vector3(0.23 * side, 0.36, -0.22), Vector3(0.36, 0.33, 0.44), OAK)
		_box(Vector3(0.23 * side, 0.52, -0.22), Vector3(0.26, 0.025, 0.31), DARK)


func _ladle() -> void:
	_post(Vector3.ZERO, 0.17, 0.43, 0.41, BRASS)
	_post(Vector3.UP * 0.41, 0.39, 0.39, 0.012, DARK)
	_box(Vector3(0.54, 0.93, 0), Vector3(0.11, 1.37, 0.11), OAK, Basis(Vector3.BACK, -0.29))


func _buoy(mark: int, tied: bool) -> void:
	var y := 0.21 if mark == 4 else 0.78
	_post(Vector3.ZERO, 0.074, 0.074, y + 0.91, OAK)
	_post(Vector3.UP * y, 0.23, 0.44, 0.33, Color("a13e36"))
	_post(Vector3.UP * (y + 0.33), 0.44, 0.22, 0.36, Color("a13e36"))
	_notches(mark, Vector3(0, y + 0.36, 0.43), 0.25)
	if tied:
		_box(Vector3(0, y + 0.76, 0), Vector3(2.79, 0.045, 0.05), CHALK, Basis.IDENTITY, true)


func _sample(tilted: bool) -> void:
	var frame := _frame
	_frame = frame.translated_local(Vector3.UP * 0.54)
	_post(Vector3.DOWN * 0.54, 0.12, 0.1, 0.54, PINE)
	if tilted:
		_frame = _frame.rotated_local(Vector3.BACK, -1.32)
	_post(Vector3.ZERO, 0.29, 0.49, 0.47, BRASS)
	_post(Vector3.UP * 0.47, 0.44, 0.44, 0.022, WATER if not tilted else DARK, 16)
	_frame = frame


func _mark(count: int, leaking: bool, selected: bool) -> void:
	_box(Vector3(0, 0.76, 0), Vector3(1.47, 1.52, 0.46), IRON)
	for i in 3:
		_box(Vector3(0, 0.32 + i * 0.38, 0.25), Vector3(1.44, 0.043, 0.07), DARK)
	if leaking or selected:
		var y := 0.32 if leaking else 0.32 + (count - 1) * 0.38
		_box(Vector3(0.35, y / 2.0, 0.32), Vector3(0.087, y, 0.064), WATER, Basis.IDENTITY, true)
	_notches(count, Vector3(0, 1.31, 0.26), 0.25)


func _arrow(ebb: bool) -> void:
	_channel(true)
	var side := -1 if ebb else 1
	_box(Vector3(0, 0.17, 0), Vector3(0.09, 0.07, 1.82), CHALK, Basis.IDENTITY, true)
	for x: int in [-1, 1]:
		var at := Vector3(x * 0.14, 0.17, 0.73 * side)
		_box(at, Vector3(0.084, 0.07, 0.51), CHALK, Basis(Vector3.UP, -side * x * 0.62), true)


func _sluice(open: bool) -> void:
	_channel(true)
	for side: int in [-1, 1]:
		_box(Vector3(0.55 * side, 0.9, 0), Vector3(0.16, 1.8, 0.21), OAK)
	var turn := Basis(Vector3.RIGHT, 1.2 if open else 0.0)
	var gate := Vector3(0, 1.68, 0) - 0.77 * turn.y
	_box(gate, Vector3(0.92, 1.55, 0.13), PINE, turn)
	_box(gate + turn.z * 0.087, Vector3(0.93, 0.11, 0.056), BRASS, turn)


func _shoots(saved: bool) -> void:
	for i in 3:
		var root := Vector3((i - 1) * (0.65 if saved else 0.27), 0, 0)
		_post(root, 0.052, 0.033, 0.91, OAK)
		for j in 3:
			var leaf := root + Vector3(0.12 * (-1 if j == 1 else 1), 0.6 + j * 0.17, 0)
			_box(leaf, Vector3(0.27, 0.12, 0.12), Color("63895c"), Basis(Vector3.BACK, -0.5 if j == 1 else 0.5))
		_box(root + Vector3.UP * 0.16, Vector3(0.26, 0.32, 0.22), SILVER)


func _coupling(closed: bool) -> void:
	for side: int in [-1, 1]:
		var inner := 0.11 if closed else 0.42
		_box(Vector3((inner + 0.34) * side, 0.61, 0), Vector3(0.82, 0.23, 0.26), IRON)
		_box(Vector3(inner * side, 0.61, 0), Vector3(0.19, 0.81, 0.54), BRASS)
		_box(Vector3((inner + 0.37) * side, 0.27, 0), Vector3(0.23, 0.54, 0.37), PINE)
	if closed:
		_post(Vector3(0, 0.19, 0), 0.066, 0.066, 1.04, SILVER)
		_post(Vector3.UP * 1.23, 0.13, 0.13, 0.09, CHALK, 8, true)


func _candle(placed: bool) -> void:
	_post(Vector3.ZERO, 0.48, 0.19, 0.31, BRASS)
	_post(Vector3.UP * 0.31, 0.13, 0.12, 0.87, SILVER)
	if placed:
		_post(Vector3.UP * 1.18, 0.063, 0.008, 0.21, CHALK, 8, true)


func _tongs(closed: bool) -> void:
	for side: int in [-1, 1]:
		var turn := Basis(Vector3.BACK, side * (0.17 if closed else 0.39))
		_box(Vector3.UP * 0.85, Vector3(0.11, 1.7, 0.15), IRON, turn)
		_box(Vector3.UP * 0.85 + turn.y * 0.81, Vector3(0.25, 0.12, 0.17), SILVER, turn)
	_box(Vector3(0, 0.85, 0.09), Vector3(0.15, 0.15, 0.04), BRASS)


func _stool() -> void:
	for i in 4:
		var height := 0.46 + i * 0.061
		_box(Vector3(-0.3 + i % 2 * 0.6, height / 2.0, -0.3 if i < 2 else 0.3), Vector3(0.11, height, 0.11), PINE)
	_box(Vector3(0, 0.61, 0), Vector3(0.91, 0.12, 0.91), OAK, Basis(Vector3.RIGHT, -0.18))


func _bench_crank(placed: bool) -> void:
	for side: int in [-1, 1]:
		_box(Vector3(0.65 * side, 0.32, 0), Vector3(0.12, 0.64, 0.58), PINE)
	_box(Vector3(0, 0.71, 0), Vector3(1.86, 0.14, 0.81), OAK)
	if placed:
		_crank(Vector3(0, 0.86, 0))


func _crank(at: Vector3) -> void:
	_box(at, Vector3(0.89, 0.11, 0.13), SILVER)
	for side: int in [-1, 1]:
		_box(at + Vector3(0.41 * side, 0, 0.13 * side), Vector3(0.13, 0.12, 0.37), BRASS)


func _crossing(complete: bool) -> void:
	# Die beiden Zielpunkte liegen auf verschiedenen Seiten der Schwelle.
	_frame = Transform3D(Basis(Vector3.UP, PI / 4), Vector3.ZERO)
	_box(Vector3.UP * 0.035, Vector3(0.41, 0.07, 3.64), PINE)
	for side: int in [-1, 1]:
		_box(Vector3(0.19 * side, 0.08, 0), Vector3(0.034, 0.023, 3.64), CHALK, Basis.IDENTITY, true)
	if complete:
		var relief := Resident.new().model(Resident.Role.MILLER)
		relief.name = "Relief"
		relief.transform = _frame.translated_local(Vector3(-1.41, 0, -2.57))
		add_child(relief)
		_crank(Vector3(-1.41, 1.04, -2.08))


func _bread() -> void:
	_box(Vector3(0, 0.22, 0), Vector3(1.33, 0.42, 0.94), PINE)
	_box(Vector3(0, 0.64, 0), Vector3(1.04, 0.39, 0.64), SILVER)
	_box(Vector3(0, 0.65, 0), Vector3(0.05, 0.42, 0.67), BRASS)
