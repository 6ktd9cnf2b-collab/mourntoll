extends RefCounted

# Die Texte bleiben unabhängig von Inventar, Beute und der Namenstafel.
const TITLES := [
	"Die zwölf Schwellen",
	"Das Winterkorn",
	"Ilses Vogel",
	"Der stille Sonntag",
	"Die Straße der kleinen Leute",
	"Vierzig Riemen",
	"Der Zoll der Westfahrer",
	"Das Gericht in der Tür",
	"Jons Obstgarten",
	"Die zweite Schicht",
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
	{
		"boss": "Der Feldkantor",
		"intro": "Der Kleine wickelte den Hammer in meinen Schal. Ich klopfte einmal. Er nahm mir den Hammer samt "
			+ "dem Schal wieder ab. Er hatte gemeint, wir sollten bis morgen warten.\nLege die drei "
			+ "Hammerwerke still. Dann hören die Grubengnome die alte See.",
		"home": "In der Stille legt der Gnom drei Finger unter die Schale. Das Wasser steigt, obwohl kein "
			+ "Tropfen von oben fällt. Er zieht auf Jaras Plan eine Linie unter dem zweiten Schacht entlang. "
			+ "Dort verläuft die Straße, über die sein Volk die Kinder hinausgetragen hat.",
	},
	{
		"boss": "Der Träger unter dem Bogen",
		"intro": "Der kleine Mann stellte die eine Schüssel in die andere. Jetzt hatte er eine Hand frei. Die gab "
			+ "er Jara für den Weg nach unten.\nStelle die Straße für die Familien wieder her. Bring Stützholz "
			+ "zum Bogen und löse den Träger ab.",
		"home": "Am Mühlweg stehen zwei Schüsseln ineinander. Die kleinen Leute schieben einen Karren voll "
			+ "Holz zum Schacht und bringen ein fremdes Brett zurück. In der Aussparung steckt ein Stück vom "
			+ "Griff eines Ruders. Unter der Straße liegt der Rumpf eines Schiffs.",
	},
	{
		"boss": "Der Steuermann",
		"intro": "Aus dem Loch gegenüber kam der nächste Löffel. »Die haben beim Rudern gegessen«, sagte "
			+ "Jara.\nVierzig Riemen drehen den Rumpf vor den Auslass. Führe eine Kette unter dem Kiel "
			+ "hindurch und berge Jaras Tafel aus dem Gitter.",
		"home": "Jara hängt die kleine Tafel tropfnass neben ihr Brett mit den Ufern. Auf der Rückseite kleben "
			+ "vierzig schmale Wachsreste. Die Nummern entsprechen denen auf den Ruderbänken. Ivo holt das "
			+ "Hafenbuch. An der Stelle, wo ein Name stehen müsste, steht ein Preis.",
	},
	{
		"boss": "Der Zöllner",
		"intro": "Ivo bekam die erste Seite nur zur Hälfte auf. Der Schreiber hatte das Buch zugeschlagen, als "
			+ "das Wachs noch weich war. Zwischen den Zeilen hatte er die Leute beim Zuhören gezeichnet.\nHol "
			+ "vier Abzüge aus dem Zollhaus. Jede Bank trägt einen Namen und ein Zeichen.",
		"home": "Ivo legt die vier Abzüge hintereinander und liest den ersten Namen vor. »Runa. Löffel mit dem "
			+ "krummen Stiel.« In der Spalte für die Ablösung ist vierzigmal dieselbe Hand zu sehen. Sie hat "
			+ "jedes Mal nur den Preis eingetragen. Unter dem Zollhaus führt ein Gang zur alten Richtbank.",
	},
	{
		"boss": "Der Käufer mit dem nassen Kopf",
		"intro": "»Wie weit wollt ihr denn fahren?«, fragte die Frau mit der Tür. Sie stellte ihren Tisch auf die "
			+ "Kante. »Das Schiff ist längst da.«\nIvo liest, die Leute vom Unterland treten ans Holz. "
			+ "Übernimm die Griffe und lege sie vor den Zeugen nieder.",
		"home": "Die vierzigste Dolle klappert einmal und bleibt stehen. Jara nimmt die Sicherung in beide "
			+ "Hände. Der Rumpf lässt sich zum ersten Mal vom Auslass wegdrehen. Als die Flut dreht, schießt "
			+ "Wasser in der falschen Richtung durch die Öffnung. Maras alte Pegelpunkte führen tiefer in die "
			+ "Bucht.",
	},
	{
		"boss": "Der Deichvogt",
		"intro": "Ragnas Tochter löste den Knoten ihres Kopftuchs. Darin lagen drei feuchte Reiser. »Dann habt "
			+ "ihr bis zu der Pappel Wasser«, sagte sie. »Die zwei Ellen hätte ich gern am Hang.«\nMiss Jons "
			+ "Obstgarten aus. Sichere ein Becken für die Flut und drei Plätze für die Bäume.",
		"home": "Ragnas Tochter setzt Weißen Klarapfel, Roten Herbstkalvill und Graue Renette an den Hang. Bei "
			+ "der nächsten Flut bleibt der Fuß der Treppe trocken. Unter dem Becken ruckt die neue Welle an, "
			+ "obwohl Jara das Rad angehalten hat. Im Salz üben schon die Hände der ersten lebenden Schicht.",
	},
	{
		"boss": "Die leere Schicht",
		"intro": "Unter der Speiche hob und senkte sich schon mein Knie. Sogar den Flicken auf der Hose hatten "
			+ "sie da unten richtig herum.\nVerbinde Rad und Eimerkette. Jara, Enna, Raban und Odo haben die "
			+ "erste Probe gefahren. Jetzt braucht die Schicht eine Ablösung.",
		"home": "Das Rad läuft mit der Strömung. Auf Jaras Tafel stehen die nächste Schicht und der freie "
			+ "Sonntag. Das Becken bleibt Wasser, die drei Bäume stehen am Hang. Die Tafel der vier hängt am "
			+ "Brunnen. Am Mühlweg brennt eine Laterne. Darunter ein Licht.\n»Enna legte ein Brot auf "
			+ "den Tisch und fragte, wer den Anschnitt wolle. Ich hatte die Hand schon halb oben. Der Mann, "
			+ "der mich ablösen sollte, war schneller. Er aß ihn auf dem Weg nach unten.«",
	},
]
# Feste Banknummern, auch beim Lesen der Blätter in anderer Folge.
const CREW := [
	["Runa", "Löffel mit dem krummen Stiel"], ["Mats", "Knochennadel"],
	["Ask", "Fischmesser"], ["Tora", "Stern über dem Tor"],
	["Signe", "Kiefernzweig"], ["Gorm", "Dreizack"],
	["Toke", "Möwe"], ["Freydis", "Schere mit einer Spitze"],
	["Knut", "Kurzer Bootshaken"], ["Ylva", "Mond hinter dem Giebel"],
	["Bjarne", "Spaten"], ["Liv", "Doppelhaken"],
	["Frode", "Walfisch"], ["Siv", "Axt mit breiter Schneide"],
	["Ove", "Netznadel"], ["Rike", "Weberschiffchen"],
	["Tove", "Gedrehter Ring"], ["Arne", "Tür mit drei Nägeln"],
	["Edla", "Schräger Schlüssel"], ["Bente", "Brunnenrad"],
	["Dag", "Schöpferkelle"], ["Eydis", "Sechsspeichiges Rad"],
	["Inga", "Kerbstock"], ["Rune", "Rechter Handschuh"],
	["Solveig", "Doppelspindel"], ["Finn", "Aalreuse"],
	["Ebbe", "Leuchter"], ["Joran", "Fass mit zwei Reifen"],
	["Helga", "Flachskamm"], ["Björn", "Schiff mit zwei Segeln"],
	["Edda", "Stechbeitel"], ["Unn", "Rabe"],
	["Orvar", "Gebrochener Pfeil"], ["Aud", "Spule"],
	["Sten", "Kalfathammer"], ["Asta", "Fünf Ähren"],
	["Hakon", "Lederahle"], ["Dagny", "Flickzeug"],
	["Torben", "Korbboden"], ["Merle", "Offenes Fenster"],
]

