extends RefCounted

# Die Texte bleiben unabhängig von Inventar, Beute und der Namenstafel.
const TITLES := [
	"Die zwölf Schwellen",
	"Das Winterkorn",
	"Ilses Vogel",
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
	{
		"boss": "Der Zehntner",
		"intro": "»Zum Mahlen reicht es«, sagte der Fährmannssohn. Enna schob ihm die Körner in die Brusttasche. "
			+ "»Die hier mahlen wir im nächsten Herbst.«\nTrenne Saat- und Mahlkorn in den Speichern im "
			+ "Westen. Für die Verteilung bleibt dir genug Zeit.",
		"home": "Die Säcke mit dem Ährenzeichen stehen nun trocken unterm Dach der Mühle. Enna setzt sich auf "
			+ "den ersten, bis die Verteilung vorbei ist. Raban findet im Sieb einen Zahn aus Bronze. Neben "
			+ "Ilses Vogel stehen zwei Körnerpunkte, die genau auf Hinriks Zeichnung passen.",
	},
	{
		"boss": "Der Former",
		"intro": "»Mit dem hat sie nie gewogen«, sagte Raban. »Jedenfalls kein Mehl.«\nMit Ilses Vogel findest du "
			+ "das Maß der Zähne. Gieß einen davon für den zweiten Schacht und setze die Welle zur Probe in "
			+ "Gang.",
		"home": "Ein sauberer Zahn hängt in Rabans Werkstatt neben dem Vogel. Beim Probelauf schlägt es dreimal "
			+ "hinter der Wand. Raban zieht den Treibriemen ab. Es schlägt wieder. Ein Grubengnom schiebt ein "
			+ "Täfelchen mit dem Siegel eines Bären durch den Spalt.",
	},
]
# Jeweils Name, Abschnitt A/B/C, Nebenraum, dessen Vorrat.
const FLOORS := [
	["Kellerstiege", "Fährstufe", "Waschkeller", "Riegelgang", 3, ""],
	["Die schiefe Gasse", "Zuberhof", "Querbalken", "Laubengang", 11, ""],
	["Häuser ohne Boden", "Kohlenstiege", "Bettstatt", "Pfahlrost", 7, "tonic"],
	["Die Tür ohne Schlüssel", "Salzkeller", "Hakenboden", "Zwölftes Haus", 11, ""],
	["Die Garbenrinne", "Sieltor", "Dreschplatz", "Kornrutsche", 7, ""],
	["Mäusegänge", "Wurzeltreppe", "Siebhaus", "Sackboden", 3, "elixir"],
	["Der blinde Aufzug", "Schüttboden", "Kettenrad", "Korbschacht", 11, ""],
	["Die letzte Metze", "Kleiengang", "Abgabenbank", "Große Waage", 7, ""],
	["Der zerlegte Stall", "Balkensturz", "Zapfenlager", "Holzmarkt", 11, ""],
	["Die Vogelprobe", "Kohlenkorb", "Messbank", "Zahnlade", 7, ""],
	["Verlorene Form", "Lehmgrube", "Darrkammer", "Kühlgang", 3, ""],
	["Der leere Antrieb", "Riemengang", "Gussbett", "Unteres Lager", 7, ""],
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
	var choices: Dictionary[int, Array] = {}
	var success: String
	var retry: String

	func _init(clue: String, objects: Array, result: String, sequence := [],
			miss := "Noch nicht. Prüfe die Reihenfolge.") -> void:
		hint = clue
		tools = objects
		success = result
		retry = miss
		also(range(tools.size()) if sequence.is_empty() else sequence)

	# Jede erlaubte Reihenfolge liefert zugleich die gültigen Speicherstände.
	func also(sequence: Array) -> Task:
		var mask := 0
		for slot: int in sequence:
			if not choices.has(mask):
				choices[mask] = []
			if slot not in choices[mask]:
				choices[mask].append(slot)
			mask |= 1 << slot
		choices[mask] = []
		return self

	func any_order() -> Task:
		# Bei unabhängigen Griffen ist jede noch freie Fassung zulässig.
		for mask in 1 << tools.size():
			choices[mask] = []
			for slot in tools.size():
				if not mask & (1 << slot):
					choices[mask].append(slot)
		return self


static func _aside(kind: String, label: String, result: String) -> Task:
	return Task.new(label, [[kind, label]], result)


# Drei Torhallen und eine freiwillige Seitenkammer je Ebene.
static func tasks(floor_no: int) -> Array[Task]:
	match (floor_no - 1) >> 2:
		0: return _thresholds(floor_no)
		1: return _winter(floor_no)
		2: return _bird(floor_no)
	return []


static func _thresholds(floor_no: int) -> Array[Task]:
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


static func _winter(floor_no: int) -> Array[Task]:
	match floor_no:
		5:
			return [
				Task.new("Rinne unter dem Damm freiräumen", [["channel", "Stroh lösen"]],
					"Das Wasser läuft unter dem Damm nach Westen."),
				Task.new("Erster Sack · an die Ähre", [["millstone", "Mühlstein"], ["wheat", "Ähre"]],
					"Das erste Saatgut hängt trocken.", [1], "Wir wollen im Herbst säen. Suche die Ähre."),
				Task.new("Bruchkorn an die Mühle", [["millstone", "Mühlstein"], ["wheat", "Ähre"]],
					"Der zweite Haken ist für Ennas Mühle.", [0], "Bruch geht zum Mahlstein."),
				_aside("shovel", "Kornschaufel", "Die Schaufel hebt eine Treppe zum Sieltor an."),
			]
		6:
			return [
				Task.new("Erstes Sieb · zur Saat neigen", [["sieve", "Zur Mühle"], ["sieve", "Zur Saat"]],
					"Ganze Körner springen über das Gitter.", [1], "Das Gitter fällt zur falschen Seite ab."),
				Task.new("Zweites Sieb · gegen das erste stellen", [["sieve", "Zur Mühle"], ["sieve", "Zur Saat"]],
					"Der Bruch fällt in die Mühlrinne.", [0], "Beide Siebe stehen gleich. Drehe das untere um."),
				Task.new("Beide Proben untersuchen", [["grain", "Ganze Körner"], ["meal", "Bruch"]],
					"Zwei Ausläufe, sauber getrennt.").also([1, 0]),
				_aside("basket", "Futterkiste", "Neben dem Wurzelelixier steht eine angenagte Kreidemarke."),
			]
		7:
			return [
				Task.new("Schütte über dem ersten Korb öffnen", [["bolt", "Schütte"]], "Die Säcke rutschen nach."),
				Task.new("Leerhaken herunterlassen", [["hook", "Kettenrad"]], "Zwei leere Körbe hängen im Schacht."),
				Task.new("Wähle die Ladung, dann den passenden Haken",
					[["grain", "Saat"], ["wheat", "Ähre"], ["meal", "Bruch"], ["millstone", "Mühlstein"]],
					"Beide Körbe sind oben.", [0, 1, 2, 3], "Der leere Haken holt den falschen Korb zurück.").also([2, 3, 0, 1]),
				_aside("bolt", "Bremse", "Die Bremse hält einen Korb vor der Schussbahn."),
			]
		8:
			return [
				Task.new("Letzte Metze abfüllen", [["grain", "Abmessen"]], "Die Metze ist gestrichen voll."),
				Task.new("Metze auf die Waage bringen", [["basket", "Auflegen"]], "Die schwere Schale sinkt."),
				Task.new("Erst die Saat bestätigen", [["wheat", "Aussaat"], ["millstone", "Mahlkorn"]],
					"Der Wintervorrat reicht bis zur Aussaat.", [0, 1], "Ohne Saat keine nächste Ernte."),
				_aside("drawing", "Rechnung", "Ein halber Schinken kostete hier einmal drei Metzen."),
			]
	return []


static func _bird(floor_no: int) -> Array[Task]:
	match floor_no:
		9:
			return [
				Task.new("Suche die Halfterkerbe aus Odos Stall", [["beam", "Glatt"], ["notch", "Halfter"]],
					"Ein Streifen von der alten Mühlenwelle.", [1], "Hier saß kein Halfter."),
				Task.new("Schnittbilder an den Zapfen legen", [["notch", "Kerbe"], ["beam", "Gegenstück"]],
					"Die Fuge schließt.").also([1, 0]),
				Task.new("Umriss übertragen", [["template", "Schablone"]], "Die neue Welle passt ins alte Lager."),
				_aside("notch", "Zimmerzeichen", "Der lange Strich weist hinter den Balkenstapel, aus der Schussbahn."),
			]
		10:
			return [
				Task.new("Ilse hat den Abstand mit dem Schnabel geprüft", [["bird", "Vogel holen"]], "Der Messvogel ist bereit."),
				Task.new("Alle drei Rohlinge an beide Anschläge halten",
					[["blank", "I"], ["blank", "II"], ["blank", "III"]], "Nur der zweite Rohling liegt ruhig.").any_order(),
				Task.new("Wo liegt der Schnabel an beiden Zähnen?",
					[["blank", "I"], ["blank", "II"], ["blank", "III"]], "Zwei Kontakte. Der Abstand stimmt.",
					[1], "Ein Anschlag bleibt frei. Der Vogel kippelt."),
				_aside("apron", "Schürze", "Das Leder spannt sich über der Messbank. Dahinter bist du in Deckung."),
			]
		11:
			return [
				Task.new("Rohling in die Form drücken", [["mold", "Prägen"]], "Die zweite Kerbe passt zum Schnabel."),
				Task.new("Guss vorbereiten · dann die Doppelkerbe wählen",
					[["mold", "Sand"], ["groove", "I"], ["groove", "II"]],
					"Ein sauberer Guss.", [0, 2], "Fehlguss. Glätte den Sand und versuche es erneut."),
				Task.new("Kühlung öffnen und den Zahn herausheben",
					[["channel", "Kühlen"], ["cog", "Zahn heben"]], "Der kalte Zahn löst sich."),
				_aside("channel", "Nebenrinne", "Zusätzliches Wasser kühlt den Rost schneller."),
			]
		12:
			return [
				Task.new("Lager stützen", [["beam", "Abstützen"]], "Der Zapfen sitzt mittig."),
				Task.new("Riemen zum Lager führen", [["belt", "Auflegen"]], "Das Gussbett ist bereit."),
				Task.new("Zahn einpassen und die Welle anlassen", [["cog", "Einpassen"], ["wheel", "Anlassen"], ["belt", "Abziehen"]],
					"Der Riemen liegt still. Hinter der Wand schlägt es weiter.", [0, 1, 2], "Erst Zahn, dann Welle, dann Riemen."),
				_aside("drawing", "Holztafel", "In zwei Handschriften steht da »Sag ihm« und »Sag ihr«."),
			]
	return []
