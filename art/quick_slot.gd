extends Button

const Dialog = preload("res://art/dialog.gd")
const Inventory = preload("res://game/inventory.gd")
const Loot = preload("res://game/loot.gd")
const ItemIcon = preload("res://art/item_icon.gd")
const EXTENT := Vector2(50, 46)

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
	elif key in [Inventory.TONIC_KEY, Inventory.MANA_KEY]:
		var id := "tonic" if key == Inventory.TONIC_KEY else "mana"
		_count = pack.tonics(id).size()
		_symbol = Loot.TEMPLATES[id].symbol
		var amount: int = Loot.TEMPLATES[id].value
		var effect := "Bis zu %d Leben" % amount if id == "tonic" else "Bis zu %d Mana" % amount
		description = "%s × %d · " % [Loot.NAMES[id], _count]
		description += effect if _count else "Bei Enna im Dorf erhältlich"
	elif item:
		_symbol = item.symbol
		_worn = pack.equipped.get(item.slot) == item
		var bonus := "+%d Schaden" % item.damage if item.damage else "+%d Leben" % item.life
		description = item.description() + " · " + bonus
	tooltip_text = "[%d]  %s" % [key, description] + (" · Angelegt" if _worn else "")
	accessibility_name = tooltip_text
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(4, 17), str(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Dialog.GOLD)
	if _symbol >= 0:
		_icons.draw(_symbol, Vector2(25, 23), 34)
	else:
		draw_string(font, Vector2(20, 30), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Dialog.MUTED)
	if key in [Inventory.TONIC_KEY, Inventory.MANA_KEY]:
		draw_string(font, Vector2(26, 40), str(_count), HORIZONTAL_ALIGNMENT_RIGHT, 21, 15, Dialog.PAPER)
	elif _worn:
		draw_line(Vector2(4, 43), Vector2(46, 43), Dialog.MINT, 2)
		draw_polyline(PackedVector2Array([Vector2(33, 12), Vector2(37, 16), Vector2(45, 7)]),
			Dialog.MINT, 2, true)