# Jeweils Name, Abschnitt A/B/C, Nebenraum, dessen Vorrat.
const FLOORS := [
	["Kellerstiege", "Fährstufe", "Waschkeller", "Riegelgang", 3, ""],
	["Die schiefe Gasse", "Zuberhof", "Querbalken", "Laubengang", 11, ""],
	["Häuser ohne Boden", "Kohlenstiege", "Bettstatt", "Pfahlrost", 7, "tonic"],
	["Die Tür ohne Schlüssel", "Salzkeller", "Hakenboden", "Zwölftes Haus", 11, ""],
	["Die Garbenrinne", "Sieltor", "Dreschplatz", "Kornrutsche", 7, ""],
	["Mäusegänge", "Wurzeltreppe", "Siebhaus", "Sackboden", 3, "tonic_large"],
	["Der blinde Aufzug", "Schüttboden", "Kettenrad", "Korbschacht", 11, ""],
	["Die letzte Metze", "Kleiengang", "Abgabenbank", "Große Waage", 7, ""],
	["Der zerlegte Stall", "Balkensturz", "Zapfenlager", "Holzmarkt", 11, ""],
	["Die Vogelprobe", "Kohlenkorb", "Messbank", "Zahnlade", 7, ""],
	["Verlorene Form", "Lehmgrube", "Darrkammer", "Kühlgang", 3, ""],
	["Der leere Antrieb", "Riemengang", "Gussbett", "Unteres Lager", 7, ""],
	["Das Bärensiegel", "Wachtstube", "Knöchelsteg", "Zechenpforte", 3, ""],
	["Die stehenden Hämmer", "Keilstube", "Oberhammer", "Unterhammer", 7, ""],
	["Die Hörwand", "Salzohr", "Tropfbank", "Dritter Hammer", 11, ""],
	["Die Messe unter Tage", "Orgelgang", "Jochstube", "Horchsaal", 3, ""],
	["Die kurzen Stufen", "Tragkorb", "Fersenstiege", "Eierbank", 7, "tonic_large"],
	["Das umgestürzte Lager", "Bettengang", "Deckenstapel", "Radgrube", 11, ""],
	["Die hohle Straße", "Lehmrampe", "Bruchbogen", "Salzbrücke", 3, ""],
	["Die beiden Hände", "Stempelwald", "Widerlager", "Niedriger Bogen", 11, ""],
	["Der Kiel im Fels", "Frachtluke", "Kielgang", "Kettenschloss", 11, ""],
	["Zwanzig an Backbord", "Vorderbank", "Riemengasse", "Heckbank", 7, ""],
	["Zwanzig an Steuerbord", "Ruderpforte", "Löffelbord", "Spantenbogen", 3, ""],
	["Das Ruderhaus", "Achterdeck", "Pinnenlager", "Auslassgitter", 3, ""],
	["Die Lochmünze", "Zollstiege", "Münztisch", "Fährkasse", 3, ""],
	["Die Rückseite", "Buchbindersteg", "Falzkammer", "Presse", 11, ""],
	["Der Preis einer Bank", "Pfandgang", "Händlerloge", "Wachsboden", 7, "mana"],
	["Der letzte Abdruck", "Kassenbogen", "Siegelpresse", "Schreibstube", 11, ""],
	["Die erste Bank", "Richterstiege", "Leinentür", "Westbank", 7, ""],
	["Die Schuhe des Priesters", "Fischkeller", "Korbsteg", "Ostbank", 3, ""],
	["Die geliehene Hand", "Zeugengang", "Kerbholz", "Hinterbank", 11, ""],
	["Die Tür zur See", "Wachsgang", "Löschtrog", "Letzte Schwelle", 7, ""],
	["Die roten Bojen", "Pfahlgang", "Messschnur", "Obstwiese", 11, ""],
	["Maras Bierfleck", "Kalkstiege", "Messwand", "Kippbecken", 7, ""],
	["Die einseitige Tür", "Muschelbank", "Zapfensteg", "Sielkammer", 3, ""],
	["Die zwei Ellen", "Wurzelgewölbe", "Hochstein", "Tiefstes Siel", 7, ""],
	["Die abgezogene Welle", "Radfuß", "Kupplungssteg", "Trieblager", 3, ""],
	["Vier freie Plätze", "Kerzensteg", "Kellenmulde", "Zangenbank", 7, ""],
	["Das Lager der alten See", "Horchspalt", "Rücklauf", "Tiefenrad", 11, ""],
	["Die letzte Speiche", "Unterste Stufe", "Schichtbank", "Windenkreis", 3, ""],
]


