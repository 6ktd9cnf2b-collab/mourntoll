extends Button

const Dialog = preload("res://art/dialog.gd")
const Inventory = preload("res://game/inventory.gd")
const Journey = preload("res://game/journey.gd")
const Loot = preload("res://game/loot.gd")
const Spells = preload("res://game/spells.gd")
const ItemIcon = preload("res://art/item_icon.gd")
const SOCKET = preload("res://art/quick_bar.png")
const EMBLEMS = preload("res://art/nebelsilber/icons.png")
const EQUIPMENT := {ItemIcon.BASE_BLADE: 0, 1: 1, 4: 2, 24: 4, 30: 5}
const SPELLS := {"portal": 3, "fireball": 6, "frost": 7, "ring": 8, "lure": 9}
const TILES := [Rect2(82, 20, 320, 348), Rect2(487, 44, 268, 309), Rect2(840, 20, 306, 352),
	Rect2(1185, 23, 372, 362), Rect2(1623, 21, 253, 352), Rect2(117, 419, 248, 351),
	Rect2(435, 398, 353, 361), Rect2(820, 400, 339, 377), Rect2(1181, 411, 381, 344),
	Rect2(1588, 416, 301, 345)]
const ICONS = preload("res://art/quick_icons.png")
const SELECTION = preload("res://art/quick_selected.png")
const GLYPHS := {"fireball": 0, "ring": 1, "wall": 2, "frost": 3,
	"heal": 4, "portal": 5, "lure": 6, "anchor": 7}
const ICE := Color("82dcff")

var key: int
var id := ""
var selected := false
var conversation := false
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
	size = Vector2(76, 76)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Dialog.style_button(self, true)
	for state in ["normal", "focus", "pressed", "hover", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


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


func _label(at: Vector2, value: String, tint: Color, height: int) -> void:
	var start := at - Vector2.RIGHT * 45
	draw_string_outline(Dialog.BODY, start, value, HORIZONTAL_ALIGNMENT_CENTER, 90, height, 4, Dialog.BASE)
	draw_string(Dialog.BODY, start, value, HORIZONTAL_ALIGNMENT_CENTER, 90, height, tint)


func _icon(at: Vector2, diameter: float) -> void:
	var spell := id in GLYPHS
	var tile: int = SPELLS.get(id, -1) if spell else EQUIPMENT.get(_symbol, -1)
	if tile >= 0:
		var source: Rect2 = TILES[tile]
		var extent := source.size * diameter / maxf(source.size.x, source.size.y)
		draw_texture_rect_region(EMBLEMS, Rect2(at - extent * 0.5, extent), source)
	elif spell:
		draw_texture_rect_region(ICONS, Rect2(at - Vector2.ONE * diameter * 0.5, Vector2.ONE * diameter),
			Rect2(_symbol * 300, 0, 300, 300))
	else:
		_icons.quick(_symbol, at, diameter * 0.93)


func _draw() -> void:
	var at := size * 0.5
	var unit := size.x / 96.0
	draw_texture_rect(SOCKET, Rect2(Vector2.ZERO, size), false, Color("dbd5cd"))
	draw_circle(at, 44 * unit, Color("071119aa"), true, -1, true)
	if _symbol >= 0:
		_icon(at, (81 if _symbol == ItemIcon.BASE_BLADE else 72) * unit)
	if selected:
		draw_texture_rect(SELECTION, Rect2(at - Vector2(60, 74) * unit, Vector2(120, 148) * unit), false)
	if has_focus():
		draw_dashed_line(at + Vector2(-21, 80) * unit, at + Vector2(21, 80) * unit, ICE, 2, 5)
		draw_arc(at, 42 * unit, 0, TAU, 80, ICE, 2, true)
	if is_hovered() and not disabled:
		for side in [-1, 1]:
			Dialog.Tracery.gem(self, at + Vector2.RIGHT * side * 42 * unit, 5, Dialog.PAPER)
	_label(at + Vector2.DOWN * (82 if selected else 77) * unit, str(key), Dialog.PAPER, roundi(28 * unit))
	if conversation:
		return
	var badge := at + Vector2(30, 34) * unit
	var height := maxi(15, roundi(20 * unit))
	if _count >= 0:
		_label(badge, str(_count), Dialog.PAPER, height)
	elif _worn:
		_label(badge, "✓", Dialog.MINT, height)
	elif id in GLYPHS:
		if _tenths > 0:
			_label(badge, _countdown(), ICE, height)
		else:
			_label(badge, str(_cost) if _enough else "!%d" % _cost, ICE if _enough else Color("ffbfaa"), height)
