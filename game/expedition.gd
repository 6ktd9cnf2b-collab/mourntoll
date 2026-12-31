extends RefCounted

const FEN := "fen"
const FROST := "frost"
const GROVE := "grove"
const IDS := [FEN, FROST, GROVE]

# Reihenfolge wie in Dungeon. Rechtecke mit ganzzahligen Kanten beschreiben
# Wasser und Klüfte sowohl für die Bodenplatten als auch für die Wegsuche.
const SIZES := {
	FEN: [Vector2(26, 22), Vector2(30, 20), Vector2(26, 26), Vector2(18, 18)],
	FROST: [Vector2(24, 26), Vector2(22, 30), Vector2(30, 26), Vector2(20, 16)],
	GROVE: [Vector2(28, 24), Vector2(26, 26), Vector2(28, 28), Vector2(22, 22)],
}
const GAPS := {
	FEN: [
		[Rect2(-3, -8, 3, 4), Rect2(-1, -2, 2, 3), Rect2(1, 3, 3, 6), Rect2(6, -6, 4, 3)],
		[Rect2(-12, -5, 9, 3), Rect2(-12, 2, 9, 3), Rect2(3, -5, 9, 3), Rect2(3, 2, 9, 3)],
		[Rect2(-10, -9, 6, 5), Rect2(-10, 4, 6, 5), Rect2(4, 4, 6, 5), Rect2(-2, -2, 4, 4)],
		[Rect2(-7, -6, 4, 3), Rect2(3, -6, 4, 3), Rect2(-4, 4, 8, 2)],
	],
	FROST: [
		[Rect2(-9, -6, 6, 2), Rect2(-2, -2, 6, 2), Rect2(0, 3, 9, 2), Rect2(5, -9, 2, 5)],
		[Rect2(-7, -12, 2, 9), Rect2(-7, 3, 2, 9), Rect2(5, -12, 2, 9),
			Rect2(5, 3, 2, 9), Rect2(-1, -6, 2, 12)],
		[Rect2(-11, -7, 2, 5), Rect2(-11, 2, 2, 5), Rect2(-6, -8, 2, 13),
			Rect2(4, -4, 2, 13), Rect2(9, -2, 3, 2), Rect2(-2, 7, 4, 2)],
		[Rect2(-6, -6, 2, 9), Rect2(-2, -4, 8, 2), Rect2(4, 0, 2, 6)],
	],
	GROVE: [
		[Rect2(-11, -7, 7, 3), Rect2(-7, -4, 3, 3), Rect2(4, -7, 3, 6),
			Rect2(4, 1, 7, 4), Rect2(-2, 6, 4, 3)],
		[Rect2(-9, -9, 7, 3), Rect2(6, -9, 3, 7), Rect2(2, 6, 7, 3),
			Rect2(-9, 2, 3, 7), Rect2(-2, -2, 4, 4)],
		[Rect2(-10, -10, 5, 5), Rect2(-11, 5, 4, 6), Rect2(5, 5, 5, 5),
			Rect2(-2, -10, 4, 2), Rect2(-2, 8, 4, 2), Rect2(8, -2, 2, 4)],
		[Rect2(-8, -7, 5, 3), Rect2(3, -7, 5, 3), Rect2(-8, 4, 5, 3), Rect2(3, 4, 5, 3)],
	],
}
const PILLARS := {
	FEN: [
		[Vector2(-6, -2), Vector2(4, -3), Vector2(8, 4), Vector2(-7, -7)],
		[Vector2(-8, -7), Vector2(8, 7), Vector2(-8, 7), Vector2(8, -7)],
		[Vector2(-6, 1), Vector2(6, -1), Vector2(1, -7), Vector2(-1, 7)],
		[Vector2(-4, 2), Vector2(4, 2)],
	],
	FROST: [
		[Vector2(-6, -1), Vector2(2, -6), Vector2(6, 1), Vector2(-1, 7)],
		[Vector2(-3, -6), Vector2(-3, 6), Vector2(3, -6), Vector2(3, 6)],
		[Vector2(-1, -4), Vector2(1, 4), Vector2(9, 4), Vector2(-9, -9)],
		[Vector2(-2, 4), Vector2(2.6, 1)],
	],
	GROVE: [
		[Vector2(1, 4), Vector2(-1, -6), Vector2(-10, -1), Vector2(9, -5)],
		[Vector2(-4, 4), Vector2(4, 4), Vector2(4, -4), Vector2(-4, -4)],
		[Vector2(-4, 4), Vector2(4, 4), Vector2(4, -4), Vector2(-4, -4)],
		[Vector2(-5, 0), Vector2(5, 0), Vector2(-2, -3), Vector2(2, 3)],
	],
}


static func gaps(region: String, index: int, mirror: bool) -> Array[Rect2]:
	var cuts: Array[Rect2] = []
	for gap: Rect2 in GAPS[region][index]:
		if mirror:
			gap.position.x = -gap.end.x
		cuts.append(gap)
	return cuts


static func pillars(region: String, index: int, mirror: bool) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point: Vector2 in PILLARS[region][index]:
		result.append(Vector2(-point.x, point.y) if mirror else point)
	return result