static func person(seat: int) -> String:
	return CREW[seat - 1][0]


static func ledger(page: int) -> String:
	var lines := PackedStringArray()
	for i in range(page * 10, page * 10 + 10):
		lines.append("%02d  ·  %s\t%s" % [i + 1, person(i + 1), CREW[i][1]])
	return "\n".join(lines)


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
		3: return _sunday(floor_no)
		4: return _road(floor_no)
		5: return _ship(floor_no)
		6: return _customs(floor_no)
		7: return _hearing(floor_no)
		8: return _orchard(floor_no)
		9: return _shift(floor_no)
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
				_aside("basket", "Futterkiste", "Neben dem großen Heiltrank steht eine angenagte Kreidemarke."),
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


static func _sunday(floor_no: int) -> Array[Task]:
	match floor_no:
		13:
			return [
				Task.new("Hälfte mit dem Bären aufnehmen", [["seal", "Bär"]], "Ein Fisch zwischen den Zähnen."),
				Task.new("Die Fische müssen beide nach rechts weisen", [["fish", "Links"], ["fish", "Rechts"]],
					"Die beiden Hälften greifen ineinander.", [1], "Die Köpfe zeigen auseinander."),
				Task.new("Siegel in die Zechenpforte drücken", [["seal", "Siegel"]], "Hinter der Pforte öffnet sich die kleine Treppe."),
				_aside("drawing", "Abschrift", "Zwischen zwei Zeilen sind sieben Sommer nachgetragen."),
			]
		14:
			return [
				Task.new("Sperren aus dem Gestell lösen", [["wedge", "Oberhammer"], ["wedge", "Unterhammer"]],
					"Die Sperren passen unter die Köpfe.").any_order(),
				Task.new("Kerbe oben · schiebe den Keil darunter", [["hammer", "Keil I"], ["hammer", "Keil II"]],
					"Zwei Köpfe stehen still. Die dritte Spur bebt.").any_order(),
				Task.new("Rücklauf prüfen", [["bowl", "Wasserprobe"]], "Die Ringe kommen jetzt aus der Tiefe."),
				_aside("basket", "Sandsack", "Der Sandsack dämpft einmal den Rücklauf am Unterhammer."),
			]
		15:
			return [
				Task.new("Drei Schalen unter die Kerben stellen",
					[["bowl", "I"], ["bowl", "II"], ["crack", "III"]], "Nur die gesprungene Schale zittert.").any_order(),
				Task.new("Welche Schale zittert?", [["bowl", "I"], ["crack", "II"], ["bowl", "III"]],
					"Ein schräger Sprung zeigt zum dritten Hammer.", [1], "Diese Schale ist ruhig."),
				Task.new("Drittes Werk verkeilen", [["hammer", "Keil III"]],
					"Der letzte Kopf steht. Unter der Hörwand beginnt der Sonntag."),
				_aside("bowl", "Prüfzeichen", "Drei kleine Hände bilden das Prüfzeichen der kleinen Leute."),
			]
		16:
			return [
				Task.new("Folge der schwingenden Schale", [["crack", "Sprung"], ["bowl", "Glatt"]],
					"Die Spur führt zur Orgel.", [0], "Das Wasser hier steht still."),
				Task.new("Sperren gegen die Stimme vorbereiten", [["wedge", "Festziehen"]], "Die drei Keile liegen bereit."),
				Task.new("Lass den Gnom die Wand abhorchen", [["crack", "Horchen"]],
					"Drei Finger unter der Schale. Das Wasser steigt."),
				_aside("helmet", "Topfhelm", "Das Ohrloch im Helm ist viel größer als der Sehschlitz."),
			]
	return []


