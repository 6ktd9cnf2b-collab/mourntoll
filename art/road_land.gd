extends RefCounted

const Props = preload("res://art/shaft_props.gd")
const Mine = preload("res://art/mine.gd")
const COLORS := ["948579", "2e2728", "d15627", "294f52", "8baebc", "463633", "476067",
	"675045", "9c7146", "764533", "514749", "676276", "6e4937", "52463d", "767070", "405651", "525457"]


static func build(f, road) -> void:
	var land = road.land
	var style: int = land.style
	var tint := Color(COLORS[style])
	var props := Props.new()
	f.add_child(props)
	for n in land.blocks.size():
		var rect: Rect2 = land.blocks[n]
		var at := rect.get_center()
		var base := Vector3(at.x, 0, at.y)
		var size := Vector3(rect.size.x, 0.18, rect.size.y)
		var across := rect.size.x > rect.size.y
		var axis := Vector3.RIGHT if across else Vector3.BACK
		var length := maxi(int(size.x), int(size.z))
		var low: bool = style in [1, 2, 3, 4, 6, 15] and n % 3 != 0
		f._box(base + Vector3.UP * 0.05, size, tint.darkened(0.35))
		if low:
			# Tiefe Rinnen erkennt man an den beiden gesäumten Ufern.
			f._box(base + Vector3.UP * 0.12, size * 0.92, tint)
			for side in [-1, 1]:
				var rim := Vector3.BACK if across else Vector3.RIGHT
				f._box(base + rim * side * (minf(size.x, size.z) * 0.5 - 0.1) + Vector3.UP * 0.27,
					Vector3(0.19, 0.39, 0.19) + axis * (length - 0.2), f.TRIM)
		else:
			var count := maxi(1, floori(length / 2.0))
			for j in count:
				var p := base + axis * ((j + 0.5) / count - 0.5) * length
				_piece(f, style, p, tint, n + j)
		if n % 3 == 1 and not low:
			f._brazier(base + Vector3.UP * 1.24, f.Brazier.MARKER)
		if style >= 7 and n % 3 == 0:
			props._place(at, PI / 2 if not across else 0.0)
			props._frame.origin.y = 1.15
			match style:
				7: props._door(n % 4 + 1, false)
				8: props._sieve(n % 2)
				9: props._mold(n % 3, true, false)
				10: props._drive("belt", false, false)
				11: props._strut(true)
				12: props._bench(n + 1, true)
				13: props._press(true)
				14: props._ladle()
				15: props._buoy(2, false)
				16: props._drive("cog", true, false)
		f._obstacles.append(f._obstacle(rect))
	props._finish(1.45)
	for center in road.centers:
		var at := Vector3(center.x, 0.02, center.y)
		if style == 1:
			for side in [-1, 1]:
				var line: Vector3 = at + Vector3.RIGHT * side * 2.1
				for z in range(-10, 11):
					f._model(Mine.MINING, "Sleeper", line + Vector3.BACK * z)
				for rail in [-0.5, 0.5]:
					f._model(Mine.MINING, "Rail", line + Vector3.RIGHT * rail, Basis.from_scale(Vector3(1, 1, 21)))
		elif style in [3, 6, 7, 12, 15]:
			for i in range(-9, 10):
				f._box(at + Vector3.BACK * i * 0.66, Vector3(3.2, 0.07, 0.63), Color("92684b"))
		elif style in [2, 9, 10, 16]:
			for i in range(-3, 4):
				f._grate(at + Vector3.RIGHT * i * 1.6)
		else:
			f._inlay(center)
	f._static_batches()


static func _piece(f, style: int, p: Vector3, tint: Color, index: int) -> void:
	if style == 0 and index % 3 == 0:
		f._pillar(Vector2(p.x, p.z))
	elif style in [1, 4]:
		f._salt_stack(p)
	elif style in [2, 9]:
		f._model(f.Foundry.CASTING, "Crucible", p)
	elif style in [5, 15]:
		for i in 4:
			f._box(p + Vector3.UP * (0.65 + i * 0.62), Vector3(1.35 - i * 0.2, 1.45, 1.14 - i * 0.14),
				Color("694938"), i * 0.54)
		for j in 3:
			f._box(p + Vector3.UP * (2.9 + j * 0.47), Vector3(2.4 - j * 0.3, 0.65, 2.2 - j * 0.2),
				Color("3d6652"), j * 0.7)
	else:
		for j in 3:
			f._box(p + Vector3.UP * (0.28 + j * 0.35), Vector3(1.96, 0.33, 1.89),
				tint.lightened(0.05 * ((j + index) % 4)))
		if style == 0:
			f._box(p + Vector3.UP * 1.42, Vector3(0.23, 1.5, 0.24), f.TRIM)
			f._box(p + Vector3.UP * 1.79, Vector3(0.95, 0.24, 0.24), f.TRIM)
		if style in [7, 11, 12, 13, 14]:
			for side in [-0.7, 0.7]:
				f._box(p + Vector3(side, 0.93, 0.74), Vector3(0.21, 1.74, 0.29), Color("9b7450"))
