extends RefCounted

const Room = preload("res://game/room.gd")
const Hall = preload("res://game/hall.gd")
const IDS := ["AE", "AH", "AT", "AK", "BE", "BH", "BT", "BK", "CE", "CH", "CT", "CK"]
const LAST := 10
const FLOORS := 4
# Koordinaten xy in der Reihenfolge IDS, dann der Index der durchgehenden
# Seitenkammer. Benachbarte Felder ohne gezeichnete Tür bleiben getrennt.
const MAPS := [
	["03 13 14 04 24 23 22 33 12 11 10 21", 3],  # 01 · Kellerstiege
	["02 12 11 22 10 20 30 21 31 32 42 41", 11],  # 02 · Die schiefe Gasse
	["00 10 20 11 21 22 32 31 42 41 40 51", 7],  # 03 · Häuser ohne Boden
	["03 13 23 14 33 32 22 31 21 20 10 11", 11],  # 04 · Die Tür ohne Schlüssel
	["01 11 10 12 20 30 31 21 41 42 43 32", 7],  # 05 · Die Garbenrinne
	["01 11 10 00 20 21 22 31 23 24 34 14", 3],  # 06 · Mäusegänge
	["00 10 20 11 30 31 32 41 22 23 13 12", 11],  # 07 · Der blinde Aufzug
	["03 13 23 12 22 21 31 32 41 51 52 50", 7],  # 08 · Die letzte Metze
	["00 10 20 11 21 22 23 32 33 43 44 34", 11],  # 09 · Der zerlegte Stall
	["03 13 23 12 33 43 42 32 41 31 21 30", 7],  # 10 · Die Vogelprobe
	["02 12 11 01 21 31 32 30 33 43 53 42", 3],  # 11 · Verlorene Form
	["03 13 14 12 24 23 33 34 32 31 30 41", 7],  # 12 · Der leere Antrieb
	["03 13 12 02 22 21 31 20 41 42 32 52", 3],  # 13 · Das Bärensiegel
	["01 11 10 12 20 30 31 21 41 51 52 50", 7],  # 14 · Die stehenden Hämmer
	["03 13 12 14 22 21 31 20 41 51 50 40", 11],  # 15 · Die Hörwand
	["02 12 13 03 23 22 32 21 42 41 51 40", 3],  # 16 · Die Messe unter Tage
	["00 10 20 11 21 31 32 22 33 43 53 44", 7],  # 17 · Die kurzen Stufen
	["00 10 11 20 21 31 30 32 40 50 51 41", 11],  # 18 · Das umgestürzte Lager
	["03 13 12 02 22 23 33 24 32 31 30 41", 3],  # 19 · Die hohle Straße
	["03 13 12 23 02 01 11 00 21 20 30 31", 11],  # 20 · Die beiden Hände
	["01 11 12 10 22 21 31 20 41 40 50 51", 11],  # 21 · Der Kiel im Fels
	["01 11 10 12 20 21 31 30 41 42 32 52", 7],  # 22 · Zwanzig an Backbord
	["04 14 13 03 12 22 32 23 42 41 40 51", 3],  # 23 · Zwanzig an Steuerbord
	["04 14 13 03 12 11 21 10 31 32 33 22", 3],  # 24 · Das Ruderhaus
	["01 11 12 02 22 32 31 42 30 40 50 41", 3],  # 25 · Die Lochmünze
	["03 13 12 14 22 32 31 42 41 51 50 40", 11],  # 26 · Die Rückseite
	["04 14 24 13 23 33 32 22 31 21 11 20", 7],  # 27 · Der Preis einer Bank
	["10 20 21 30 11 12 22 02 23 24 34 33", 11],  # 28 · Der letzte Abdruck
	["01 11 12 10 22 32 31 21 30 40 50 41", 7],  # 29 · Die erste Bank
	["02 12 13 03 23 33 32 43 22 21 20 11", 3],  # 30 · Die Schuhe des Priesters
	["01 11 10 21 20 30 31 40 32 33 43 42", 11],  # 31 · Die geliehene Hand
	["02 12 13 11 23 33 32 22 31 30 20 40", 7],  # 32 · Die Tür zur See
	["00 10 20 11 21 31 41 30 42 43 33 32", 11],  # 33 · Die roten Bojen
	["00 10 11 20 21 22 32 31 33 34 44 24", 7],  # 34 · Maras Bierfleck
	["02 12 11 01 21 22 32 23 31 41 42 40", 3],  # 35 · Die einseitige Tür
	["00 10 11 20 21 31 32 22 42 43 53 33", 7],  # 36 · Die zwei Ellen
	["00 10 11 01 21 31 32 30 33 43 53 44", 3],  # 37 · Die abgezogene Welle
	["01 11 10 12 20 21 31 30 32 42 41 52", 7],  # 38 · Vier freie Plätze
	["00 10 20 11 30 31 32 21 33 23 24 34", 11],  # 39 · Das Lager der alten See
	["00 10 11 01 21 31 41 32 42 43 33 53", 3],  # 40 · Die letzte Speiche
]