static func _road(floor_no: int) -> Array[Task]:
	match floor_no:
		17:
			return [
				Task.new("Kurze Tritte als Rampe ausklappen", [["ramp", "Tritte"]], "Die schmalen Stufen bilden eine Schräge."),
				Task.new("Zwei Körbe rollen lassen", [["trial", "Korb I"], ["trial", "Korb II"]],
					"Der zweite Korb bleibt an der letzten Stufe hängen."),
				Task.new("Letzten Absatz senken", [["ramp", "Absenken"]], "Beide Körbe erreichen die Bank."),
				_aside("basket", "Wolltuch", "Im Tuch war ein großer Heiltrank eingeschlagen."),
			]
		18:
			return [
				Task.new("Decke aus der ersten Achse ziehen", [["blanket", "Lösen"]], "Das erste Rad ist frei."),
				Task.new("Bettzeug von der zweiten Achse wickeln", [["blanket", "Abwickeln"]], "Nun lässt sich auch der zweite Karren schieben."),
				Task.new("Beide Karren bis zur Grube schieben", [["cart", "Links"], ["cart", "Rechts"]],
					"Die Familien können vorbei.").any_order(),
				_aside("bolt", "Bremse lösen", "Der linke Karren läuft beim Anstoßen des rechten mit."),
			]
		19:
			var road: Array[Task] = []
			for i in 3:
				var broad := [2, 0, 1][i] as int
				var stones := []
				for j in 3:
					stones.append(["track" if broad == j else "gap", ["I", "II", "III"][j]])
				var test := Task.new("Keil in die breite Radspur · dann Leerfahrt",
					stones + [["cart", "Prüfen"]], "Der Karren rollt sicher über das Feld.",
					[broad, 3], "Der Karren rüttelt den Keil heraus. Achte auf die breite Spur.")
				# Erst die Leerfahrt rüttelt lose Keile heraus.
				for j in 3:
					if j != broad:
						test.choices[0].append(j)
						test.choices[1 << j] = [3]
				road.append(test)
			road.append(_aside("template", "Prüfspalt", "Unter dem Bogen warten drei Fassungen auf Holz."))
			return road
		20:
			return [
				Task.new("Stützholz zu den ersten Sockeln bringen", [["strut", "Sockel I"], ["strut", "Sockel II"]],
					"Zwei Stempel liegen bereit.").any_order(),
				Task.new("Holz für den dritten Sockel", [["strut", "Sockel III"]],
					"Drei Stempel sind vor Ort. Jetzt den Träger ablösen."),
				Task.new("Letzten Karren ausfahren", [["cart", "Ausfahrt"]], "Der letzte Karren öffnet die Luke zum Kiel."),
				_aside("hands", "Schnitzerei", "Zwei Hände. Die Handflächen zeigen nach oben."),
			]
	return []


