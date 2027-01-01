extends "res://art/dialog.gd"

const Descent = preload("res://game/descent.gd")
const Dungeon = preload("res://game/dungeon.gd")
const Mill = Dungeon.Mill
const FRAME := Vector2(944, 660)
const CAPTIONS := {Mill.WEST: "West · Engpass am Gratspieß", Mill.EAST: "Ost · Deckung vor dem Ascheschützen"}
const BANKS := {Mill.WEST: "Halme vom Kornfeld", Mill.EAST: "Türbeschlag vom unteren Hof"}
const WATER := Color("206677")

var _choices: Dictionary[String, Button] = {}
var _back: Button
var _confirm: Button
var _run: Descent
var _preview := {}
var _side := ""


func _ready() -> void:
	super()
	_back = _action("Back", "Zurück   [Esc]", Vector2(168, 48), close)
	for side: String in Mill.BANKS:
		var button := _action(side, CAPTIONS[side], Vector2(404, 52), _select.bind(side))
		button.accessibility_name = CAPTIONS[side] + " · " + BANKS[side] + " · Dieses Ufer trockenlegen"
		_choices[side] = button
	_confirm = _action("Confirm", "", Vector2(314, 54), _commit)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var start := ((size - FRAME) * 0.5).round()
	_back.position = start + Vector2(732, 37)
	_confirm.position = start + Vector2(586, 568)
	_choices[Mill.WEST].position = start + Vector2(52, 474)
	_choices[Mill.EAST].position = start + Vector2(488, 474)
	queue_redraw()


func open(run: Descent) -> void:
	_run = run
	for side: String in Mill.BANKS:
		var model := Mill.new(run.plan.seed_value, run.plan.mill.expanded)
		model.bank = side
		_preview[side] = model.machine(run.plan.doors(Dungeon.EXIT))
	_present()
	_select("")
	_choices[Mill.WEST].grab_focus()


func _select(side: String) -> void:
	_side = side
	_confirm.disabled = side.is_empty()
	_confirm.text = "Ufer wählen" if not side else ("West" if side == Mill.WEST else "Ost") + " trockenlegen"
	queue_redraw()


func _commit() -> void:
	if _run and _run.choose_bank(_side):
		close()


func close() -> void:
	_dismiss()
	_run = null
	_preview.clear()


func _draw() -> void:
	if not _run:
		return
	_draw_dialog(Rect2(((size - FRAME) * 0.5).round(), FRAME), "Das Wehr")
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(48, 143), "Welche Rinne soll ablaufen? Beide Wege führen zur Radsperre.",
		HORIZONTAL_ALIGNMENT_LEFT, 848, 22, PAPER)
	for side: String in Mill.BANKS:
		var center := Vector2(254 if side == Mill.WEST else 690, 330)
		var frame := Rect2(center - Vector2(209, 159), Vector2(418, 365))
		inset(self, frame, side == _side)
		draw_string(_serif, frame.position + Vector2(0, 29), BANKS[side], HORIZONTAL_ALIGNMENT_CENTER, 418, 20, GOLD)
		_model(_preview[side], center)
	draw_string(font, Vector2(48, 585), "Heller Stein ist trocken. Wellen markieren Wasser.",
		HORIZONTAL_ALIGNMENT_LEFT, 528, 19, PAPER)
	draw_string(font, Vector2(48, 616), "Die Wahl gilt für diesen Ausflug.", HORIZONTAL_ALIGNMENT_LEFT, 528, 19, GOLD)


func _model(room: Dungeon.Room, center: Vector2) -> void:
	var unit := minf(384.0 / room.bounds.size.x, 232.0 / room.bounds.size.y)
	draw_rect(Rect2(center + room.bounds.position * unit, room.bounds.size * unit), GOLD)
	for gap in room.hall.gaps:
		var area := Rect2(center + gap.position * unit, gap.size * unit)
		draw_rect(area, WATER)
		for y in range(7, int(area.size.y), 14):
			for x in range(4, int(area.size.x) - 16, 22):
				var p := area.position + Vector2(x, y)
				draw_polyline(PackedVector2Array([p, p + Vector2(5, -2), p + Vector2(10, 2), p + Vector2(15, 0)]),
					MINT, 1.5, true)
	for pier in room.hall.piers:
		draw_rect(Rect2(center + pier.position * unit, pier.size * unit), BASE)
	var hub := center + room.hall.belfry.get_center() * unit
	draw_arc(hub, 12, 0, TAU, 30, BASE, 4, true)
	for i in 4:
		var ray := Vector2.from_angle(PI * i / 4) * 13
		draw_line(hub - ray, hub + ray, BASE, 2, true)
	var foot := center + Vector2(0, 123)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-9, 0), foot + Vector2(0, -18), foot + Vector2(9, 0)]), BASE)
