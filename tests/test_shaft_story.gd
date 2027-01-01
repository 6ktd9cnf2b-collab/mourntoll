extends RefCounted

const Story = preload("res://game/shaft_story.gd")
const Book = preload("res://game/shaft_book.gd")
const Props = preload("res://art/shaft_props.gd")


func run(check: Callable) -> void:
	for level in range(1, Book.TITLES.size() + 1):
		_route(level, check)
	_thresholds(check)
	_handover(check)
	_tides(check)
	_witnesses(check)
	_ledger(check)
	_ship(check)
	_road(check)
	_hammers(check)
	_bird(check)
	_baskets(check)


func _route(level: int, check: Callable) -> void:
	var story := Story.new(level)
	check.call(not Book.title(level).is_empty() and not Book.intro(level).is_empty()
		and not Book.home(level).is_empty() and not Book.boss(level).is_empty(), "Dorftexte vollständig")
	for floor_no in range(level * 4 - 3, level * 4 + 1):
		var side := Book.side_room(floor_no)
		var visited: Array[int] = []
		check.call(not story.complete(floor_no) and story.valid_visits(floor_no, visited), "Ziele noch offen")
		for room in 12:
			if room % 4 == 3:
				continue
			visited.append(room)
			check.call(not Book.place(floor_no, room).is_empty(), "Ortsname lesbar")
			var attempts := 0
			while story.next_slot(floor_no, room) >= 0 and attempts < 12:
				attempts += 1
				story.advance(story.waiting())
				var slot := story.next_slot(floor_no, room)
				check.call(not story.objective(floor_no, room).is_empty(), "Nächste Arbeit erkennbar")
				var controls := story.controls(floor_no, room)
				check.call(controls[slot].active and controls[slot].point.length() < 5.5, "Griff frei")
				_render(story, floor_no, room, check)
				if room != 10:
					check.call(not story.allows(floor_no, room, room + 2), "Nächster Abschnitt gesperrt")
				check.call(not story.use(floor_no, room, slot).is_empty(), "Rückmeldung zum Handgriff")
				var restored := Story.new(level)
				check.call(restored.restore(JSON.parse_string(JSON.stringify(story.save())))
					and restored.save() == story.save(), "Fortschritt nach jedem Schritt laden")
				story = restored
				story.advance(2.0)
			check.call(story.valid_visits(floor_no, visited), "Arbeit nur in besuchten Räumen")
			if room in [2, 6, 10]:
				check.call(story.allows(floor_no, room, room + 2), "Rückweg bleibt offen")
				_render(story, floor_no, room, check)
		check.call(story.complete(floor_no) and not story.side_used(floor_no), "Keine Nebenraumpflicht")
		_render(story, floor_no, side, check)
		story.use(floor_no, side, 0)
		var saved := story.save()
		story.use(floor_no, side, 0)
		check.call(story.side_used(floor_no) and saved == story.save(), "Seitenfund zählt einmal")
		check.call(not story.valid_visits(floor_no, visited), "Kein Fund in unbesuchter Kammer")
		visited.append(side)
		check.call(story.valid_visits(floor_no, visited), "Besuchter Nebenraum gültig")
		_render(story, floor_no, side, check)


func _render(story: Story, floor_no: int, room: int, check: Callable) -> void:
	var props := Props.new()
	props.build(story, floor_no, room)
	props.advance(0.25)
	check.call(props.get_child_count() > 0, "Werkstücke auf Ebene %d, Raum %d" % [floor_no, room])
	props.free()