static func _ship(floor_no: int) -> Array[Task]:
	match floor_no:
		21:
			return [
				Task.new("Kette unter dem Kiel durchführen", [["chain", "Einfädeln"]], "Das Ende reicht bis zur ersten Bank."),
				Task.new("Am trockenen Ende ziehen", [["wet", "Nass"], ["chain", "Trocken"]],
					"Der Ring kommt durch die Öffnung.", [1], "Unter Wasser führt die Kette zurück."),
				Task.new("Ring ins Kettenschloss legen", [["chain", "Einhängen"]], "Der Kiel ist umschlungen."),
				_aside("spoon", "Löffel", "Das Hauszeichen im Löffel ist dasselbe wie an der Bank."),
			]
		22, 23:
			var start := 1 if floor_no == 22 else 21
			var knots := []
			for knot in 4:
				var first := start + 5 * knot
				knots.append(["bench", "%d–%d" % [first, first + 4], first])
			var result := "Zwanzig Dollen an Backbord." if floor_no == 22 else "Der überzählige Zug zieht das Schiff vor den Auslass."
			var aside := _aside("basket", "Kalfaterkiste", "Außen an der Bank ist der Rückweg frei.")
			if floor_no == 23:
				aside = _aside("hands", "Handschuhe", "Am Bündchen zusammengenäht. Einer ist viel größer als der andere.")
			return [
				Task.new("Messleine bis zur fünften Dolle", [knots[0]], "Der erste Knoten hält."),
				Task.new("Zwei weitere Knoten setzen", [knots[1], knots[2]], "Fünfzehn Plätze sind verbunden."),
				Task.new("Vierten Knoten setzen, dann die Klampe belegen",
					[knots[3], ["cleat", "Klampe"]], result),
				aside,
			]
		24:
			return [
				Task.new("Kette zum Ruderhaus führen", [["chain", "Durchziehen"]], "Die Sicherung reicht bis zum Ruder."),
				Task.new("Klampe an der Pinne sichern", [["cleat", "Befestigen"]], "Die Glieder liegen griffbereit."),
				Task.new("Jaras kleine Tafel bergen, dann die Kerben übertragen",
					[["plate", "Tafel"], ["wax", "Wachs"]], "Vierzig Kerben im Wachs. Die Riemen arbeiten noch.",
					[0, 1], "Ohne Jaras Tafel fehlen die Kerben."),
				_aside("drawing", "Schiffsroute", "Bis zum Kap segelten sie. Von dort ruderten sie bis zur Landspitze."),
			]
	return []


