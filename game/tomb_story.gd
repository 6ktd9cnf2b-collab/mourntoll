extends RefCounted

const RILL := "rill"
const NICHE := "niche"
const IDS := [RILL, NICHE]
const SOURCE := Vector2(-4.6, -1.1)
const WEDGE := Vector2(-3.2, -1.1)
const BASIN := Vector2(4.4, -1.1)
const NEAR := Vector2(0, -1.1)
const FAR := Vector2(0, -5.3)
const TABLET := Vector2(-4.6, -5.3)

var id: String
# Bit 0 steht für den Keil oder den ersten Spiegel, Bit 1 für den zweiten.
var progress := 0


func _init(value: int) -> void:
	id = IDS[value % IDS.size()]


func controls() -> Array[Vector2]:
	if id == RILL:
		return [WEDGE]
	return [NEAR, FAR]


func nearest(point: Vector2) -> Vector2:
	if id == RILL:
		return WEDGE
	return NEAR if NEAR.distance_squared_to(point) <= FAR.distance_squared_to(point) else FAR


func approach(point: Vector2) -> Vector2:
	if point == FAR:
		return FAR + Vector2(1.2, 0.6)
	return point + Vector2.DOWN * 1.35


func max_progress() -> int:
	return 1 if id == RILL else 3


func solved() -> bool:
	return progress == max_progress()


func use(point: Vector2) -> bool:
	var index := controls().find(point)
	if index < 0 or solved():
		return false
	progress ^= 1 << index
	return true


func mirror_angle(index: int) -> float:
	var aligned := (progress & (1 << index)) != 0
	return PI / 4 if aligned == (index == 0) else -PI / 4


func rays() -> PackedVector2Array:
	var path := PackedVector2Array([SOURCE, NEAR])
	var direction := Vector2.RIGHT
	for index in 2:
		var normal := Vector2.from_angle(-mirror_angle(index)).orthogonal()
		direction = direction.bounce(normal).round()
		if index == 0:
			if direction != Vector2.UP:
				path.append(NEAR + direction * 2.15)
				break
			path.append(FAR)
		else:
			path.append(FAR + direction * FAR.distance_to(TABLET))
	return path


func blocks() -> Array[Rect2]:
	var result: Array[Rect2] = [Rect2(SOURCE - Vector2.ONE * 0.5, Vector2.ONE)]
	if id == RILL:
		result.append(Rect2(WEDGE - Vector2(0.15, 0.4), Vector2(0.3, 0.8)))
		result.append(Rect2(BASIN - Vector2.ONE * 0.84, Vector2.ONE * 1.68))
	else:
		for mirror in controls():
			result.append(Rect2(mirror - Vector2.ONE * 0.48, Vector2.ONE * 0.96))
		result.append(Rect2(TABLET - Vector2.ONE * 0.9, Vector2.ONE * 1.8))
	return result


func reserved(point: Vector2) -> bool:
	# Scherben, Fässer und abgelegte Funde lassen Rinne und Strahlengänge frei.
	if absf(point.y - SOURCE.y) < 1.2 and absf(point.x) < 5.8:
		return true
	return id == NICHE and (absf(point.y - FAR.y) < 1.25 and absf(point.x) < 6.0
		or absf(point.x) < 1.15 and point.y > FAR.y and point.y < 1.2)
