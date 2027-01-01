extends RefCounted

const Loot = preload("res://game/loot.gd")
const BASE_BLADE := 63
const GOLD := Color("e6b96c")
const DARK := Color("354354")

const SWORDS = preload("res://art/items/swords.png")
const POLES = preload("res://art/items/poles.png")
const LEGENDS = preload("res://art/items/legends.png")
const HAMMERS = preload("res://art/items/hammers.png")
const AXES = preload("res://art/items/axes.png")
const RELICS = preload("res://art/items/relics.png")
const BLADES = preload("res://art/items/blades.png")
const ARMOR = preload("res://art/items/armor.png")
const MANTLES = preload("res://art/items/mantles.png")
const POTIONS = preload("res://art/items/potions.png")
const BOOKS = preload("res://art/items/books.png")

# Bildausschnitte in Originalpixeln. Freiräume zwischen den Motiven bleiben außerhalb.
const PIECES := {
	"": [SWORDS, Rect2(20, 99, 210, 810)],
	"bronze": [SWORDS, Rect2(258, 22, 210, 974)],
	"greatsword": [SWORDS, Rect2(500, 126, 222, 765)],
	"hrunting": [SWORDS, Rect2(783, 15, 198, 983)],
	"blacksword": [SWORDS, Rect2(1023, 178, 228, 671)],
	"excalibur": [SWORDS, Rect2(1274, 127, 243, 754)],
	"pike": [POLES, Rect2(76, 49, 97, 921)],
	"fork": [POLES, Rect2(299, 53, 165, 917)],
	"halberd": [POLES, Rect2(542, 52, 178, 918)],
	"gaebolg": [POLES, Rect2(825, 53, 125, 915)],
	"gungnir": [POLES, Rect2(1070, 52, 137, 918)],
	"pelias": [POLES, Rect2(1334, 50, 116, 920)],
	"ruyi": [LEGENDS, Rect2(97, 54, 61, 917)],
	"balmung": [LEGENDS, Rect2(275, 159, 218, 704)],
	"kusanagi": [LEGENDS, Rect2(547, 52, 186, 920)],
	"gram": [LEGENDS, Rect2(784, 133, 221, 764)],
	"durendal": [LEGENDS, Rect2(1045, 168, 214, 685)],
	"trident": [LEGENDS, Rect2(1317, 54, 182, 918)],
	"maul": [HAMMERS, Rect2(39, 208, 254, 617)],
	"mallet": [HAMMERS, Rect2(333, 149, 262, 736)],
	"mace": [HAMMERS, Rect2(657, 216, 222, 607)],
	"mjolnir": [HAMMERS, Rect2(944, 201, 265, 633)],
	"heracles": [HAMMERS, Rect2(1282, 35, 199, 944)],
	"hatchet": [AXES, Rect2(39, 102, 298, 830)],
	"greataxe": [AXES, Rect2(430, 41, 283, 935)],
	"cleaver": [AXES, Rect2(798, 91, 316, 844)],
	"diamondaxe": [AXES, Rect2(1193, 42, 300, 934)],
	"greenaxe": [RELICS, Rect2(34, 122, 245, 788)],
	"parashu": [RELICS, Rect2(321, 122, 240, 793)],
	"trishula": [RELICS, Rect2(677, 41, 188, 940)],
	"rostam": [RELICS, Rect2(938, 287, 243, 467)],
	"vajra": [RELICS, Rect2(1265, 123, 216, 795)],
	"dirk": [BLADES, Rect2(61, 50, 272, 935)],
	"carnwennan": [BLADES, Rect2(432, 38, 277, 950)],
	"harpe": [BLADES, Rect2(771, 78, 340, 884)],
	"firewhip": [BLADES, Rect2(1198, 41, 241, 945)],
	"plate": [ARMOR, Rect2(66, 65, 359, 380)],
	"mail": [ARMOR, Rect2(601, 18, 332, 476)],
	"jerkin": [ARMOR, Rect2(1093, 68, 362, 385)],
	"cap": [ARMOR, Rect2(73, 657, 375, 233)],
	"helm": [ARMOR, Rect2(585, 583, 349, 357)],
	"mask": [ARMOR, Rect2(1083, 591, 384, 337)],
	"buckler": [MANTLES, Rect2(70, 60, 378, 392)],
	"kite": [MANTLES, Rect2(609, 25, 326, 463)],
	"tower": [MANTLES, Rect2(1132, 24, 303, 463)],
	"cape": [MANTLES, Rect2(54, 555, 399, 434)],
	"shawl": [MANTLES, Rect2(554, 561, 412, 419)],
	"shroud": [MANTLES, Rect2(1107, 532, 359, 471)],
	"tonic": [POTIONS, Rect2(263, 29, 138, 475)],
	"mana": [POTIONS, Rect2(863, 29, 138, 475)],
	"tonic_large": [POTIONS, Rect2(94, 550, 475, 646)],
	"mana_large": [POTIONS, Rect2(692, 550, 476, 645)],
	"book_fireball": [BOOKS, Rect2(15, 31, 593, 552)],
	"book_ring": [BOOKS, Rect2(639, 33, 612, 565)],
	"book_wall": [BOOKS, Rect2(7, 618, 621, 596)],
	"book_frost": [BOOKS, Rect2(638, 618, 619, 611)],
}

