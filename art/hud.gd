extends Control

signal restart

const Encounter = preload("res://game/encounter.gd")
const Fighter = preload("res://game/fighter.gd")
const GOLD := Color("e6c084")
const PAPER := Color("fff3dc")
const INK := Color("080b12e8")
const BLOOD := Color("c23e34")
const MINT := Color("74dfc9")

var _game: Encounter
var _camera: Camera3D
var _serif := SystemFont.new()
var _button := Button.new()
var _shade := GradientTexture2D.new()
var _miss := Vector2.ZERO
var _until := 0


func _ready() -> void:
	_serif.font_names = PackedStringArray(["Palatino", "Georgia", "DejaVu Serif"])
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = [Color("04060900"), Color("04060900"), Color("040609cc")]
	_shade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(0.5, 0.5)
	_shade.fill_to = Vector2(1.0, 1.0)
	_shade.width = 512
	_shade.height = 512
	add_child(_button)
	_button.text = "Erneut kämpfen   [R]"
	_button.custom_minimum_size = Vector2(240, 52)
	_button.set_anchors_and_offsets_preset(PRESET_CENTER)
	_button.position.y += 68
	_button.add_theme_font_size_override("font_size", 19)
	_button.add_theme_color_override("font_color", PAPER)
	for state in ["normal", "hover", "pressed", "focus"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("493120") if state != "normal" else Color("261d18")
		panel.border_color = PAPER if state == "focus" else GOLD
		panel.set_border_width_all(2 if state == "focus" else 1)
		_button.add_theme_stylebox_override(state, panel)
	_button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_button.pressed.connect(func(): restart.emit())


func reset(game: Encounter, camera: Camera3D) -> void:
	_game = game
	_camera = camera
	_button.hide()
	_until = 0


func reject(point: Vector2) -> void:
	_miss = point
	_until = Time.get_ticks_msec() + 400


func _draw() -> void:
	draw_texture_rect(_shade, Rect2(Vector2.ZERO, size), false)
	_title()
	_player()
	if _game.finished():
		_outcome()
		return
	_enemy()
	if Time.get_ticks_msec() < _until:
		for d in [Vector2(9, 9), Vector2(-9, 9)]:
			draw_line(_miss - d, _miss + d, PAPER, 3, true)


func _title() -> void:
	var p := Vector2(162, 46)
	_text(p, "M O U R N T O L L", 25, GOLD, _serif)
	_rule(p + Vector2(0, 14), 112)
	_text(p + Vector2(0, 41), "Die Vorkrypta", 19, PAPER, _serif)


func _player() -> void:
	var p := Vector2(64, size.y - 62)
	_diamond(p, 40, INK)
	_diamond(p, 35, GOLD)
	_diamond(p, 33, INK)
	# Die gesprungene Glocke als Wappen.
	var bell := PackedVector2Array([Vector2(-14, 9), Vector2(-10, 4), Vector2(-8, -9),
		Vector2(0, -14), Vector2(8, -9), Vector2(10, 4), Vector2(14, 9)])
	draw_colored_polygon(Transform2D(0.0, p) * bell, GOLD)
	draw_circle(p + Vector2(0, 13), 3, GOLD)
	draw_circle(p + Vector2(0, -15), 3, GOLD)
	draw_polyline(PackedVector2Array([p + Vector2(5, 10), p, p + Vector2(4, -1),
		p + Vector2(-2, -8)]), INK, 2, true)
	var bar := p + Vector2(160, 0)
	_health(bar, 230, 15, _game.hero, MINT)
	_text(bar + Vector2(-88, -16), "Leben", 19, PAPER, _serif)
	_text(bar + Vector2(70, -16), _score(_game.hero), 17, PAPER)
	if _game.finished():
		return
	var action := "Angriff" if _game.attacking else "Bereit"
	if _game.hero.phase == Fighter.Phase.RECOVERY:
		action = "Erholung"
	elif not _game.route.is_empty():
		action = "In Bewegung"
	_text(bar + Vector2(0, 31), action, 16, GOLD)
	var right := Vector2(size.x - 206, size.y - 59)
	if _game.warden.phase == Fighter.Phase.WINDUP:
		_text(right, "Klicke außerhalb des Kreises,", 18, PAPER)
		_text(right + Vector2(0, 26), "um dem Schlag auszuweichen.", 18, PAPER)
	else:
		_text(right, "Klicke zum Laufen auf den Boden", 18, PAPER)
		_text(right + Vector2(0, 26), "und zum Angriff auf den Hüter.", 18, PAPER)


func _enemy() -> void:
	var enemy := _game.warden
	var feet := _game.warden_pos
	var p := _camera.unproject_position(Vector3(feet.x, 3.1, feet.y))
	p.y = maxf(76, p.y - 14)
	p.x = clampf(p.x, 114, size.x - 114)
	var message := "Glockenhüter"
	var color := PAPER
	if enemy.phase == Fighter.Phase.WINDUP:
		message = "!  Ausweichen  !"
		color = Color("ffbf76")
	elif enemy.phase == Fighter.Phase.RECOVERY:
		message = "Erschöpft"
		color = MINT
	_text(p + Vector2(0, -35), message, 22, color, _serif)
	_health(p, 154, 9, enemy, BLOOD)
	_text(p + Vector2(0, -12), _score(enemy), 15, PAPER)


func _score(actor: Fighter) -> String:
	return "%d / %d" % [actor.hp, actor.max_hp]


func _health(center: Vector2, width: float, height: float, actor: Fighter, color: Color) -> void:
	var bar := Rect2(center - Vector2(width, height) * 0.5, Vector2(width, height))
	draw_rect(bar.grow(4), INK)
	draw_rect(bar.grow(2), GOLD, false, 1)
	bar.size.x *= float(actor.hp) / actor.max_hp
	draw_rect(bar, color)
	draw_rect(Rect2(bar.position, bar.size * Vector2(1, 0.25)), color.lightened(0.32))
	for sign_x in [-1, 1]:
		_diamond(center + Vector2(sign_x * (width * 0.5 + 6), 0), 5, GOLD)


func _outcome() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("04070b99"))
	var center := size * 0.5
	var won := _game.hero.hp > 0
	_text(center + Vector2(0, -44), "Sieg" if won else "Niederlage", 54, GOLD, _serif)
	_rule(center + Vector2(0, -19), 220)
	var line := "Der Glockenhüter ist gefallen." if won else "Weiche vor dem Hammerschlag aus."
	_text(center + Vector2(0, 16), line, 22, PAPER)
	if not _button.visible:
		_button.show()
		_button.grab_focus()


func _diamond(p: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2.UP * radius, p + Vector2.RIGHT * radius,
		p + Vector2.DOWN * radius, p + Vector2.LEFT * radius]), color)


func _rule(center: Vector2, half_width: float) -> void:
	_diamond(center, 5, GOLD)
	for side in [-1, 1]:
		draw_line(center + Vector2(11 * side, 0), center + Vector2(side * half_width, 0), GOLD, 1)


func _text(center: Vector2, content: String, height: int, color: Color,
		font: Font = ThemeDB.fallback_font) -> void:
	var start := (center - Vector2(420, 0)).round()
	draw_string_outline(font, start, content, HORIZONTAL_ALIGNMENT_CENTER, 840, height, 5, INK)
	draw_string(font, start, content, HORIZONTAL_ALIGNMENT_CENTER, 840, height, color)
