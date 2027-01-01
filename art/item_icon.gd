extends RefCounted

const WEAPONS = preload("res://art/weapon_icons.png")
const BASE_BLADE := 63
# Alle Silhouetten sind um den Ursprung auf einem 100 × 100 großen Feld gezeichnet.
const GOLD := Color("e6b96c")
const STEEL := Color("c2d5dd")
const DARK := Color("354354")
const WOOD := Color("ae683e")
const MINT := Color("74dfc9")
const RED := Color("de6254")
const PLUM := Color("ae82bb")

var _canvas: CanvasItem


func _init(canvas: CanvasItem) -> void:
	_canvas = canvas


static func has_symbol(symbol: int) -> bool:
	return (symbol >= 0 and symbol <= 30) or (symbol >= 40 and symbol <= BASE_BLADE)


func draw(symbol: int, center: Vector2, height: float) -> void:
	_canvas.draw_set_transform(center, 0.0, Vector2.ONE * (height / 100.0))
	if symbol < 12 or symbol >= 40:
		draw_weapon(_canvas, symbol, Rect2(-50, -50, 100, 100))
	elif symbol < 24:
		_armor(symbol)
	else:
		_remedy(symbol)
	_canvas.draw_set_transform(Vector2.ZERO)


func crown(at: Vector2) -> void:
	_canvas.draw_circle(at, 12, DARK)
	_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 5), at + Vector2(-9, -5),
		at + Vector2(-4, 0), at + Vector2(0, -8), at + Vector2(4, 0),
		at + Vector2(9, -5), at + Vector2(7, 5)]), GOLD)
	_canvas.draw_line(at + Vector2(-6, 8), at + Vector2(6, 8), GOLD, 1.6)


static func draw_weapon(canvas: CanvasItem, symbol: int, area: Rect2) -> void:
	# Bisherige Nummern bleiben erhalten, 32 bis 39 gehören den Zaubern.
	var index := symbol if symbol < 12 else symbol - 28
	var size := WEAPONS.get_width() / 6.0
	var tile := Vector2(index % 6, floori(index / 6.0)) * size
	canvas.draw_texture_rect_region(WEAPONS, area, Rect2(tile, Vector2.ONE * size))


func _armor(symbol: int) -> void:
	var tint: Color = [WOOD, GOLD, STEEL, STEEL, GOLD, RED, WOOD, MINT, STEEL, PLUM, RED, MINT][symbol - 12]
	if symbol < 15:
		_poly([0,-28, 14,-46, 38,-35, 25,-12, 21,36, 0,48,
			-21,36, -25,-12, -38,-35, -14,-46], tint)
		for side in [-1, 1]:
			_line(side * 28, -29, 0, -6, DARK, 5)
			if symbol == 13:
				_dot(side * 29, -29, 14, STEEL)
		if symbol == 14:
			for col in range(-2, 3):
				_dot(col * 8, 6, 3.5, DARK)
		_line(-22, 23, 22, 23, DARK, 10)
		_line(-5, 23, 5, 23, GOLD, 8)
	elif symbol < 18:
		if symbol == 15:
			_poly([-34,3, -28,-18, -13,-31, 13,-31, 28,-18, 34,3], tint)
			_line(0, -32, 0, 25, GOLD, 7)
			_line(-39, 3, 39, 3, GOLD, 9)
		else:
			_dot(0, -8, 31, tint)
			var jaw := 14 if symbol == 17 else 29
			_poly([-31,-10, 31,-10, jaw,36, -jaw,36], tint)
			_line(-23, -1, 23, -1, DARK, 9)
			_line(0, -20, 0, 18, STEEL, 6)
	elif symbol < 21:
		if symbol == 18:
			_dot(0, 0, 37, tint)
			_dot(0, 0, 29, DARK)
			_dot(0, 0, 17, GOLD)
		else:
			var tip := 45 if symbol == 19 else 34
			_poly([-35,-35, 0,-45, 35,-35, 30,21, 0,tip, -30,21], tint)
			_line(0, -42, 0, tip - 3, DARK, 7)
			_line(-31, -15, 31, -15, DARK, 6)
	else:
		var hem := 17 if symbol == 21 else 36
		_poly([-17,-34, 17,-34, hem,45, 0,30, -hem,45], tint)
		_poly([0,-26, 6,16, 0,30, -6,16], tint.darkened(0.45))
		if symbol == 23:
			_dot(0, -30, 19, tint)
			_dot(0, -27, 11, DARK)
		_dot(0, -14, 6, GOLD)


func _remedy(symbol: int) -> void:
	if symbol in [24, 30]:
		_line(0, -42, 0, -16, WOOD, 19)
		_line(-15, -33, 15, -33, GOLD, 8)
		_poly([-14,-23, 14,-23, 32,4, 17,39, -17,39, -32,4], GOLD)
		var glass := Color("bd252e") if symbol == 24 else Color("326bd3")
		_poly([-12,-18, 12,-18, 28,4, 14,34, -14,34, -28,4], glass)
		_poly([-12,-18, 12,-18, 28,4, -28,4], glass.lightened(0.23))
		if symbol == 24:
			_line(-16, 8, 16, 8, GOLD, 10)
			_line(0, -9, 0, 25, GOLD, 10)
		else:
			_poly([0,-11, 12,7, 0,25, -12,7], Color("c2eeff"))
		return
	var liquid: Color = [PLUM, GOLD, MINT, RED, STEEL][symbol - 25]
	if symbol < 27:
		var width := 12 + (symbol - 24) * 7
		_line(0, -39, 0, -16, STEEL, 17)
		_line(-12, -41, 12, -41, WOOD, 8)
		_poly([-9,-19, 9,-19, width,0, width,33, -width,33, -width,0], STEEL)
		_poly([-width+4,2, width-4,2, width-4,29, -width+4,29], liquid)
	else:
		_poly([-31,-12, 31,-12, 24,30, -24,30], liquid)
		_line(-35, -16, 35, -16, GOLD, 10)
		for i in symbol - 26:
			_dot((i - (symbol - 27) * 0.5) * 13, -29, 7, liquid)
	_line(-8, 13, 8, 13, DARK, 5)
	_line(0, 5, 0, 21, DARK, 5)


func _poly(coords: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]))
	_canvas.draw_colored_polygon(points, color)


func _dot(x: float, y: float, radius: float, color: Color) -> void:
	_canvas.draw_circle(Vector2(x, y), radius, color, true, -1, true)


func _line(x: float, y: float, end_x: float, end_y: float, color: Color, width: float) -> void:
	_canvas.draw_line(Vector2(x, y), Vector2(end_x, end_y), color, width, true)