func _thresholds(check: Callable) -> void:
	var story := Story.new(1)
	check.call(Book.floor_name(1) == "Kellerstiege" and Book.place(4, 10) == "Zwölftes Haus",
		"Von der Kellerstiege bis ins zwölfte Haus")
	story.use(1, 2, 2)
	check.call(story.thresholds() == 0, "Falscher Schlüssel springt zurück")
	check.call(not story.valid_visits(1, [2, 4]), "Ohne Schlüssel kein Durchgang")
	for floor_no in range(1, 5):
		for room: int in [2, 6, 10]:
			if floor_no == 4 and room == 10:
				break
			for i in 2:
				story.use(floor_no, room, story.next_slot(floor_no, room))
	check.call(story.thresholds() == 11, "Elf Riegel vor dem Pfahlzieher")
	var restored := Story.new(1)
	check.call(restored.restore(story.save()) and restored.thresholds() == 11, "Laden am elften Riegel")
	restored.use(4, 10, 0)
	restored.use(4, 10, 0)
	check.call(restored.thresholds() == 12 and not restored.complete(4), "Riegel zählt einmal, Planke fehlt")
	restored.use(4, 10, 1)
	check.call(restored.complete(4) and restored.thresholds() == 12, "Planke schließt den Weg")
	check.call(restored.shortcut(3, 6) == 4 and restored.shortcut(1, 3) < 0, "Leiter und Keil unabhängig")
	restored.use(1, 3, 0)
	check.call(restored.shortcut(1, 3) == 0, "Keil hält den Rückweg frei")
	var before := restored.save()
	for bad in [null, [], {}, 0, "elf", true]:
		check.call(not restored.restore(bad) and restored.save() == before, "Defekte Ziele abweisen")
	for bad in [null, 1.5, 9, -1, "1", false]:
		var broken := JSON.parse_string(JSON.stringify(before)) as Array
		broken[0] = bad
		check.call(not restored.restore(broken) and restored.save() == before, "Ungültiger Fortschritt")


func _baskets(check: Callable) -> void:
	for order in [[0, 1, 2, 3], [2, 3, 0, 1]]:
		var story := Story.new(2)
		story.use(7, 10, 0)
		story.use(7, 10, 3)
		check.call(story.controls(7, 10)[0].active, "Falsche Ladung kehrt zurück")
		for i in 2:
			story.use(7, 10, order[i])
		var loaded := Story.new(2)
		check.call(loaded.restore(story.save()), "Zwischen beiden Körben laden")
		var before := loaded.save()
		loaded.use(7, 10, order[0])
		loaded.use(7, 10, order[1])
		check.call(loaded.save() == before and loaded.next_slot(7, 10) == order[2], "Erster Korb bleibt trocken")
		for i in range(2, 4):
			loaded.use(7, 10, order[i])
		check.call(loaded.next_slot(7, 10) < 0, "Beide Reihenfolgen möglich")
		loaded.use(8, 10, 1)
		check.call(loaded.next_slot(8, 10) == 0, "Keine Abgabe vor Sicherung der Aussaat")


func _bird(check: Callable) -> void:
	for contracts in 4:
		var story := Story.new(3)
		story.contracts = contracts
		check.call(story.objective(11, 2).contains("geborgene") == bool(contracts & 1), "Gussform oder Lehmkopie")
		check.call(story.objective(12, 2).contains("Torwache") == bool(contracts & 2), "Vorarbeit am Tor")
		for blank: int in [2, 0, 1]:
			story.use(10, 6, blank)
		check.call(story.next_slot(10, 6) < 0, "Alle drei Rohlinge in beliebiger Folge prüfen")
		for wrong: int in [0, 2]:
			story.use(10, 10, wrong)
			check.call(story.next_slot(10, 10) == 1, "Beide Berührungen nötig")
			story.use(11, 6, 0)
			story.use(11, 6, 1)
			check.call(story.next_slot(11, 6) == 0, "Nach Fehlguss wiederverwendbar")
		story.use(11, 6, 0)
		story.use(11, 6, 2)
		check.call(story.next_slot(11, 6) < 0, "Doppelte Gusskerbe führt zum Lager")
		story.use(11, 10, 0)
		story.use(11, 10, 1)
		check.call(story.next_slot(11, 10) == 1, "Guss braucht Zeit zum Abkühlen")
		var warm := Story.new(3)
		check.call(warm.restore(story.save()) and warm.waiting() > 0, "Der Guss bleibt nach Laden heiß")
		warm.advance(2.0)
		warm.use(11, 10, 1)
		check.call(warm.next_slot(11, 10) < 0, "Sauberer Zahn nach Kühlung")
		var quick := Story.new(3)
		quick.use(11, 3, 0)
		quick.use(11, 10, 0)
		check.call(quick.waiting() < story.waiting(), "Nebenrinne beschleunigt Kühlung")