static var _ids: Dictionary[int, String] = {BASE_BLADE: ""}
var _canvas: CanvasItem


static func _static_init() -> void:
	for id in Loot.TEMPLATES:
		if id in PIECES:
			_ids[Loot.TEMPLATES[id].symbol] = id


func _init(canvas: CanvasItem) -> void:
	_canvas = canvas


static func has_symbol(symbol: int) -> bool:
	return symbol in _ids


func quick(symbol: int, center: Vector2, height: float) -> void:
	draw(_ids[symbol], center, height)


func draw(id: String, center: Vector2, height: float) -> void:
	# Die Diagonale lässt auch im kleinen Fundzettel Platz für die lange Klinge.
	var weapon := id.is_empty() or id in Loot.STRIKES
	_canvas.draw_set_transform(center, PI * 0.24 if weapon else 0.0)
	var area := Vector2.ONE * (height * 1.12 if weapon else height)
	paint(id, Vector2.ZERO, area)
	_canvas.draw_set_transform(Vector2.ZERO)


func paint(id: String, center: Vector2, area: Vector2) -> void:
	var sheet: Texture2D = PIECES[id][0]
	var source: Rect2 = PIECES[id][1]
	var extent := source.size * minf(area.x / source.size.x, area.y / source.size.y)
	if id in ["tonic", "mana"]:
		extent *= 0.86
	if area.y < 80 and (id.is_empty() or id in Loot.STRIKES):
		# Auf der Leiste würde der Schaft mancher Speere sonst nur einen Pixel belegen.
		extent.x = clampf(extent.y * 0.35, extent.x, extent.x * 2.5)
	var rect := Rect2(center - extent * 0.5, extent)
	var offset := Vector2(1, 1.5) if area.y < 80 else Vector2(2, 4)
	_canvas.draw_texture_rect_region(sheet, Rect2(rect.position + offset, extent), source, Color("000000af"))
	var tint := Color(1.38, 1.38, 1.38) if area.y < 80 else Color.WHITE
	_canvas.draw_texture_rect_region(sheet, rect, source, tint)


func crown(at: Vector2) -> void:
	_canvas.draw_circle(at, 12, DARK)
	_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 5), at + Vector2(-9, -5),
		at + Vector2(-4, 0), at + Vector2(0, -8), at + Vector2(4, 0),
		at + Vector2(9, -5), at + Vector2(7, 5)]), GOLD)
	_canvas.draw_line(at + Vector2(-6, 8), at + Vector2(6, 8), GOLD, 1.6)
