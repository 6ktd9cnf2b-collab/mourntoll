extends Control

signal restart
signal bag_requested
signal sound_requested

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Loot = preload("res://game/loot.gd")
const NAMES := ["Vorkrypta", "Wegscheide", "Glockenschacht", "Grabkammer", "Rückkehr"]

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
var _button: Button
var _sound: Button
var _bag: Button
var _run: Descent
var _targets := {}
var _notice_until := 0
var _message := ""
var _changed := 0
var _rang := 0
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
	_button = _control("Restart", "Neuer Abstieg   [R]", Vector2(268, 52))
	_button.pressed.connect(func(): restart.emit())
	_bag = _control("Bag", "Inventar   [I]", Vector2(158, 48))
	_bag.pressed.connect(func(): bag_requested.emit())
	_sound = _control("Sound", "", Vector2(142, 48))
	_sound.pressed.connect(func(): sound_requested.emit())
	set_muted(false)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_button.position = (size - _button.size) * 0.5 + Vector2.DOWN * 96
	_bag.position = Vector2(size.x * 0.5 - 158, size.y - 78)
	_sound.position = _bag.position + Vector2(174, 0)


func _control(key: String, caption: String, dimensions: Vector2) -> Button:
	var button := Button.new()
	button.name = key
	button.text = caption
	button.size = dimensions
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", PAPER)
	for state in ["normal", "hover", "pressed", "focus"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = INK if state == "normal" else Color("493120")
		panel.border_color = PAPER if state == "focus" else GOLD
		panel.set_border_width_all(2 if state == "focus" else 1)
		if state == "focus":
			panel.bg_color = Color.TRANSPARENT
		button.add_theme_stylebox_override(state, panel)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	add_child(button)
	return button


func reset(run: Descent, camera: Camera3D) -> void:
	_run = run
	_game = run.game
	_camera = camera
	_targets.clear()
	_button.hide()
	_sound.show()
	_bag.show()
	_until = 0
	_rang = 0
	_notice_until = 0
	_changed = Time.get_ticks_msec()


func set_muted(muted: bool) -> void:
	_sound.text = "Ton aus   [M]" if muted else "Ton an   [M]"


func notice(message: String) -> void:
	_message = message
	_notice_until = Time.get_ticks_msec() + 2600


func ring() -> void:
	_rang = Time.get_ticks_msec()


func target_at(cursor: Vector2) -> Variant:
	for target in _targets:
		if _targets[target].has_point(cursor):
			return target
	for item: Loot in _run.ground():
		if cursor.distance_to(_screen(_run.ground()[item])) < 42:
			return item
	if not _run.guarded():
		for index in _run.connections():
			if cursor.distance_to(_screen(_run.threshold(index))) < 64:
				return index
	return null


func _screen(point: Vector2) -> Vector2:
	return _camera.unproject_position(Vector3(point.x, 0, point.y))


func reject(point: Vector2) -> void:
	_miss = point
	_until = Time.get_ticks_msec() + 400


func _draw() -> void:
	draw_texture_rect(_shade, Rect2(Vector2.ZERO, size), false)
	_title()
	_player()
	if _run.finished():
		_outcome()
		return
	_targets.clear()
	_map()
	_landmarks()
	if _run.guarded():
		_enemy()
	var now := Time.get_ticks_msec()
	if now < _notice_until:
		_text(Vector2(size.x * 0.5, size.y - 119), _message, 20, PAPER)
	if now - _changed < 230:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.65 * (1.0 - (now - _changed) / 230.0)))
	if Time.get_ticks_msec() < _until:
		for d in [Vector2(9, 9), Vector2(-9, 9)]:
			draw_line(_miss - d, _miss + d, PAPER, 3, true)


func _title() -> void:
	var p := Vector2(162, 46)
	_text(p, "M O U R N T O L L", 25, GOLD, _serif)
	_rule(p + Vector2(0, 14), 112)
	_text(p + Vector2(0, 41), NAMES[_run.current], 21, PAPER, _serif)


func _map() -> void:
	var center := Vector2(size.x - 117, 73)
	var plan := _run.plan
	for index in plan.cells.size():
		var axis := plan.cells[index] - plan.cells[Dungeon.HUB]
		var point := center + Vector2(axis.x - axis.y, axis.x + axis.y) * Vector2(38, 24)
		if index != Dungeon.HUB:
			draw_line(center.move_toward(point, 11), point, GOLD, 2, true)
		_diamond(point, 11, GOLD if index in _run.visited else Color("93877a"))
		_diamond(point, 9, INK)
		if index == _run.current:
			_diamond(point, 6, MINT)
			draw_arc(point, 15, 0, TAU, 28, PAPER, 1.5, true)
		elif index == Dungeon.EXIT:
			draw_circle(point, 4, GOLD)
	_text(center + Vector2(0, 62), "Seed %d  ·  v%d" % [plan.seed_value, Dungeon.VERSION], 15, PAPER)