func _hammers(check: Callable) -> void:
	for order in [[0, 1], [1, 0]]:
		var story := Story.new(4)
		story.use(14, 6, 0)
		check.call(story.next_slot(14, 6) == 0, "Verpasster Schlag ist sofort wiederholbar")
		story.advance(story.waiting())
		check.call(story.hammer_ready(order[0]), "Sperre unter angehobenen Kopf")
		story.use(14, 6, order[0])
		var loaded := Story.new(4)
		check.call(loaded.restore(story.save()) and loaded.hammer_ready(order[1]), "Hammerstellung über Laden")
		loaded.use(14, 6, order[1])
		check.call(loaded.next_slot(14, 6) < 0, "Beide Reihenfolgen stumm")
		loaded.advance(320.0)
		loaded.use(15, 10, 0)
		check.call(loaded.next_slot(15, 10) < 0, "Dritter Keil ohne Kalender")
		var bad := loaded.save()
		bad[-1] = -1
		check.call(not loaded.restore(bad), "Negativen Takt abweisen")


func _road(check: Callable) -> void:
	var story := Story.new(5)
	story.use(19, 2, 0)
	check.call(story.next_slot(19, 2) == 3, "Loser Keil bleibt bis zur Leerfahrt")
	story.use(19, 2, 3)
	check.call(story.next_slot(19, 2) == 2, "Leerfahrt rüttelt einen falschen Keil heraus")
	story.use(18, 11, 0)
	story.use(18, 10, 1)
	check.call(story.next_slot(18, 10) < 0, "Nebenbremse löst den linken Karren")
	var plain := Story.new(5)
	plain.use(18, 10, 1)
	check.call(plain.next_slot(18, 10) == 0, "Ohne Bremse beide Karren schieben")
	plain.use(20, 2, 0)
	plain.use(20, 2, 1)
	plain.use(20, 6, 0)
	check.call(not plain.complete(20), "Holz allein stützt das Gewölbe noch nicht")
	var props := Props.new()
	props.build(plain, 20, 6)
	check.call(props.has_node("Family"), "Familien warten erst hinter freier Tür")
	props.free()


func _ship(check: Callable) -> void:
	var places: Array[int] = []
	var story := Story.new(6)
	for floor_no in [22, 23]:
		for room in Story.HALLS:
			places.append_array(story.seats(floor_no, room))
			for slot in story.controls(floor_no, room).size():
				story.use(floor_no, room, slot)
		check.call(story.tied() == (floor_no - 21) * 20, "Zwanzig Dollen pro Bordseite")
	check.call(places == range(1, 41), "Jede Banknummer kommt genau einmal vor")
	story.use(24, 10, 1)
	check.call(story.next_slot(24, 10) == 0, "Ohne Tafel kein Wachsabdruck")
	story.use(24, 10, 0)
	story.use(24, 10, 1)
	var loaded := Story.new(6)
	check.call(loaded.restore(story.save()) and loaded.tied() == 40 and loaded.next_slot(24, 10) < 0,
		"Vierzig Wachsabdrücke bleiben gesichert")


func _ledger(check: Callable) -> void:
	var names := {}
	var signs := {}
	var story := Story.new(7)
	var before := story.save()
	for page in [3, 0, 1, 0, 2]:
		var lines := Book.ledger(page).split("\n")
		check.call(lines.size() == 10, "Zehn Personen pro Blatt")
		for i in 10:
			var seat: int = 1 + page * 10 + i
			var identity := Book.person(seat)
			var mark := Book.CREW[seat - 1][1] as String
			check.call(lines[i].contains(identity) and lines[i].contains(mark), "Name und Werkzeug an der richtigen Bank")
			names[identity] = true
			signs[mark] = true
	check.call(names.size() == 40 and signs.size() == 40 and Book.person(1) == "Runa", "Vierzig eindeutige Zuordnungen")
	check.call(before == story.save(), "Doppelte Lektüre hat keine Wirkung auf den Abdruck")
	for slot in [2, 1, 3, 0, 3]:
		story.use(28, 10, slot)
	check.call(story.next_slot(28, 10) < 0 and Book.ledger(0).contains("Löffel mit dem krummen Stiel"), "Alle Zehnerreihen übertragen")


