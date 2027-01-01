extends RefCounted

const Book = preload("res://game/shaft_book.gd")
const Task = Book.Task
const HALLS := [2, 6, 10]
const RIGHT := Vector2(0.707107, -0.707107)
const SIDE := 3
const CYCLE := 3.2

var level: int
var contracts := 0
var _cooldown := 0.0
var _beat := 0.0
var _tasks: Array[Task] = []
# Vier Bitmasken pro Ebene. Jedes Werkstück kann nur einmal einrasten.
var _used: Array[int] = []


func _init(chapter: int) -> void:
	level = chapter
	for floor_no in range(level * 4 - 3, level * 4 + 1):
		_tasks.append_array(Book.tasks(floor_no))
	_used.resize(_tasks.size())
	_used.fill(0)


func _index(floor_no: int, room: int) -> int:
	if floor_no <= (level - 1) * 4 or floor_no > level * 4:
		return -1
	var start := ((floor_no - 1) % 4) * 4
	if room == Book.side_room(floor_no):
		return start + SIDE
	if room in HALLS:
		return start + (room >> 2)
	return -1


static func _next(task: Task, mask: int) -> int:
	var slots := task.choices[mask]
	return -1 if slots.is_empty() else slots[0]


func next_slot(floor_no: int, room: int) -> int:
	var i := _index(floor_no, room)
	if i < 0 or i % 4 == SIDE:
		return -1
	return _next(_tasks[i], _used[i])


func complete(floor_no: int) -> bool:
	if _index(floor_no, 2) < 0:
		return false
	for room: int in HALLS:
		if next_slot(floor_no, room) >= 0:
			return false
	return true


func allows(floor_no: int, room: int, target: int) -> bool:
	if (room == 2 and target == 4) or (room == 6 and target == 8):
		return next_slot(floor_no, room) < 0
	return true


func side_used(floor_no: int) -> bool:
	var start := _index(floor_no, 2)
	return start >= 0 and _used[start + SIDE] != 0


func shortcut(floor_no: int, room: int) -> int:
	if _index(floor_no, room) < 0:
		return -1
	if floor_no == 3 and room in HALLS and next_slot(floor_no, room) < 0:
		return room - 2
	if room == Book.side_room(floor_no) and side_used(floor_no):
		match floor_no:
			1, 5, 35: return 0
			22: return 4
	return -1


func objective(floor_no: int, room: int) -> String:
	var i := _index(floor_no, room)
	if i < 0:
		return ""
	var slot := _next(_tasks[i], _used[i])
	if slot < 0:
		return ""
	if _tasks[i].tools[slot][0] == "hammer":
		return "Kopf oben · " + _tasks[i].tools[slot][1] if hammer_ready(slot) else "Warte, bis die Kerbe oben steht"
	if room == 2 and floor_no == 11:
		return "Präge die geborgene Gussform" if contracts & 1 else "Präge Hinriks Lehmkopie"
	if room == 2 and floor_no == 12:
		return "Stütze der Torwache einsetzen" if contracts & 2 else "Stütze nach Hinriks Maß einpassen"
	if floor_no == 39 and room == 6 and _cooldown > 0.0:
		return "Die Schale schwingt noch · %.1f s" % _cooldown
	if floor_no == 11 and room == 10 and _cooldown > 0.0:
		return "Kühlung läuft · %.1f s" % _cooldown
	if floor_no == 35 and room == 10:
		if _used[i] in [1, 13]:
			return "Flut · die See darf nicht ins Land"
		if _used[i] in [4, 7]:
			return "Ebbe · das Wasser soll zur Bucht"
	if floor_no == 7 and room == 10:
		if _used[i] in [1, 13]:
			return "Saat · Haken mit der Ähre"
		if _used[i] in [4, 7]:
			return "Bruch · Haken mit dem Mühlstein"
	if _used[i]:
		return "Jetzt · " + _tasks[i].tools[slot][1]
	return _tasks[i].hint


func controls(floor_no: int, room: int) -> Array[Dictionary]:
	var i := _index(floor_no, room)
	var result: Array[Dictionary] = []
	if i < 0:
		return result
	var tools := _tasks[i].tools
	var open := _next(_tasks[i], _used[i]) >= 0
	for slot in tools.size():
		var offset := 2.8 * (slot - (tools.size() - 1) * 0.5)
		var used := (_used[i] & (1 << slot)) != 0
		result.append({"kind": tools[slot][0], "label": tools[slot][1], "point": RIGHT * offset,
			"active": open and not used, "used": used,
			"mark": tools[slot][2] if tools[slot].size() == 3 else 0})
	return result