var cells: Array[Vector2i] = []
var bypass: int
var fallback: bool
var _links: Array[Vector2i] = []
var _variant: int


func _init(value: int, number: int, force_fallback := false) -> void:
	_variant = (value + number) % 3
	var plan: Array = MAPS[number - 1]
	bypass = plan[1]
	for section in [0, 4, 8]:
		_connect(section, section + 1)
		_connect(section + 1, section + 2)
		if section + 3 == bypass:
			_connect(section, bypass)
			_connect(bypass, section + 2)
		else:
			_connect(section + 1, section + 3)
		if section != 8:
			_connect(section + 2, section + 4)
	for pair in plan[0].split(" "):
		var cell := Vector2i(int(pair[0]), int(pair[1]))
		if (value - 1873) & 4:
			cell.x = -cell.x
		for i in posmod(value - 1873, 4):
			cell = Vector2i(-cell.y, cell.x)
		cells.append(cell)
	fallback = force_fallback or not _valid()
	if fallback:
		# Bei einer fehlerhaften Einbettung bleibt der Türgraph erhalten.
		cells.clear()
		var base := Vector2i.ZERO
		for section in [0, 4, 8]:
			var turn: bool = section + 3 == bypass
			cells.append_array([base, base + Vector2i.RIGHT,
				base + Vector2i(1, 1) if turn else base + Vector2i(2, 0),
				base + Vector2i.DOWN if turn else base + Vector2i(1, -1)])
			base = cells[section + 2] + Vector2i.RIGHT


func _connect(a: int, b: int) -> void:
	_links.append(Vector2i(a, b))


func _valid() -> bool:
	if cells.size() != IDS.size():
		return false
	for cell in cells:
		if cells.count(cell) != 1:
			return false
	for edge in _links:
		if (cells[edge.x] - cells[edge.y]).length_squared() != 1:
			return false
	return true


func neighbors(index: int) -> Array[int]:
	var result: Array[int] = []
	for link in _links:
		if index == link.x:
			result.append(link.y)
		elif index == link.y:
			result.append(link.x)
	return result


func guarded(index: int) -> bool:
	return index % 2 == 0


func stairs(index: int) -> Vector2:
	if index == 0:
		return Vector2(-8, 5.5)
	return Vector2(8, -8.5) if index == LAST else Vector2.INF


func room(index: int) -> Room:
	const Dungeon = preload("res://game/dungeon.gd")
	var doors: Array[Vector2i] = []
	for other in neighbors(index):
		doors.append(cells[other] - cells[index])
	var shape := index % 4
	var layout := 1 + (_variant + index) % 3
	var hall := Hall.new(Dungeon.SIZES[shape], stairs(index), layout, false)
	hall.extend_aisles(Dungeon.LARGE_SIZES[shape])
	# Der Mittelraum gehört den Geräten und dem Ausweichweg der Endkämpfe.
	return Room.new(layout, doors, 0, hall, true)
