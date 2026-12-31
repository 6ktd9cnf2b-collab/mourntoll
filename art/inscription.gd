extends RefCounted

# Dieselben Kerben stehen auf den Fundstücken und auf der Namenstafel.
const CAPTIONS := {
	"candle": {"mark": "Kerze", "person": "Mara", "line": "„Mara hält das Licht, bis der Letzte heraufkommt.“"},
	"ladle": {"mark": "Kelle", "person": "Veit", "line": "In Veits Kelle liegt ein Splitter der Glocke."},
	"tongs": {"mark": "Zange", "person": "Ilse", "line": "„Ilse, hol die Zange! Das Joch gibt nach.“"},
	"chain": {"mark": "Kette", "person": "Jon", "line": "Jons Kette endet unter dem verschütteten Stollen."},
}
const CUTS := {
	"candle": [Vector2(-2, 4), Vector2(-2, -1), Vector2(2, -1), Vector2(2, 4), Vector2(-2, 4),
		Vector2(0, 4), Vector2(0, -1), Vector2(-1, -2), Vector2(0, -4), Vector2(1, -2), Vector2(0, -1)],
	"ladle": [Vector2(4, -4), Vector2(1, 0), Vector2(-4, 0), Vector2(-3, 3), Vector2(0, 3), Vector2(1, 0)],
	"tongs": [Vector2(-3, -4), Vector2(-3, -2), Vector2(3, 4), Vector2(0, 1),
		Vector2(-3, 4), Vector2(3, -2), Vector2(3, -4)],
	"chain": [Vector2(0, -4), Vector2(-2, -2), Vector2(0, 1), Vector2(2, -2), Vector2(0, -4),
		Vector2(-2, -2), Vector2(0, 1), Vector2(0, -1), Vector2(-2, 2), Vector2(0, 4),
		Vector2(2, 2), Vector2(0, -1)],
}


static func nameplate(id: String) -> String:
	var clue: Dictionary = CAPTIONS[id]
	return "%s · %s" % [clue.person, clue.mark]


static func build(crypt, id: String, point: Vector2) -> void:
	var pivot := Vector3(point.x, 0.34, point.y)
	const Models = preload("res://art/models.gd")
	const KIT = preload("res://art/riddles.glb")
	var plinth := Models.place(crypt, KIT, "Plinth", pivot - Vector3.UP * 0.23, Basis(Vector3.UP, PI / 4))
	plinth.name = "Inscription"
	Models.place(plinth, KIT, id.capitalize(), Vector3.UP * 0.23, Basis(Vector3.RIGHT, -0.75))
