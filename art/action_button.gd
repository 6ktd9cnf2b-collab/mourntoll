extends Button

const Dialog = preload("res://art/dialog.gd")
const GOLD := Dialog.GOLD

var _fill := 0.0
var _ready_to_cast := false


func configure() -> void:
	Dialog.style_button(self)
	if name == &"Restart":
		return
	# Die Symbole liegen in der linken Innenkante und lassen die echte
	# Beschriftung für Tastaturbedienung und Vorlesefunktionen stehen.
	for state in ["normal", "hover", "pressed", "disabled"]:
		var panel := get_theme_stylebox(state)
		panel.content_margin_left = 28
		panel.content_margin_right = 4
	if name in [&"Bag", &"Skills", &"Pause", &"Sound"]:
		add_theme_font_size_override("font_size", 16)


func charge(progress: float, usable: bool) -> void:
	if _fill != progress or _ready_to_cast != usable:
		_fill = progress
		_ready_to_cast = usable
		queue_redraw()


func _draw() -> void:
	var p := Vector2(17, size.y * 0.5)
	draw_set_transform(p)
	match name:
		&"AimWall":
			draw_arc(Vector2.ZERO, 7, 0, TAU, 24, GOLD, 1.6, true)
			for axis in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
				draw_line(axis * 4, axis * 10, GOLD, 2, true)
		&"Bag":
			draw_arc(Vector2(0, -4), 4, PI, TAU, 12, GOLD, 1.5, true)
			draw_rect(Rect2(-8, -4, 16, 11), GOLD, false, 1.5, true)
			_line([Vector2(-8, -3), Vector2(0, 2), Vector2(8, -3)])
			draw_circle(Vector2(0, 2), 1.7, GOLD)
		&"Skills":
			for i in 4:
				draw_set_transform(p, i * PI / 2.0)
				_line([Vector2(-3, -3), Vector2(0, -10), Vector2(3, -3)])
			draw_circle(Vector2.ZERO, 1.8, GOLD)
		&"Pause":
			for x in [-4, 4]:
				draw_line(Vector2(x, -7), Vector2(x, 7), GOLD, 3.0, true)
		&"Sound":
			_line([Vector2(-8, -3), Vector2(-5, -3), Vector2(0, -7), Vector2(0, 7),
				Vector2(-5, 3), Vector2(-8, 3), Vector2(-8, -3)])
			if text.begins_with("Stumm"):
				for y in [-3, 3]:
					_line([Vector2(3, y), Vector2(9, -y)])
			else:
				for radius in [4, 8]:
					draw_arc(Vector2.ZERO, radius, -0.75, 0.75, 12, GOLD, 1.5, true)
		&"Calling":
			_line([Vector2(0, 9), Vector2(-7, 2), Vector2(-8, -6), Vector2(0, -8),
				Vector2(8, -6), Vector2(7, 2), Vector2(0, 9)])
			_line([Vector2(0, -8), Vector2(0, 9)])
		&"Wrath":
			_line([Vector2(-8, 5), Vector2(-5, 1), Vector2(-4, -4), Vector2(0, -7),
				Vector2(4, -4), Vector2(5, 1), Vector2(8, 5), Vector2(-8, 5)])
			draw_circle(Vector2(0, 8), 1.8, Dialog.MINT)
		&"Cast", &"CastSecond":
			var tint := Dialog.MINT if _ready_to_cast else GOLD
			draw_arc(Vector2.ZERO, 9, -PI / 2, TAU - PI / 2, 36, Dialog.EDGE, 2.0, true)
			if _fill > 0.0:
				draw_arc(Vector2.ZERO, 9, -PI / 2, TAU * _fill - PI / 2, 36, tint, 2.0, true)
			if _ready_to_cast:
				_line([Vector2(-4, 0), Vector2(-1, 3), Vector2(5, -3)])
			else:
				draw_circle(Vector2.ZERO, 2.0, tint)


func _line(points: PackedVector2Array) -> void:
	draw_polyline(points, GOLD, 1.5, true)
