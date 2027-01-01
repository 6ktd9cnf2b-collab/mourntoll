extends RefCounted

const Journey = preload("res://game/journey.gd")
const Lore = preload("res://art/lore.gd")
const Dungeon = Journey.Dungeon
const Expedition = Dungeon.Expedition
const Story = preload("res://game/tomb_story.gd")
const Inscription = preload("res://art/inscription.gd")
const ItemLore = preload("res://art/item_lore.gd")


func run(check: Callable) -> void:
	var journey := Journey.new(1874)
	journey.returned = true
	journey.freed.assign([Expedition.FEN, Expedition.FROST, Expedition.GROVE])
	var menu := preload("res://art/entry_panel.gd").new()
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(menu)
	for mill in [true, false]:
		menu.visit(mill, false, true)
		var before := " ".join(menu._lines)
		menu.close()
		menu.visit(mill, true, true, "lure" if mill else "anchor", mill)
		var after := " ".join(menu._lines)
		check.call(before != after and ("Kornblumen" if mill else "Triebe") in after
			and ("Moorhirsch" if mill else "Eisuhu") in after,
			"Der gerettete Hüter lässt Platz für die Nachricht von der Tafel")
		check.call(menu.get_node("Study").visible and menu.get_node("Mill").visible == mill,
			"Die Lehre und der Weg zum Wehr bleiben offen")
		menu.close()
	menu.free()
	var first: Dictionary = Lore.well(journey)
	check.call("Bronzestaub" in first.values()[0] and "Ketil" not in " ".join(first.values()),
		"Vor dem Abstieg bleibt der Gießer namenlos")
	var before_town := {}
	for who: String in ["Odo", "Jara", "Ivo", "Raban", "Enna"]:
		before_town[who] = Lore.resident(who, journey)
	journey.completed = true
	var home: Dictionary = Lore.well(journey)
	var board: String = home.values()[0]
	for id: String in Journey.Descent.INSCRIPTIONS:
		check.call(Inscription.nameplate(id) in board and not home.has(Inscription.nameplate(id)),
			"Die Tafel nennt auch ungelesene Namen, die Erinnerung bleibt vor Ort · " + id)
	check.call("Ketil" in board and "Ablösung" in board and "Eimer" in board and "Wasser" in board,
		"Der direkte Weg erklärt Ruf, Ablösung und Preis")
	check.call("Klarapfel" in home["Der Apfelzettel"] and "Pfennige" in home["Die Westbrücke"]
		and "Hammer" in home["Der erste Schlag"] and journey.inscriptions.is_empty(),
		"Die drei Berichte erfordern weder einen Umweg noch einen Fund")
	for who: String in before_town:
		var after: Dictionary = Lore.resident(who, journey)
		check.call(before_town[who].values()[0] != after.values()[0],
			"Schon der erste Satz reagiert auf die Ablösung · " + who)
		if who != "Odo":
			var legend: String = {"Jara": "Menja", "Ivo": "Lazarus", "Enna": "Myrká", "Raban": "Baldr"}[who]
			check.call(legend in " ".join(after.values()) and legend in " ".join(before_town[who].values()),
				"Die Sage bleibt ohne Ausrüstung zugänglich · " + who)
	for id: String in ["chain", "ladle", "candle", "tongs"]:
		journey.inscriptions.append(id)
		var label := Inscription.nameplate(id)
		var memory: String = Lore.well(journey)[label]
		check.call(Inscription.CAPTIONS[id].line in memory and "Arnt" in memory
			and memory == Lore.inscription(id)[label], "Auch spät gelesen bleibt Arnts Erinnerung · " + id)
	check.call(journey.inscriptions == ["chain", "ladle", "candle", "tongs"],
		"Nachlesen schreibt keine Fundreihenfolge um")
	journey.keepsakes.append(Story.RILL)
	check.call("Arnt" in Lore.resident("Jara", journey)["Das Handbecken"]
		and "Abdruck" not in " ".join(Lore.resident("Ivo", journey).values()), "Nur die Rinne ist gelöst")
	journey.keepsakes.append(Story.NICHE)
	check.call("Abdruck" in " ".join(Lore.resident("Ivo", journey).values())
		and "Handbecken" in " ".join(Lore.resident("Jara", journey).values()), "Beide Andenken bleiben lesbar")
	_rooms(check)


