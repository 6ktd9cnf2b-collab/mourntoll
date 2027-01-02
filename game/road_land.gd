extends RefCounted

const Book = preload("res://game/shaft_book.gd")
const SITES := ["Kirchenschiff", "Doppelgleis", "Gießhof", "Erleninseln", "Eissee",
	"Jägerlager", "Wehrkanal", "Pfahlbauten", "Kornspeicher", "Formerei", "Hammerwerk",
	"Wehrbögen", "Schiffsrumpf", "Zollhaus", "Gericht", "Apfelbäume", "Maschinenhalle"]
const FORMS := [
	[[-6,-6,2,2], [-6,6,2,2], [6,-6,2,2], [6,6,2,2]],
	[[0,-7,14,2], [0,7,14,2]],
	[[-7,0,2,14], [6,-5,4,4], [6,5,4,4]],
	[[-4,-6,12,3], [4,6,12,3]],
	[[-6,0,2,16], [6,0,2,16]],
	[[-8,4,4,4], [0,-7,4,4], [8,4,4,4]],
	[[0,-7,15,2], [0,7,15,2], [8,0,2,12]],
	[[-8,-5,5,2], [8,-5,5,2], [-8,5,5,2], [8,5,5,2]],
]
const ROUTES := ["Säulenfeld", "Querbahnen", "Gabelung", "Schikane", "Doppeldamm",
	"Dreieck", "Offener Hof", "Geteilte Mauer"]
const MOVES := ["Schützen von Säule zu Säule angehen", "Nachrücker an den Enden abfangen",
	"Gefolge am langen Arm abtrennen", "Eine Reihe im Knick aufstauen",
	"Durch die Mitte brechen oder außen umgehen", "Zum Scheitel locken und seitlich ausbrechen",
	"Den Rücken an der Stirnseite decken", "Fernkämpfer durch die Lücke überraschen"]
const MATERIAL := [0, 4, 2, 3, 5, 0, 1]

var blocks: Array[Rect2] = []
var title: String
var pattern: int
var style: int
var anchor := Vector2.ZERO


func _init(road) -> void:
	var number: int = road.number
	var biome := ["fen", "frost", "grove", "mill"].find(road.region)
	style = 7 + floori((number - 1) / 4.0) if number else (3 + biome if biome >= 0 else road.depth)
	pattern = posmod(number - 1 + style, FORMS.size()) if number else MATERIAL[style]
	title = Book.FLOORS[number - 1][2] if number else SITES[style]
	for i in 6:
		var shape: int = pattern if i == 0 else posmod(pattern + i + style, FORMS.size())
		for row in FORMS[shape]:
			var offset := Vector2(row[0], row[1])
			var extent := Vector2(row[2], row[3])
			var center: Vector2 = road.centers[i] + offset
			if biome >= 0:
				extent = extent.min(Vector2(10, 10))
			var block := Rect2(center - extent * 0.5, extent)
			if _reserved(block.grow(1.0)):
				continue
			blocks.append(block)
	anchor = blocks.front().get_center()


func _reserved(area: Rect2) -> bool:
	for p in [Vector2(-36, -15), Vector2(36, -15), Vector2(-36, 15), Vector2(36, 15)]:
		if area.has_point(p):
			return true
	for strip in [Rect2(-47, -12, 13, 4), Rect2(-41, 6, 11, 6), Rect2(32, 8, 14, 4), Rect2(8, 40, 20, 4)]:
		if area.intersects(strip):
			return true
	# Freier Streifen für die beiden Aufgänge am nördlichen Rand.
	return area.position.y < -39 or area.position.x < -62 or area.end.x > 62