func use(floor_no: int, room: int, slot: int) -> String:
	var i := _index(floor_no, room)
	if i < 0 or slot < 0 or slot >= _tasks[i].tools.size():
		return ""
	var task := _tasks[i]
	var next := _next(task, _used[i])
	if next < 0 or _used[i] & (1 << slot):
		return ""
	if _cooldown > 0.0 and ((floor_no == 11 and room == 10) or (floor_no == 39 and room == 6)):
		return objective(floor_no, room)
	if task.tools[slot][0] == "hammer" and not hammer_ready(slot):
		return "Der Hammer läuft noch einmal. Keil setzen, wenn die Kerbe oben steht."
	if floor_no == 19 and room in HALLS and slot == 3:
		if _used[i] == 0:
			return "Setze zuerst einen Radkeil."
		if not task.choices.has(_used[i] | (1 << slot)):
			_used[i] = 0
			return task.retry
	if slot not in task.choices[_used[i]]:
		if floor_no == 19:
			return "Lass den Karren über die markierte Spur rollen."
		if floor_no == 11 and room == 6:
			_used[i] = 0
		if floor_no in [7, 35] and room == 10:
			# Erhalte die abgeschlossene Fahrt oder Wasserprobe.
			# Jeder Arbeitsschritt belegt zwei aufeinanderfolgende Bits.
			_used[i] &= (0b0011 if _used[i] & 0b0010 else 0) | (0b1100 if _used[i] & 0b1000 else 0)
		return task.retry
	_used[i] |= 1 << slot
	if floor_no == 18 and room == 10 and slot == 1 and side_used(18):
		_used[i] |= 1
	if floor_no == 11 and room == 10 and slot == 0:
		_cooldown = 0.45 if side_used(floor_no) else 1.8
	if floor_no == 39 and room == 6 and slot == 0:
		_cooldown = 1.8
	if _next(task, _used[i]) < 0:
		return task.success
	return objective(floor_no, room)


func sluice_closed() -> bool:
	# Bei Flut schließt das Siel. Nach beiden Proben hält es den Rückstrom ab.
	return level == 9 and _used[_index(35, 10)] in [3, 15]


func thresholds() -> int:
	if level != 1:
		return 0
	var count := 0
	for floor_no in range(1, 5):
		for room: int in HALLS:
			# Beim zwölften Haus zählt der Riegel schon vor der Planke.
			if floor_no == 4 and room == 10:
				count += _used[_index(floor_no, room)] & 1
			elif next_slot(floor_no, room) < 0:
				count += 1
	return count


func hammer_lift(slot: int) -> float:
	var phase := fposmod(_beat + 0.6 * slot, CYCLE)
	return smoothstep(0.0, 0.7, phase) * (1.0 - smoothstep(2.35, 2.7, phase))


func hammer_ready(slot: int) -> bool:
	return hammer_lift(slot) >= 0.98


func seats(floor_no: int, room: int) -> Array[int]:
	var result: Array[int] = []
	var index := _index(floor_no, room)
	if index >= 0:
		for tool in _tasks[index].tools:
			if tool[0] == "bench":
				result.append_array(range(tool[2], tool[2] + 5))
	return result


func tied() -> int:
	var count := 0
	if level == 6:
		for floor_no in [22, 23]:
			for room in HALLS:
				for tool in controls(floor_no, room):
					if tool.kind == "bench" and tool.used:
						count += 5
	return count


func released() -> int:
	var count := 0
	if level == 8:
		for floor_no in range(29, 33):
			for tool in controls(floor_no, 10):
				if tool.kind == "oars" and tool.used:
					count += 5
	return count


func handed_over() -> bool:
	return level == 10 and next_slot(40, 10) < 0


func waiting() -> float:
	if level == 4 and not (hammer_ready(0) and hammer_ready(1)):
		return fposmod(1.2 - _beat, CYCLE)
	return _cooldown


func advance(delta: float) -> void:
	_cooldown = move_toward(_cooldown, 0.0, delta)
	if level == 4:
		_beat = fposmod(_beat + delta, CYCLE)


func save() -> Array:
	var result := _used.duplicate()
	if level in [3, 10]:
		result.append(roundi(_cooldown * 1000))
	elif level == 4:
		result.append(roundi(_beat * 1000) % roundi(CYCLE * 1000))
	return result


func restore(data: Variant) -> bool:
	if not data is Array or data.size() != _tasks.size() + int(level in [3, 4, 10]):
		return false
	var read: Array[int] = []
	for i in _tasks.size():
		var value: Variant = data[i]
		if not (value is int or value is float) or not is_finite(value):
			return false
		if value < 0 or value >= 1 << _tasks[i].tools.size() or int(value) != value:
			return false
		if not _tasks[i].choices.has(int(value)):
			return false
		read.append(int(value))
	if level in [3, 4, 10]:
		var ms: Variant = data.back()
		var limit := roundi(CYCLE * 1000) - 1 if level == 4 else 1800
		if not (ms is int or ms is float) or not is_finite(ms) or ms < 0 or ms > limit or int(ms) != ms:
			return false
		if level in [3, 10]:
			var active := _index(11, 10) if level == 3 else _index(39, 6)
			if ms > 0 and read[active] != 1:
				return false
			_cooldown = float(ms) / 1000.0
		else:
			_beat = float(ms) / 1000.0
	_used = read
	return true


func valid_visits(floor_no: int, cleared: Array[int]) -> bool:
	var start := _index(floor_no, 2)
	if start < 0:
		return false
	for section in 3:
		if _used[start + section] and HALLS[section] not in cleared:
			return false
		if section < 2 and _next(_tasks[start + section], _used[start + section]) >= 0:
			for room in cleared:
				if room >= (section + 1) * 4:
					return false
	return not side_used(floor_no) or Book.side_room(floor_no) in cleared
