extends RefCounted

const Fighter := preload("res://game/fighter.gd")
const Loot := preload("res://game/loot.gd")
const POLES := ["pike", "fork", "halberd"]
const EDGE := Color("dceffd")


static func two_handed(id: String) -> bool:
	return id in Loot.STRIKES and id not in Loot.ONE_HANDED


# Beim Treffer teilen sich Arm und Waffe die Reichweite des normalen Angriffs.
static func grip_distance(id: String, grip := "base") -> float:
	if id in POLES:
		return 0.48
	if two_handed(id):
		return 0.55
	# Beim kurzen Griff bleibt die Hand näher am Körper. Auch mit langem
	# Griff bleibt der Arm gebeugt, die übrige Reichweite trägt die Waffe.
	return 0.70 + clampf(Loot.GRIPS[grip].reach, -0.13, 0.03)


# Der Ursprung liegt in der hinteren Hand. Die Spitze zeigt nach -Z.
static func build(f, id: String, grip := "base") -> void:
	var reach: float = Fighter.HERO.reach if id.is_empty() else Loot.strike_for(id, grip).reach
	var tip := Vector3.FORWARD * (reach - grip_distance(id, grip))
	match id:
		"", "dirk", "bronze", "greatsword":
			_sword(f, id, tip)
		"hatchet", "greataxe", "cleaver":
			_axe(f, id, tip)
		"mallet", "maul":
			_hammer(f, id == "maul", tip)
		"mace":
			_mace(f, tip)
		"pike", "fork", "halberd":
			_pole(f, id, tip)


static func _haft(f, end: Vector3) -> void:
	f._span(Vector3.BACK * 0.14, end, 0.038, 0.034, f.ASH)
	f._span(Vector3.BACK * 0.17, Vector3.BACK * 0.11, 0.057, 0.078, f.GOLD)
	f._span(end + Vector3.BACK * 0.09, end, 0.049, 0.065, f.BRONZE)
	for i in 7:
		var start := Vector3.BACK * (0.117 - i * 0.031)
		f._span(start, start + Vector3.FORWARD * 0.027, 0.042, 0.045, f.LEATHER)


static func _sword(f, id: String, tip: Vector3) -> void:
	var guard := Vector3.FORWARD * (0.57 if id == "greatsword" else 0.12)
	if id.is_empty():
		_haft(f, guard)
		for side: int in [-1, 1]:
			var wing := guard + Vector3(side * 0.156, 0, 0.014)
			f._span(guard, wing, 0.04, 0.018, f.GOLD)
			f._span(wing, wing + Vector3(side * 0.052, 0, -0.024), 0.018, 0.033, f.BRONZE)
		var point := tip + Vector3.BACK * 0.19
		f._span(guard, point, 0.067, 0.047, EDGE, 0.34, 4)
		f._span(point, tip, 0.047, 0.001, f.SILVER, 0.34, 4)
		f._span(guard, point, 0.036, 0.018, f.STEEL, 0.94, 4)
		return
	_haft(f, guard)
	var quillon := 0.34 if id == "greatsword" else 0.17
	for side: int in [-1, 1]:
		var end := guard + Vector3(side * quillon, 0, -0.075 if id == "bronze" else 0.045)
		f._span(guard, end, 0.05, 0.035, f.GOLD)
	f._span(guard + Vector3.DOWN * 0.065, guard + Vector3.UP * 0.065, 0.08, 0.06, f.JADE, 1, 4)
	if id == "greatsword":
		var shoulder := guard + Vector3.FORWARD * 0.18
		f._span(guard, shoulder, 0.145, 0.13, f.STEEL, 0.45, 4)
		f._span(shoulder, tip + Vector3.BACK * 0.22, 0.13, 0.095, f.SILVER, 0.4, 4)
		f._span(tip + Vector3.BACK * 0.22, tip, 0.095, 0.001, EDGE, 0.4, 4)
	elif id == "dirk":
		var heel := guard + Vector3.FORWARD * 0.08
		f._span(guard, heel, 0.062, 0.125, f.STEEL, 0.46, 4)
		f._span(heel, tip, 0.125, 0.001, EDGE, 0.46, 4)
	else:
		var leaf := tip + Vector3.BACK * 0.25
		f._span(guard, leaf, 0.078, 0.125, f.BRONZE, 0.46, 4)
		f._span(leaf, tip, 0.125, 0.001, f.GOLD, 0.46, 4)


static func _axe(f, id: String, tip: Vector3) -> void:
	var width := 0.34 if id == "hatchet" else 0.56
	var head := tip + Vector3.BACK * width * 0.5
	_haft(f, head)
	f._span(head + Vector3.DOWN * 0.09, head + Vector3.UP * 0.11, 0.105, 0.096, f.STEEL)
	if id == "greataxe":
		for side: int in [-1, 1]:
			_bit(f, head, width, side * 0.41, f.SILVER)
	elif id == "cleaver":
		_bit(f, head, width, -0.32, f.SILVER, true)
	else:
		_bit(f, head, width, -0.26, f.GOLD)


