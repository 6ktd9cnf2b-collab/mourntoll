extends Button

const Dialog = preload("res://art/dialog.gd")
const Spells = preload("res://game/spells.gd")
const Skills = preload("res://game/skills.gd")
const ICE := Color("82dcff")
const FLAME := Color("ff8651")
const VIOLET := Color("c9a4ff")
const CORE := Color("fff3bc")
const CENTER := Vector2(33, 22)

var key: int
var id: String
var _cost: int
var _known := false
var _enough := false
var _tenths := 0


func _init(number: int) -> void:
	key = number
	id = Spells.KEYS[key]
	name = "Spell_" + id
	size = Vector2(53, 46)
	Dialog.style_button(self)
	for state in ["normal", "hover", "pressed"]:
		var panel := get_theme_stylebox(state)
		panel.bg_color = Color("1b1a26") if state == "normal" else Color("313956")
		panel.border_color = Dialog.BRASS if state == "normal" else ICE


func _time_left(remaining: float) -> int:
	# Die Anzeige soll bei 60 Physiktakten auch an exakten Zehnteln umspringen.
	return ceili(remaining * 10 - 0.00001)


func update_anchor(skills: Skills, remaining: float) -> void:
	if _tenths != _time_left(remaining):
		refresh(skills, false, remaining)


func refresh(skills: Skills, visiting: bool, remaining := 0.0) -> void:
	id = skills.spell_at(key)
	_tenths = _time_left(remaining) if id == "anchor" else 0
	if not id and Spells.KEYS[key] not in skills.spells:
		id = Spells.KEYS[key]
	name = "Spell_" + (id if id else str(key))
	_known = id in skills.spells
	if not id:
		tooltip_text = "[%d]  Freier Platz · Im Dorf unter Fähigkeiten [K] belegen." % key
		accessibility_name = tooltip_text
		queue_redraw()
		return
	var returning := id == "portal" and visiting
	_cost = 0 if returning or _tenths > 0 else Spells.COST[id]
	_enough = skills.mana >= _cost
	var title: String = "Rückkehr durchs Tor" if returning else Spells.NAMES[id]
	var effect: String = Spells.HINTS[id]
	if id == "frost" and _known:
		title += " · " + Spells.FROST_FORMS[skills.frost_form]
	if returning:
		effect = "Zurück an den Ausgangspunkt."
	elif _tenths > 0:
		title = "Zurück · %s s" % _countdown()
		effect = "Zum Reifanker zurückkehren · freie Strecke bis 7 m."
	elif id == "heal":
		effect = effect % Spells.HEAL
	elif id == "wall":
		effect = effect.replace("Zaubertaste", str(key))
	if not _known:
		effect = "Gesperrt · Finde das Buch eines teuflischen Magiers."
	elif not _enough:
		effect = "Zu wenig Mana. " + effect
	tooltip_text = "[%s]  %s  ·  %d Mana\n%s" % [Spells.key_name(key), title, _cost, effect]
	accessibility_name = tooltip_text
	queue_redraw()


