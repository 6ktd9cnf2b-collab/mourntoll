extends RefCounted

# Die Texte bleiben unabhängig von Inventar, Beute und der Namenstafel.
const TITLES := [
	"Die zwölf Schwellen",
]
const CHAPTERS := [
	{
		"boss": "Der Pfahlzieher",
		"intro": "»Elf«, sagte der Fährmannssohn. Jara zählte die Schlüssel auf dem Brett noch einmal. "
			+ "»Das zwölfte Haus hat einen Riegel von innen.«\n"
			+ "Lege unter den Häusern am Ostufer einen trockenen Weg für den Hausrat frei.",
		"home": "Zwölf trockene Striche stehen auf Jaras Brett. Beim zwölften hängt der Holzriegel. "
			+ "Unter einer verschlossenen Tür im Osten treibt frisches Winterkorn hindurch. "
			+ "Jara reibt ein Korn auf dem Brett auf. »Das kommt von drüben.« Sie markiert den Durchlass nach Westen.",
	},
]
# Jeweils Name, Abschnitt A/B/C, Nebenraum, dessen Vorrat.
const FLOORS := [
	["Kellerstiege", "Fährstufe", "Waschkeller", "Riegelgang", 3, ""],
	["Die schiefe Gasse", "Zuberhof", "Querbalken", "Laubengang", 11, ""],
	["Häuser ohne Boden", "Kohlenstiege", "Bettstatt", "Pfahlrost", 7, "tonic"],
	["Die Tür ohne Schlüssel", "Salzkeller", "Hakenboden", "Zwölftes Haus", 11, ""],
]


static func title(level: int) -> String:
	return TITLES[level - 1]


static func intro(level: int) -> String:
	return CHAPTERS[level - 1].intro


static func home(level: int) -> String:
	return CHAPTERS[level - 1].home


static func boss(level: int) -> String:
	return CHAPTERS[level - 1].boss


static func floor_name(floor_no: int) -> String:
	return FLOORS[floor_no - 1][0]


static func place(floor_no: int, room: int) -> String:
	return FLOORS[floor_no - 1][1 + (room >> 2)]


static func side_room(floor_no: int) -> int:
	return FLOORS[floor_no - 1][4]


static func supply(floor_no: int) -> String:
	return FLOORS[floor_no - 1][5]


# Die Werkstücke stehen im Blickfeld von links nach rechts. Die Reihenfolge
# des Handwerks kann davon abweichen. Fehlgriffe sind immer wiederholbar.
class Task:
	var hint: String
	var tools: Array
	var order: Array
	var success: String
	var retry: String

	func _init(clue: String, objects: Array, result: String, sequence := [],
			miss := "Noch nicht. Prüfe die Reihenfolge.") -> void:
		hint = clue
		tools = objects
		success = result
		order = range(tools.size()) if sequence.is_empty() else sequence
		retry = miss


static func _aside(kind: String, label: String, result: String) -> Task:
	return Task.new(label, [[kind, label]], result)


# Drei Torhallen und eine freiwillige Seitenkammer je Ebene.
static func tasks(floor_no: int) -> Array[Task]:
	match floor_no:
		1:
			var doors: Array[Task] = []
			for i in 3:
				doors.append(Task.new("Trockene Seite · " + ["eine Kerbe", "zwei Kerben", "drei Kerben"][i],
					[["key", "I"], ["key", "II"], ["key", "III"]],
					"Kellertür %d steht offen." % (i + 1), [i],
					"Der Schlüssel klemmt. Er lässt sich sofort wieder abziehen."))
			doors.append(_aside("basket", "Keil nehmen", "Ein trockener Keil hält die Seitentür zur Fährstufe frei."))
			return doors
		2:
			var piers: Array[Task] = []
			for i in 3:
				piers.append(Task.new("Schwelle %d · erst den Steg verschieben" % (4 + i),
					[["raft", "Steg"], ["bolt", "Klinke"]], "Der Steg hält auch auf dem Rückweg.",
					[0, 1], "Zwischen Steg und Schwelle läuft noch Wasser."))
			piers.append(_aside("tub", "Seilzug", "Der Zuber dreht sich in die zweite Schussbahn."))
			return piers
		3:
			var ladders: Array[Task] = []
			for i in 3:
				ladders.append(Task.new("Leiter zum Haus %d senken" % (7 + i),
					[["ladder", "Leiter"]], "Die Sprossen liegen quer über dem Rost. Der Rückweg ist kürzer."))
			ladders.append(_aside("basket", "Schlafstelle", "Kohlenstaub am Kissen des Fährknechts. Daneben ein Heiltrank."))
			return ladders
		4:
			return [
				Task.new("Zehnten Riegel lösen", [["bolt", "X"]], "Die zehnte Tür gibt nach."),
				Task.new("Elften Riegel lösen", [["bolt", "XI"]], "Elf Schwellen sind frei. Die letzte hat keinen Schlüssel."),
				Task.new("Innenriegel öffnen, dann die Planke legen", [["bolt", "XII"], ["raft", "Planke"]],
					"Zwölf Häuser. Die letzte Bohle trägt.", [0, 1], "Erst von innen entriegeln."),
				_aside("drawing", "Zeichnung", "Ein Tisch mit einem Schlüsselloch in der Platte."),
			]
	return []