func _rooms(check: Callable) -> void:
	var trip := Journey.new(13)
	trip.depart()
	var run := trip.run
	check.call(Lore.room(run).is_empty(), "Die Lesetaste verdrängt keine Kampfhinweise")
	var anchors := [["Knochenwache", "Lehrling"], ["Steintroll", "Kantor"], ["Vampir", "Ascheschützen"]]
	for depth in Journey.Descent.DEPTHS:
		run.depth = depth
		for i in 2:
			var index: int = [Dungeon.ENTRY, Dungeon.EXIT][i]
			run.restore(index, [index], false, 100)
			var pages := Lore.room(run)
			check.call(pages.size() == 1 and pages.keys()[0] is String and anchors[depth][i] in pages.values()[0],
				"Die Spur im geräumten Raum erzählt von %s" % anchors[depth][i])
			if Journey.Descent.BOOKS[depth].has(index):
				var id: String = Journey.Descent.BOOKS[depth][index]
				var book := Journey.Descent.Loot.make("book_" + id)
				run.ground()[book] = Vector2.ZERO
				var note: String = ItemLore.NOTES[id]
				var reading := Lore.room(run)
				check.call(reading.values().front() == note and reading.values().back() == pages.values()[0]
					and run.ground().has(book) and id not in trip.skills.spells,
					"Das Buch öffnet vor der Raumspur und bleibt beim Lesen liegen · " + id)
				run.ground().erase(book)
				trip.skills.learn(id)
				check.call(note in ItemLore.notes(trip.skills.spells, id).values() and Lore.room(run) == pages,
					"Die Notiz wandert mit dem Buch zum Zauber · " + id)
	for generator in [9, Dungeon.FINAL_ARENA, Dungeon.VERSION]:
		var old := Journey.new(13)
		old.depart(generator)
		old.run.depth = Journey.Descent.DEPTHS - 1
		old.run.completed = true
		old.run.restore(Dungeon.CHAMBER, [Dungeon.CHAMBER], false, 100)
		var trace := " ".join(Lore.room(old.run).values())
		var double_hit: bool = generator >= Dungeon.FINAL_ARENA
		check.call("Ketil" in trace and ("Rille" in trace) == double_hit
			and ("zweiten Hieb" in trace) == double_hit, "Kammer passt zum alten Grundriss · %d" % generator)
	for seed_value in [1873, 1874]:
		var tomb := Journey.new(seed_value)
		tomb.depart()
		tomb.run.restore(Dungeon.CACHE, [Dungeon.ENTRY, Dungeon.HUB, Dungeon.CACHE], false, 100)
		var story := tomb.run.plan.story
		for point in story.controls():
			check.call(Lore.room(tomb.run).is_empty(), "Die ungelöste Grabkammer verrät keine Lösung")
			story.use(point)
		var hint := "Jara" if story.id == Story.RILL else "Ivo"
		check.call(hint in " ".join(Lore.room(tomb.run).values()) and tomb.keepsakes.is_empty(),
			"Der Hinweis auf %s bleibt nach der Lösung lesbar, das Andenken wartet bis zur Heimkehr" % hint)
	for region: String in Expedition.IDS:
		var side := Journey.new(1874)
		side.freed.assign(Expedition.IDS)
		side.explore(region)
		side.run.restore(Dungeon.EXIT, [Dungeon.EXIT], false, 100)
		check.call(Lore.SHADOWS[region] in Lore.room(side.run).values(),
			"Der Schatten erklärt den erneuten Kampf · " + region)
	for done in [false, true]:
		var town := Journey.new(13)
		town.completed = done
		town.enter_arena(5)
		check.call(Lore.room(town.run).is_empty(), "Kein Hinweis auf die Tafel beim Schatten in Welle fünf")
