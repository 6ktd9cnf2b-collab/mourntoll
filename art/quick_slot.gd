extends Button

const Dialog = preload("res://art/dialog.gd")
const Inventory = preload("res://game/inventory.gd")
const Loot = preload("res://game/loot.gd")
const ItemIcon = preload("res://art/item_icon.gd")
const EXTENT := Vector2(61, 46)

var key: int
var _icons := ItemIcon.new(self)
var _symbol := -1
var _count := 0
var _worn := false


func _init(number: int) -> void:
	key = number
	name = "Quick%d" % key
	size = EXTENT
	Dialog.style_button(self)
	for state in ["normal", "hover", "pressed"]:
		var style := get_theme_stylebox(state)
		style.bg_color = Dialog.HEADER if state == "normal" else Color("28504e")


func refresh(pack: Inventory) -> void:
	var item: Loot = pack.shortcuts.get(key)
	_worn = false
	_symbol = -1
	var description := "Frei · Im Inventar Ausrüstung wählen und %d drücken" % key
	if key == Inventory.BASE_KEY:
		var id: String = Inventory.Calling.PROFILES[pack.calling].weapon
		_symbol = Loot.TEMPLATES[id].symbol if id else 0
		_worn = not pack.equipped.has(Loot.WEAPON)
		description = "Grundwaffe · " + (Loot.NAMES[id] if id else "Startklinge")
	elif key == Inventory.TONIC_KEY:
		_count = pack.tonics().size()
		_symbol = Loot.TEMPLATES.tonic.symbol
		description = "Heiltrank × %d · Heilt bis zu %d Leben" % [_count, Loot.TEMPLATES.tonic.value]
		if not _count:
			description = "Heiltrank × 0 · Bei Enna im Dorf erhältlich"
	elif item:
		_symbol = item.symbol
		_worn = pack.equipped.get(item.slot) == item
		var bonus := "+%d Schaden" % item.damage if item.damage else "+%d Leben" % item.life
		description = item.title + " · " + bonus
	tooltip_text = "[%d]  %s" % [key, description] + (" · Angelegt" if _worn else "")
	accessibility_name = tooltip_text
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(6, 18), str(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Dialog.GOLD)
	if _symbol >= 0:
		_icons.draw(_symbol, Vector2(31, 23), 36)
	else:
		draw_string(font, Vector2(25, 30), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Dialog.MUTED)
	if key == Inventory.TONIC_KEY:
		draw_string(font, Vector2(36, 40), str(_count), HORIZONTAL_ALIGNMENT_RIGHT, 21, 15, Dialog.PAPER)
	elif _worn:
		draw_line(Vector2(4, 43), Vector2(57, 43), Dialog.MINT, 2)
		draw_polyline(PackedVector2Array([Vector2(43, 12), Vector2(47, 16), Vector2(55, 7)]),
			Dialog.MINT, 2, true)