func _countdown() -> String:
	return ("%.1f" % (_tenths / 10.0)).replace(".", ",")


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(5, 18), Spells.key_name(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Dialog.GOLD)
	if not id:
		draw_line(CENTER - Vector2.RIGHT * 8, CENTER + Vector2.RIGHT * 8, Dialog.MUTED, 2)
		return
	if not _known:
		_book()
		return
	var tint := ICE if _enough else Color("ffad87")
	if _tenths > 0:
		draw_string(font, Vector2(16, 17), _countdown(), HORIZONTAL_ALIGNMENT_CENTER, 34, 15, ICE)
		draw_string(font, Vector2(1, 38), "Zurück", HORIZONTAL_ALIGNMENT_CENTER, 51, 14, CORE)
		return
	draw_string(font, Vector2(4, 39), str(_cost) if _enough else "!", HORIZONTAL_ALIGNMENT_CENTER, 18, 13, tint)
	match id:
		"fireball":
			for i in 3:
				var p := CENTER + Vector2(1 + i * 4, 7 - i * 4)
				draw_line(p, p + Vector2(-14, -17), FLAME, 2.5, true)
			draw_circle(CENTER + Vector2(4, 5), 9, FLAME, true, -1, true)
			draw_circle(CENTER + Vector2(5, 6), 5, CORE, true, -1, true)
		"ring":
			draw_arc(CENTER, 12, 0, TAU, 32, FLAME, 4, true)
			for i in 8:
				var ray := Vector2.from_angle(i * TAU / 8)
				draw_line(CENTER + ray * 11, CENTER + ray.rotated(0.19) * 16, CORE, 2, true)
		"wall":
			for i in 3:
				var p := CENTER + Vector2(10 * (i - 1), 12)
				var tip := p + Vector2(3, -30 if i == 1 else -22)
				draw_colored_polygon(PackedVector2Array([p - Vector2(5, 0), tip, p + Vector2(5, 0)]), FLAME)
				draw_line(p, p.lerp(tip, 0.57), CORE, 2, true)
		"frost":
			for i in 6:
				var ray := Vector2.from_angle(i * TAU / 6 + PI / 6)
				draw_line(CENTER, CENTER + ray * 16, ICE, 2, true)
				for side in [-1, 1]:
					draw_line(CENTER + ray * 8, CENTER + ray.rotated(side * 0.32) * 13, ICE, 1.5, true)
		"anchor":
			var crystal := PackedVector2Array([CENTER + Vector2.UP * 16, CENTER + Vector2.RIGHT * 8,
				CENTER + Vector2.DOWN * 9, CENTER + Vector2.LEFT * 8, CENTER + Vector2.UP * 16])
			draw_polyline(crystal, ICE, 2.5, true)
			draw_line(crystal[0], crystal[2], CORE, 2, true)
			draw_arc(CENTER, 14, 0.25, PI - 0.25, 16, ICE, 2.5, true)
		"lure":
			for radius in [7, 11, 15]:
				draw_arc(CENTER, radius, -2.7, -0.44, 20, CORE, 2, true)
			draw_circle(CENTER, 3.5, Dialog.MINT, true, -1, true)
			for side in [-1, 1]:
				draw_line(CENTER + Vector2(side * 3, 6), CENTER + Vector2(side * 6, 14), Dialog.MINT, 3, true)
		"heal":
			for axis in [Vector2.RIGHT, Vector2.UP]:
				draw_line(CENTER - axis * 12, CENTER + axis * 12, Dialog.MINT, 7)
			draw_arc(CENTER, 15, 0, TAU, 36, Dialog.MINT, 1, true)
		"portal":
			draw_set_transform(CENTER, 0, Vector2(0.7, 1))
			draw_arc(Vector2.ZERO, 16, 0, TAU, 36, VIOLET, 3, true)
			draw_arc(Vector2.ZERO, 10, 0, TAU, 36, ICE, 2, true)
			draw_set_transform(Vector2.ZERO)
			if not _cost:
				draw_line(CENTER - Vector2(12, 0), CENTER + Vector2(12, 0), CORE, 2)
				draw_polyline(PackedVector2Array([CENTER - Vector2(6, 6),
					CENTER - Vector2(12, 0), CENTER - Vector2(6, -6)]), CORE, 2)


func _book() -> void:
	var rect := Rect2(CENTER - Vector2(11, 13), Vector2(22, 26))
	draw_rect(rect, Dialog.Tracery.WINE)
	draw_rect(rect, Dialog.BRASS, false, 1)
	draw_line(rect.position + Vector2(4, 0), rect.end - Vector2(18, 0), Dialog.BRASS, 1.5)
	for y in [-10, 10]:
		draw_line(CENTER + Vector2(-11, y), CENTER + Vector2(10, y), Dialog.BRASS)
	var at := CENTER + Vector2(2, 1)
	draw_arc(at + Vector2.UP * 2, 3, PI, TAU, 12, Dialog.GOLD, 2, true)
	draw_rect(Rect2(at - Vector2(5, 2), Vector2(10, 8)), Dialog.GOLD)
	draw_circle(at + Vector2.DOWN, 1.5, Dialog.BASE)