static func _bit(f, head: Vector3, width: float, drop: float, tint: Color, beard := false) -> void:
	# Die beiden Wangen laufen in einer gemeinsamen gebogenen Schneide zusammen.
	var rim := [
		Vector2(-0.2, 0), Vector2(0.25, 0), Vector2(0.5, 0.77), Vector2(0.27, 0.96),
		Vector2(-0.16, 1), Vector2(-0.71 if beard else -0.5, 0.84), Vector2(-0.21, 0.34),
	]
	for side: int in [-1, 1]:
		var cheek := head + Vector3(side * 0.072, drop * 0.43, 0)
		for i in rim.size():
			var a: Vector2 = rim[i - 1]
			var b: Vector2 = rim[i]
			var p := head + Vector3(0, a.y * drop, -a.x * width)
			var q := head + Vector3(0, b.y * drop, -b.x * width)
			f._sculpture.surface.set_smooth_group(-1)
			f._sculpture.surface.set_uv(f.Sculpture.METAL)
			f._sculpture.surface.set_color(EDGE if i in [3, 4, 5] else tint)
			f._sculpture.surface.add_vertex(cheek)
			f._sculpture.surface.add_vertex(p if side * drop < 0 else q)
			f._sculpture.surface.add_vertex(q if side * drop < 0 else p)


static func _hammer(f, large: bool, tip: Vector3) -> void:
	var radius := 0.25 if large else 0.145
	var head := tip + Vector3.BACK * radius
	_haft(f, head)
	if large:
		# Beim Glockenbrecher weitet sich der Kopf bis zum massiven Schlagring.
		var neck := head + Vector3.UP * 0.19
		var lip := head + Vector3.DOWN * 0.29
		f._span(neck + Vector3.UP * 0.14, neck, 0.061, 0.17, f.GOLD)
		f._span(neck, head, 0.17, 0.155, f.STEEL)
		f._span(head, lip, 0.155, radius, f.BRONZE)
		f._span(lip, lip + Vector3.DOWN * 0.09, radius, radius, f.GOLD)
		for i in 12:
			var axis := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12)
			f._span(head + axis * 0.15, lip + axis * 0.24, 0.016, 0.026, f.STEEL)
		f._span(head + Vector3.LEFT * 0.18, head + Vector3.RIGHT * 0.18, 0.09, 0.09, f.GOLD, 1, 4)
		return
	for side: int in [-1, 1]:
		var axis := Vector3.UP * radius * side
		f._span(head, head + axis, radius * 0.85, radius * 0.74, f.STEEL)
		f._span(head + axis, head + axis * 1.24, radius * 0.74, radius, f.BRONZE)
		f._span(head + axis * 1.24, head + axis * 1.53, radius, radius * 0.91, f.SILVER)
	f._span(head + Vector3.DOWN * 0.05, head + Vector3.UP * 0.05, radius, radius, f.DARK)


static func _mace(f, tip: Vector3) -> void:
	var socket := tip + Vector3.BACK * 0.36
	var crown := tip + Vector3.BACK * 0.14
	_haft(f, socket)
	f._span(socket, crown, 0.09, 0.125, f.STEEL)
	f._span(crown, tip, 0.125, 0.002, f.GOLD)
	for i in 6:
		var fin := crown + Vector3.UP.rotated(Vector3.FORWARD, i * TAU / 6) * 0.22
		f._span(socket, fin, 0.066, 0.028, f.SILVER, 0.8, 4)
		f._span(fin, tip + Vector3.BACK * 0.06, 0.028, 0.047, EDGE, 0.8, 4)


static func _pole(f, id: String, tip: Vector3) -> void:
	var collar := tip + Vector3.BACK * 0.54
	var blade := collar + Vector3.FORWARD * 0.17
	_haft(f, collar)
	var metal: Color = f.GOLD if id == "fork" else f.SILVER
	f._span(collar, blade, 0.059, 0.112, metal, 0.57, 4)
	f._span(blade, tip, 0.112, 0.001, metal, 0.57, 4)
	match id:
		"fork":
			for side: int in [-1, 1]:
				var tine := collar + Vector3(0.22 * side, 0, -0.13)
				f._span(collar, tine, 0.052, 0.037, f.BRONZE)
				f._span(tine, tine + Vector3.FORWARD * 0.32, 0.044, 0.002, f.GOLD, 1, 4)
		"halberd":
			_bit(f, collar, 0.53, -0.35, f.GOLD, true)
			f._span(collar, collar + Vector3(0, 0.24, 0.18), 0.089, 0.002, f.SILVER, 1, 4)
		"pike":
			f._span(collar, collar + Vector3(0, -0.25, 0.53), 0.088, 0.002, f.SCARF, 0.8, 4)