func _landmarks() -> void:
	var forward := _run.forward()
	var elapsed := (Time.get_ticks_msec() - _rang) / 1000.0
	if _rang > 0 and elapsed < 1.8:
		var point := _screen(_run.threshold(forward)).clamp(Vector2.ONE * 35, size - Vector2.ONE * 35)
		var wave := GOLD
		wave.a = 1.0 - elapsed / 1.8
		for radius in [14, 23]:
			draw_arc(point, radius + elapsed * 42, 0, TAU, 48, wave, 2.5, true)
	for item: Loot in _run.ground():
		var bonus := "+%d Schaden" % item.damage if item.damage else "+%d Leben" % item.life
		_label(item, _run.ground()[item], item.title + "   " + bonus, MINT)
	if not _run.guarded():
		for index in _run.connections():
			var text: String = NAMES[index]
			if index == Dungeon.CACHE and index not in _run.visited:
				text += "  ·  Rüstung"
			_label(index, _run.threshold(index), text, GOLD if index == forward else PAPER)


func _label(key: Variant, point: Vector2, caption: String, color: Color) -> void:
	var foot := _screen(point)
	var w := ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 40
	var rect := _label_rect(foot, w)
	_targets[key] = rect
	draw_line(rect.get_center(), foot, Color(color, 0.65), 1.5, true)
	_diamond(foot, 5, color)
	draw_rect(rect, INK)
	draw_rect(rect, color, false, 2 if rect.has_point(get_local_mouse_position()) else 1)
	_text(rect.get_center() + Vector2.DOWN * 6, caption, 17, color)


func _label_rect(foot: Vector2, width: float) -> Rect2:
	var player := Rect2(_screen(_game.hero_pos) - Vector2(48, 128), Vector2(96, 142))
	var x := clampf(foot.x - width * 0.5, 12, size.x - width - 12)
	var y := clampf(foot.y - 96, 146, size.y - 158)
	# Zuerst über dem Ziel, dann in benachbarten Zeilen. Die Figur und
	# bereits platzierte Namen bleiben frei, auch bei mehreren abgelegten Funden.
	for i in 28:
		var row := ceili(i * 0.5) * (-1 if i % 2 else 1)
		var rect := Rect2(Vector2(x, y + row * 44).round(), Vector2(width, 38))
		if rect.position.y < 146 or rect.end.y > size.y - 110 or rect.intersects(player):
			continue
		if not _targets.values().any(func(r: Rect2): return r.grow(3).intersects(rect)):
			return rect
	return Rect2(Vector2(x, y), Vector2(width, 38))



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
	if _run.finished():
		return
	var action := "Angriff" if _game.attacking else "Bereit"
	if _game.hero.phase == Fighter.Phase.RECOVERY:
		action = "Erholung"
	elif not _game.route.is_empty():
		action = "In Bewegung"
	_text(bar + Vector2(0, 31), "%d Schaden   ·   %s" % [_game.hero.damage, action], 16, GOLD)
	var right := Vector2(size.x - 206, size.y - 59)
	if not _run.guarded():
		var tip := "Folge dem Läuten."
		if not _run.ground().is_empty():
			tip = "Klicke auf den Fund."
		elif _run.current == Dungeon.HUB:
			tip = "Das Läuten führt zum Schacht."
		elif _run.current == Dungeon.EXIT:
			tip = "Die Treppe führt zurück."
		_text(right, tip, 19, GOLD)
		_text(right + Vector2(0, 26), "Klicke auf ein Ziel, um weiterzugehen.", 16, PAPER)
	elif _game.warden.phase == Fighter.Phase.WINDUP:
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
	var won := _run.returned
	_text(center + Vector2(0, -64), "Zurück im Licht" if won else "Niederlage", 50, GOLD, _serif)
	_rule(center + Vector2(0, -39), 220)
	var line := "Weiche vor dem Hammerschlag aus."
	if won:
		line = "Deine Ausrüstung bleibt beim nächsten Abstieg erhalten."
	_text(center, line, 22, PAPER)
	_text(center + Vector2(0, 38), "Seed %d    ·    %d Schaden    ·    %d Leben" % [
		_run.plan.seed_value, _game.hero.damage, _game.hero.max_hp], 18, GOLD)
	if not _button.visible:
		_bag.hide()
		_sound.hide()
		_button.text = "Neuer Abstieg   [R]" if won else "Erneut versuchen   [R]"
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
