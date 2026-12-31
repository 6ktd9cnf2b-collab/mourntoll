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
	var frame := Basis(Vector3.UP, PI / 4) * Basis(Vector3.RIGHT, -0.75)
	crypt._box(pivot - Vector3.UP * 0.23, Vector3(0.82, 0.23, 0.65), crypt.IRON, PI / 4)
	crypt._stone(pivot, Vector3(0.84, 0.85, 0.1), crypt.COPPER, frame)
	crypt._stone(pivot + frame.z * 0.05, Vector3(0.73, 0.74, 0.05), crypt.IRON, frame)
	var cuts: Array = CUTS[id]
	for i in range(1, cuts.size()):
		var line: Vector2 = cuts[i] - cuts[i - 1]
		var mid: Vector2 = (cuts[i] + cuts[i - 1]) * 0.5
		var origin := pivot + frame * Vector3(mid.x * 0.072, -mid.y * 0.072, 0.089)
		crypt._stone(origin, Vector3(line.length() * 0.072 + 0.04, 0.06, 0.034),
			Color("ffe2a0"), frame * Basis(Vector3.BACK, -line.angle()))
	crypt._batch().name = "Inscription"