static func _customs(floor_no: int) -> Array[Task]:
	match floor_no:
		25:
			return [
				Task.new("Münze vor den ersten Pfosten halten", [["coin", "Lochmünze"]], "Das Boot liegt im Kreis."),
				Task.new("Erst Boot, dann Glocke im Loch ausrichten", [["bell", "Glocke"], ["boat", "Boot"]],
					"Der Kreis fällt aufs Fach hinter der Kasse.", [1, 0], "Das Boot weist zur Glocke."),
				Task.new("Fach im Lichtkreis öffnen", [["page", "Blatt I"]], "Erste Zehnerreihe · die vorderen Bänke."),
				_aside("coin", "Geldrolle", "Die Hälfte der Abgabe für einen Toten. So viel kostete die Fahrt für Lebende mit Gepäck."),
			]
		26:
			return [
				Task.new("Kaufbrief wenden", [["page", "Rückseite"]], "In den Fasern stecken die Zeichen."),
				Task.new("Von rechts mit Kohle abreiben", [["coal", "Links"], ["coal", "Rechts"]],
					"Unter dem Abrieb erscheinen die Namen.", [1], "So stehen die Zeichen spiegelverkehrt."),
				Task.new("Hauszeichen an der zweiten Kerbenreihe ausrichten",
					[["page", "I"], ["page", "II"]], "Zweite Zehnerreihe · Backbord ist vollständig.", [1]),
				_aside("page", "Skizze", "Eine Frau mit einem Weberschiffchen am Knie."),
			]
		27:
			return [
				Task.new("Dampf unter den Kaufbrief leiten", [["steam", "Hahn"]], "Der Leim wird weich."),
				Task.new("Blatt von der Ecke her lösen", [["page", "Abheben"]], "Unter den Preisen stehen Werkzeuge."),
				Task.new("Werkzeuge den Kerben zuordnen", [["page", "III"], ["page", "II"]],
					"Dritte Zehnerreihe · Steuerbord beginnt mit einer Kelle.", [0]),
				_aside("page", "Schuldschein", "Getilgt. Der Manatrank neben dem Schein gehört niemandem mehr."),
			]
		28:
			return [
				Task.new("Presse anheben", [["press", "Spindel"]], "Unter der Platte liegt das letzte Blatt."),
				Task.new("Viertes Blatt unter der Presse sichern", [["page", "Blatt IV"]],
					"Alle vier Blätter sind bereit. Schiebe sie beim Wenden der Münze unter das Papier."),
				Task.new("Alle vier Abzüge mit den Kerben vergleichen",
					[["proof", "1–10"], ["proof", "11–20"], ["proof", "21–30"], ["proof", "31–40"]],
					"Vierzig Namen. Ivo legt die vier Abzüge im Dorf aus.").any_order(),
				_aside("spoon", "Bild", "Der Mann aß, als der Schreiber ihn zeichnete. Der Löffel hängt in einer Schlaufe."),
			]
	return []


