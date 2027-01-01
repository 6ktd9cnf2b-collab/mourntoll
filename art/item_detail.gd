extends Button

const Dialog = preload("res://art/dialog.gd")
const ItemIcon = preload("res://art/item_icon.gd")
const Loot = preload("res://game/loot.gd")
var _icons := ItemIcon.new(self)
var _id: String
var _title: String
var _lens: Button


func _ready() -> void:
	hide()
	name = "Detail"
	theme = Dialog.INTERFACE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	flat = true
	for state in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pressed.connect(dismiss)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func present(lens: Button, item: Loot) -> void:
	_lens = lens
	_id = item.id if item else ""
	_title = item.title if item else "Startklinge"
	accessibility_name = _title + " · Großansicht schließen"
	show()
	grab_focus()
	queue_redraw()


func dismiss() -> void:
	hide()
	_lens.grab_focus()


func _input(event: InputEvent) -> void:
	# Auch die Zifferntasten dürfen beim Betrachten keine Belegung verändern.
	if is_visible_in_tree() and event is InputEventKey:
		if event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_I, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			dismiss()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var center := size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color("090e15"))
	Dialog.Tracery.bevel(self, Rect2(Vector2.ZERO, size).grow(-19), 13,
		Color.TRANSPARENT, Color.TRANSPARENT, Dialog.BRASS)
	draw_string(get_theme_font("heading", "Gothic"), Vector2(0, 73), _title,
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 42, Dialog.GOLD)
	Dialog.Tracery.divider(self, Vector2(center.x, 94), 193)
	var area := size - Vector2(136, 206)
	if _id.is_empty() or _id in Loot.STRIKES:
		# Bei schrägen Klingen bestimmt die gedrehte Silhouette den Maßstab.
		var frame := Transform2D(0.74, center + Vector2.DOWN * 9)
		var source: Rect2 = ItemIcon.PIECES[_id][1]
		var bounds := frame * source
		area = source.size * minf(area.x / bounds.size.x, area.y / bounds.size.y)
		draw_set_transform_matrix(frame)
		_icons.paint(_id, Vector2.ZERO, area)
		draw_set_transform(Vector2.ZERO)
	else:
		_icons.paint(_id, center + Vector2.DOWN * 9, area)
	draw_string(get_theme_font("font", "Button"), Vector2(0, size.y - 43),
		"Zurück mit Klick oder Esc", HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Dialog.PAPER)