func _witnesses(check: Callable) -> void:
	var story := Story.new(8)
	for row in 4:
		var floor_no: int = 29 + row
		story.use(floor_no, 10, 0)
		story.use(floor_no, 10, 1)
		var loaded := Story.new(8)
		check.call(loaded.restore(story.save()) and loaded.released() == (row + 1) * 10,
			"Zehnerreihe nach Niederlegen laden")
		loaded.use(floor_no, 10, 0)
		check.call(loaded.released() == story.released(), "Keine zweite Freigabe")
		var props := Props.new()
		props.build(loaded, floor_no, 10)
		check.call(props.has_node("Witnesses") and props.has_node("Seat%d" % (10 * row + 1)),
			"Zeugen und erste geschlossene Dolle bleiben sichtbar")
		props.free()
		story = loaded
	check.call(story.next_slot(32, 10) == 2, "Sicherung erst nach vierzig Griffen lösen")
	story.use(32, 10, 2)
	check.call(story.next_slot(32, 10) < 0 and story.released() == 40, "Schiff bleibt still")


func _tides(check: Callable) -> void:
	for order in [[0, 1, 2, 3], [2, 3, 0, 1]]:
		var story := Story.new(9)
		story.use(35, 10, order[0])
		story.use(35, 10, order[3])
		check.call(story.controls(35, 10)[order[0]].active, "Unpassende Klappe erneut prüfen")
		for i in 2:
			story.use(35, 10, order[i])
		var loaded := Story.new(9)
		check.call(loaded.restore(story.save()) and loaded.next_slot(35, 10) == order[2], "Zwischen beiden Wasserständen laden")
		for i in range(2, 4):
			loaded.use(35, 10, order[i])
		check.call(loaded.next_slot(35, 10) < 0, "Sielklappe sperrt Flut und öffnet bei Ebbe")
		loaded.use(35, 3, 0)
		check.call(loaded.shortcut(35, 3) == 0, "Nebenwinde senkt Rückweg ab")
		for slot in [2, 3, 0]:
			loaded.use(33, 10, slot)
		check.call(loaded.next_slot(33, 10) == 1, "Tiefpunkt anhand der Kerben statt Farbe finden")
		for slot in 3:
			story.use(36, 10, slot)
		check.call(story.next_slot(36, 10) < 0 and not story.side_used(36), "Drei Reiser brauchen keinen Zettel")


func _handover(check: Callable) -> void:
	var story := Story.new(10)
	story.use(38, 10, 1)
	check.call(story.next_slot(38, 10) == 0, "Ohne Zange kein Kettenglied")
	story.use(39, 6, 0)
	story.use(39, 6, 1)
	check.call(story.next_slot(39, 6) == 1, "Ringe müssen erst abklingen")
	story.advance(story.waiting())
	story.use(39, 6, 1)
	check.call(story.next_slot(39, 6) < 0, "Hörprobe ohne Ton")
	story.use(40, 2, 0)
	story.use(40, 6, 0)
	story.use(40, 10, 1)
	check.call(not story.handed_over() and story.next_slot(40, 10) == 0, "Zu frühe Übergabe bleibt möglich")
	story.use(40, 10, 0)
	var saved := Story.new(10)
	check.call(saved.restore(story.save()) and not saved.handed_over(), "Zwischen Kurbel und Schwelle laden")
	saved.use(40, 10, 1)
	check.call(saved.handed_over() and saved.complete(40), "Ablöser übernimmt die Arbeit")
	var after := Story.new(10)
	check.call(after.restore(saved.save()) and after.handed_over(), "Übergabe dauerhaft")
	after.use(40, 10, 0)
	check.call(after.save() == saved.save(), "Kein neuer Dienst")
	var props := Props.new()
	props.build(after, 40, 10)
	check.call(props.has_node("Relief"), "Nächster Mensch sichtbar")
	props.free()