static func _hearing(floor_no: int) -> Array[Task]:
	match floor_no:
		29:
			return [
				Task.new("Türblatt in die Schwelle setzen", [["bolt", "Schwelle"]], "Die Zeugin tritt an die Tür."),
				Task.new("Vor der ersten Zeugin den Griff übernehmen", [["hands", "Übernehmen"]], "Ivo liest von der ersten Bank."),
				_row(1),
				_aside("chain", "Leinenknoten", "Ein Zug genügt. Die Kapellentür schwingt frei."),
			]
		30:
			return [
				Task.new("Korb aufnehmen", [["basket", "Aufnehmen"]], "Die Schuhe des Priesters sind noch nass."),
				Task.new("Korb über die Schwelle tragen", [["basket", "Abstellen"]], "Am Ende der Bank ist Platz."),
				_row(11),
				_aside("shoes", "Schuhe", "Ivo schrieb den Lohn des Priesters ab. Ein Paar Schuhe."),
			]
		31:
			return [
				Task.new("Suche das erste Zeichen der dritten Reihe", [["spoon", "Löffel"], ["ladle", "Kelle"]],
					"Ivo liest den ersten Namen der dritten Reihe.", [1], "Runas Löffel gehört zur ersten Bank."),
				Task.new("Handabdruck der Zeugin bestätigen", [["hands", "Bestätigen"]], "Die Hand am Riemen ist warm."),
				_row(21),
				_aside("drawing", "Grübchen", "Eine kleine Mulde in der Wange, wo Hallveig beim Lachen ein Grübchen hatte."),
			]
		32:
			return [
				Task.new("Tür für die letzte Lesung öffnen", [["bolt", "Öffnen"]], "Ivo tritt in die Tür."),
				Task.new("Türflügel während der Lesung verkeilen", [["wedge", "Feststellen"]], "Die Tür hält dem Zug stand."),
				_row(31),
				_aside("spoon", "Zeichnung", "Runas Löffel in einer Schlaufe aus Segeltuch."),
			]
	return []


static func _row(first: int) -> Task:
	var groups := []
	for seat in [first, first + 5]:
		groups.append(["oars", "%d–%d" % [seat, seat + 4]])
	if first == 31:
		groups.append(["cleat", "Eine Rast"])
	return Task.new("Ivo liest · " + person(first) + " · Griffe niederlegen", groups,
		"%d Riemen stehen still." % (first + 9), [], "Ivo wartet auf die vorherige Reihe.")


static func _orchard(floor_no: int) -> Array[Task]:
	match floor_no:
		33:
			return [
				Task.new("Leine am ersten Eckpfosten befestigen", [["buoy", "Pfosten I", 1]], "Der Anfang der Wiese."),
				Task.new("Leine über die anderen Eckpfosten spannen", [["buoy", "Pfosten II", 2], ["buoy", "Pfosten III", 3]],
					"Die Leine umschließt den alten Garten."),
				Task.new("Markiere den Tiefpunkt · vier Kerben", [["buoy", "II", 2], ["buoy", "IV", 4], ["buoy", "I", 1], ["buoy", "III", 3]],
					"Hier liegt der Boden des Beckens.", [1], "Das ist ein Eckpfosten. Suche die vierte Boje."),
				_aside("page", "Übungsblatt", "Sechs Zeilen. Auf jeder steht immer wieder dasselbe große R."),
			]
		34:
			return [
				Task.new("Probeschale kippen", [["tilt", "Kippen"]], "Ein Tropfen dringt durch die untere Fuge."),
				Task.new("Druck an der nassen Fuge prüfen", [["wall", "Oben"], ["leak", "Unten"]],
					"Die alte See drückt von unten.", [1], "Die obere Fuge ist trocken."),
				Task.new("Überlauf zur zweiten Marke versetzen", [["level", "I"], ["level", "II"], ["level", "III"]],
					"Ein Kreidestrich steht am Überlauf.", [1], "Maras Bierfleck liegt an der zweiten Marke."),
				_aside("channel", "Ablauf", "Hinter der Wand gießt das Wasser drei Rosen."),
			]
		35:
			return [
				Task.new("Anschlag zur Bucht einhängen", [["gate", "Zum Hang"], ["open", "Zur Bucht"]],
					"Der Anschlag zeigt nach draußen.", [1], "So drückt die See das Tor nach innen."),
				Task.new("Prüfe, wohin das Wasser bei Ebbe läuft", [["tide", "Ins Land"], ["ebb", "Zur Bucht"]],
					"Der Pfeil zeigt hinaus.", [1], "Das wäre die Flut."),
				Task.new("Wähle die Gezeit und teste die Klappe",
					[["tide", "Flut"], ["gate", "Schließen"], ["ebb", "Ebbe"], ["open", "Öffnen"]],
					"Die Klappe hält den Rückstrom ab.", [0, 1, 2, 3], "Die Klappe steht falsch. Probe wiederholen.").also([2, 3, 0, 1]),
				_aside("ladder", "Nebenwinde", "Eine schmale Treppe führt zurück zur Muschelbank."),
			]
		36:
			return [
				Task.new("Zulauf zum tiefsten Punkt öffnen", [["channel", "Zulauf"]], "Das Becken hat Platz für die Flut."),
				Task.new("Am Hochstein zwei Ellen abmessen", [["level", "Abstecken"]], "Oberhalb der Marke bleibt die Erde trocken."),
				Task.new("Flut ins Becken leiten, bei Ebbe den Ablauf öffnen",
					[["tide", "Flut fassen"], ["ebb", "Ablauf"], ["shoots", "Hang sichern"]],
					"Drei Reiser für Ragnas Tochter. Die zwei Ellen am Hang sind ihr Land."),
				_aside("notch", "Pfropfmesser", "Die Kerbe um die Klinge ist längst verheilt."),
			]
	return []


