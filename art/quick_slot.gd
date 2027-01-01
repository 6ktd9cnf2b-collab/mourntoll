extends Button

const Dialog = preload("res://art/dialog.gd")
const Inventory = preload("res://game/inventory.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Spells = preload("res://game/spells.gd")
const ItemIcon = preload("res://art/item_icon.gd")
const ICONS = preload("res://art/quick_icons.png")
const SELECTION = preload("res://art/quick_selected.png")
const GLYPHS := {"fireball": 0, "ring": 1, "wall": 2, "frost": 3,
	"heal": 4, "portal": 5, "lure": 6, "anchor": 7}
const ICE := Color("82dcff")

var key: int
var id := ""
var selected := false
var _symbol := -1
var _count := -1
var _worn := false
var _cost := 0
var _enough := false
var _tenths := 0
var _icons := ItemIcon.new(self)


func _init(number: int) -> void:
	key = number
	name = "Quick%d" % key
	size = Vector2(62, 46)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Dialog.style_button(self, true)


func refresh(trip: Journey, remaining: float) -> void:
	var pack := trip.inventory
	id = pack.action_at(key)
	selected = pack.selected == key
	_worn = false
	_symbol = -1
	_count = -1
	var description := "Frei · Im Inventar [I] oder unter Kampfzauber [K] belegen"
	if id in GLYPHS:
		description = _spell(trip, remaining)
	elif id == Inventory.BASE:
		var weapon: String = Inventory.Calling.PROFILES[pack.calling].weapon
		_symbol = Loot.TEMPLATES[weapon].symbol if weapon else ItemIcon.BASE_BLADE
		_worn = not pack.equipped.has(Loot.WEAPON)
		description = "Grundwaffe · " + (Loot.NAMES[weapon] if weapon else "Startklinge")
	elif id:
		_count = pack.tonics(id).size()
		_symbol = Loot.TEMPLATES[id].symbol
		var amount: int = Loot.TEMPLATES[id].value
		var effect := "Bis zu %d Mana" % amount if id in Loot.MANA_POTIONS else "Bis zu %d Leben" % amount
		description = "%s × %d · " % [Loot.NAMES[id], _count]
		description += effect if _count else "Bei Enna im Dorf erhältlich"
	elif key in pack.shortcuts:
		var item := pack.shortcuts[key]
		_symbol = item.symbol
		_worn = pack.equipped.get(item.slot) == item
		var bonus := "+%d Schaden" % item.damage if item.damage else "+%d Leben" % item.life
		description = item.description() + " · " + bonus
	tooltip_text = "[%d]  %s" % [key, description] + (" · Angelegt" if _worn else "")
	accessibility_name = tooltip_text + (" · Ausgewählt" if selected else "")
	queue_redraw()


func update_magic(trip: Journey, remaining: float) -> void:
	if id not in GLYPHS:
		return
	if _enough != (trip.skills.mana >= _cost) or _tenths != _anchor_tenths(remaining):
		refresh(trip, remaining)


func _anchor_tenths(remaining: float) -> int:
	return ceili(remaining * 10 - 0.00001) if id == "anchor" else 0


func _spell(trip: Journey, remaining: float) -> String:
	_symbol = GLYPHS[id]
	_tenths = _anchor_tenths(remaining)
	var returning := id == "portal" and trip.visiting
	_cost = 0 if returning or _tenths > 0 else Spells.COST[id]
	_enough = trip.skills.mana >= _cost
	var title: String = "Rückkehr durchs Tor" if returning else Spells.NAMES[id]
	var effect: String = Spells.HINTS[id]
	if id == "frost":
		title += " · " + Spells.FROST_FORMS[trip.skills.frost_form]
	elif returning:
		effect = "Zurück an den Ausgangspunkt."
	elif _tenths > 0:
		title = "Zurück · %s s" % _countdown()
		effect = "Zum Reifanker zurückkehren · freie Strecke bis 7 m."
	elif id == "heal":
		effect = effect % Spells.HEAL
	if not _enough:
		effect = "Zu wenig Mana. " + effect
	return "%s · %d Mana · Rechtsklick\n%s" % [title, _cost, effect]


func _countdown() -> String:
	return ("%.1f" % (_tenths / 10.0)).replace(".", ",")


func _label(at: Vector2, value: String, tint: Color, height := 15) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 4, Dialog.BASE)
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


func _draw() -> void:
	if _symbol >= 0:
		var icon := Rect2(12, 3, 34, 34) if _count >= 0 else Rect2(17, 3, 40, 40)
		if id not in GLYPHS:
			_icons.quick(_symbol, icon.get_center(), icon.size.y)
		else:
			var tile := Vector2(_symbol * 300, 0)
			draw_texture_rect_region(ICONS, icon, Rect2(tile, Vector2(300, 300)))
	if selected:
		draw_texture_rect(SELECTION, Rect2(-1, -2, 64, 50), false)
	_label(Vector2(7, 18), str(key), Dialog.GOLD)
	if _count >= 0:
		_label(Vector2(37 if _count >= 10 else 44, 38), str(_count), Dialog.PAPER)
	elif _worn:
		draw_polyline(PackedVector2Array([Vector2(42, 13), Vector2(46, 17), Vector2(54, 8)]),
			Dialog.MINT, 2, true)
	elif id in GLYPHS:
		if _tenths > 0:
			_label(Vector2(8, 37), _countdown(), ICE, 14)
		else:
			_label(Vector2(6, 37), str(_cost) if _enough else "!", ICE if _enough else Color("ffad87"), 13)