static func _shift(floor_no: int) -> Array[Task]:
	match floor_no:
		37:
			return [
				Task.new("Beide Wellenhälften zusammenfügen", [["coupling", "Radseite"], ["coupling", "Kette"]],
					"Die beiden Hälften greifen ineinander.").any_order(),
				Task.new("Kupplung für den Probelauf verriegeln", [["pin", "Stift setzen"]], "Die neue Welle greift."),
				Task.new("Sicherungsstift ziehen und Welle stoppen", [["ghost", "Stift ziehen"]],
					"Die Welle steht. Im Salz dreht sich ein leerer Abdruck weiter."),
				_aside("stool", "Hocker", "Vier Beine. Keins so lang wie das andere."),
			]
		38:
			return [
				Task.new("Erste Speiche für Jara einsetzen", [["candle", "Kerze"]], "Der erste Platz bleibt frei."),
				Task.new("Zweite Speiche für Enna einsetzen", [["ladle", "Kelle"]], "Auf der Kelle klebt Salz."),
				Task.new("Zange einsetzen, dann Kettenglied einrasten",
					[["tongs", "Zange"], ["chain", "Kette"]], "Vier freie Plätze für die nächste Schicht.",
					[0, 1], "Erst Rabans Zange einsetzen. Odos Kettenglied gibt die vierte Fassung frei."),
				_aside("notch", "Schublade", "Vier Splitter von den Stangen am Brunnen."),
			]
		39:
			return [
				Task.new("Rad für die Hörprobe anhalten", [["brake", "Anhalten"]], "Die Schale am Überlauf bebt."),
				Task.new("Überlauf freihalten und die letzte Schale beobachten",
					[["channel", "Freilegen"], ["quiet", "Hörprobe"]], "Kein Ring mehr. Die Rinne bleibt offen."),
				Task.new("Trieblager bei freiem Überlauf einkuppeln", [["coupling", "Einkuppeln"]], "Die Kette hebt Wasser."),
				_aside("shoes", "Ritzlinie", "Zwei Füße unter einer Mühlbank."),
			]
		40:
			return [
				Task.new("Freien Tritt für den Ablöser ausklappen", [["ramp", "Tritt"]], "Der nächste Mensch findet sicheren Stand."),
				Task.new("Schichtbank für die Kurbel räumen", [["rest", "Bank räumen"]], "Die Bank wartet hinter der Schwelle."),
				Task.new("Kurbel ablegen, dann über die Schwelle treten",
					[["crank", "Ablegen"], ["threshold", "Übertreten"]], "Der Ablöser greift zu. Die Treppe führt zum Brunnen.",
					[0, 1], "Die Kurbel gehört noch auf die Bank. Der offene Griff bleibt frei."),
				_aside("bread", "Brot", "Frisch eingewickelt für die nächste Schicht."),
			]
	return []
