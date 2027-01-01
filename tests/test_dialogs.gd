extends RefCounted


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var scene := preload("res://game/duel.tscn").instantiate()
	scene.store.path = "user://test-dialog-%d.json" % Time.get_ticks_usec()
	scene.sound.levels.path = scene.store.path + ".audio"
	tree.root.add_child(scene)
	scene.set_physics_process(false)
	var reference: Button = scene.pause_menu.get_node("Resume")
	_typography(check, scene.panel, reference)
	for area: Button in [scene.shop.get_node("Offer0"), scene.panel.get_node("Cell00")]:
		for state in ["hover", "pressed", "focus"]:
			var style := area.get_theme_stylebox(state) as StyleBoxFlat
			check.call(style.bg_color.a == 0 and style.border_width_left >= 2,
				"Preise und Gegenstände bleiben unter der Markierung sichtbar · " + state)
	for button: Button in [scene.menu.get_node("New"), scene.menu.get_node("Back"),
			scene.panel.get_node("Close"), scene.shop.get_node("Trade"), scene.skills.get_node("Close"),
			scene.mixer.get_node("Mute"), scene.get_node("HUD/Restart"), scene.get_node("HUD/Bag"),
			scene.get_node("HUD/Skills"), scene.get_node("HUD/Pause"), scene.get_node("HUD/Sound"),
			scene.get_node("HUD/Wrath"), scene.get_node("HUD/Calling"), scene.get_node("HUD/Cast")]:
		_same_style(check, reference, button)
	scene.menu.show_title("Dorf", "", false)
	scene.menu.get_node("New").pressed.emit()
	var back: Button = scene.menu.get_node("Back")
	check.call(back.has_focus() and back.find_next_valid_focus() == scene.menu.get_node("New"),
		"Beim Ersetzen beginnt der Fokus auf Zurück und bleibt in der Frage")
	scene.menu.close()
	scene._begin()
	scene.menu.talk(false)
	var stories: Button = scene.menu.get_node("Stories")
	check.call(stories.has_focus() and stories.find_next_valid_focus() == back
		and back.find_next_valid_focus() == stories, "Tab bleibt bei Odos beiden Aktionen")
	check.call(scene.menu._lines == ["„Am Mühlweg hängt eine Laterne.", "Zähl mal die Lichter in der Pfütze.“"],
		"Odos Hinweis steht in zwei Zeilen wie in der Vorlage")
	var scale: float = minf(scene.menu.size.x / 1586, scene.menu.size.y / 992)
	var bottom := Vector2(scene.menu.size.x * 0.5, scene.menu.size.y)
	var bounds: Rect2 = scene.menu._story_box()
	check.call(absf((bottom.y - bounds.position.y) / scale - 520) < 2
		and absf((bottom.y - bounds.end.y) / scale - 227) < 2, "Silberlinien bei 472 und 765")
	for i in 10:
		var slot: Button = scene.get_node("HUD/Quick%d" % ((i + 1) % 10))
		var at := (slot.get_rect().get_center() - bottom) / scale
		check.call(absf(at.x + 480 - i * 108.5) <= 3 and absf(at.y + 122) <= 2
			and is_equal_approx(slot.size.x, slot.size.y) and slot.disabled, "Runde Fassung am Referenzpunkt %d" % i)
	for window in [scene.skills, scene.callings, scene.shop, scene.weir, scene.contracts]:
		var origin: Vector2 = window._panel_origin(window.FRAME)
		check.call(origin.y > 20 and origin.y + window.FRAME.y <= window.size.y - 96,
			"Glocke und Auswahlraute haben Platz in " + str(window.get_script().resource_path))
	_key(tree.root, KEY_TAB)
	check.call(back.has_focus(), "Tab wählt Zurück")
	_key(tree.root, KEY_TAB)
	_key(tree.root, KEY_ENTER)
	check.call(scene.reader.visible, "Eingabe öffnet die Erzählungen")
	_key(tree.root, KEY_ESCAPE)
	check.call(not scene.reader.visible and stories.has_focus(), "Esc führt zu Erzählungen zurück")
	_key(tree.root, KEY_ESCAPE)
	check.call(not scene.menu.visible, "Esc beendet das Gespräch")
	var trigger: Button = scene.get_node("HUD/Bag")
	for window: Control in [scene.panel, scene.skills, scene.shop, scene.menu, scene.contracts]:
		trigger.grab_focus()
		match window:
			scene.panel: scene._toggle_bag()
			scene.skills: scene._toggle_skills()
			scene.shop: scene.shop.open(scene.journey.inventory, 0)
			scene.menu: scene.menu.talk(false)
			scene.contracts: scene.contracts.open("")
		check.call(window.is_visible_in_tree() and window.is_ancestor_of(tree.root.gui_get_focus_owner()),
			"Der Dialog erhält den Fokus")
		window.set_anchors_preset(Control.PRESET_TOP_LEFT)
		for extent: Vector2 in [Vector2(1280, 800), Vector2(1920, 800), Vector2(1280, 1480)]:
			window.size = extent
			for child in window.get_children():
				if child is Button and child.visible:
					check.call(Rect2(Vector2.ZERO, extent).encloses(child.get_rect())
						and child.size.y >= 44, "%s ist erreichbar bei %s" % [child.name, extent])
		window.close()
		check.call(trigger.has_focus(), "Zurück stellt den vorherigen Fokus wieder her")
	scene.journey.completed = true
	scene.journey.returned = true
	scene._target = scene.Village.STAIRS
	scene._town_step(0.0)
	check.call(scene.contracts.visible and scene.contracts.get_node("Free").has_focus()
		and scene._paused(), "Nach dem Sieg führt die Treppe zur freien Wahl")
	scene.contracts.get_node("Risk").pressed.emit()
	check.call(not scene._paused() and scene.descent and scene.descent.contract.risk
		and scene._safe.level.contract.id == "defend", "Die gewählte Erschwernis gilt am sicheren Eintritt")
	var run = scene.descent
	for state in run.floors:
		state.visited.assign([run.Dungeon.ENTRY, run.Dungeon.HUB, run.Dungeon.EXIT])
	run.depth = 2
	run.restore(run.Dungeon.EXIT, run.visited, true, 100)
	var before: Dictionary = scene._safe.duplicate(true)
	for foe in run.game.enemies:
		foe.fighter.take_damage(foe.fighter.hp)
	run._finish_wave()
	for i in 62:
		scene._physics_process(1.0 / 60)
	scene._save()
	check.call(run._wave == 1 and run.fighting() and scene._safe == before,
		"Die zweite Welle überschreibt den sicheren Eintritt nicht")
	run.game.hero.take_damage(999)
	var retry := InputEventKey.new()
	retry.pressed = true
	retry.keycode = KEY_R
	scene._input(retry)
	check.call(scene.descent != run and scene.descent._wave == 0 and scene.descent._waves == run._waves
		and scene.descent.contract.risk and not scene.descent.contract.done and scene.journey.completed
		and scene.journey.inventory.gold == before.gold, "R setzt die Verteidigung ohne Lohn zurück")
	var path: String = scene.store.path
	scene.sound.stop()
	scene.free()
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	await tree.process_frame


func _key(root: Window, key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event)


func _glyphs(font: Font, text: String) -> Array[int]:
	var server := TextServerManager.get_primary_interface()
	var line := server.create_shaped_text()
	server.shaped_text_add_string(line, text, font.get_rids(), 40, font.get_opentype_features())
	var result: Array[int] = []
	for glyph in server.shaped_text_get_glyphs(line):
		result.append(glyph.index)
	server.free_rid(line)
	return result


func _typography(check: Callable, inventory: Control, button: Button) -> void:
	var title := inventory.get_theme_font("title", "Mourntoll")
	var inscription := inventory.get_theme_font("inscription", "Mourntoll")
	var body := button.get_theme_font("font")
	check.call(title.get_font_name() == "Mourntoll Nachtdorn" and title is FontVariation
		and title.opentype_features.get(0x73733031) == 1, "Nur der Spieltitel verwendet Nachtdorn mit ss01")
	check.call(inscription.get_font_name() == "Mourntoll Nachtdorn" and inscription is FontFile,
		"Inschriften tragen die Grundformen von Nachtdorn")
	check.call(body.get_font_name() == "Mourntoll Glockenguss" and body == inventory._heading
		and body == button.get_theme_font("font", "TooltipLabel"), "Glockenguss für Menü, Aktionen und Hinweise")
	var plain := _glyphs(inscription, "MOURNTOLL")
	var logo := _glyphs(title, "MOURNTOLL")
	check.call(plain.size() == 9 and logo.size() == 8 and logo[0] != plain[0] and logo[1] != plain[1]
		and logo[1] == logo[6] and logo[7] != plain[7], "Glockenstuhl, Glockenriss und LL-Treppe im Titel")
	check.call(_glyphs(title, "S s SS ß ẞ") == _glyphs(inscription, "S s SS ß ẞ"),
		"Die Titelformen lassen S, s und das scharfe S unverändert")
	for font in [body, inscription]:
		for glyph in "ÄÖÜäöüSsßẞ„“":
			check.call(font.has_char(glyph.unicode_at(0)), "Die Schrift enthält " + glyph)
		check.call(not font.has_char(0x16ca), "Die Sig-Rune ersetzt kein S")
	for digit in "1234567890":
		check.call(body.get_string_size(digit).x == body.get_string_size("0").x, "Tabellenziffer " + digit)
	for color in [inventory.GOLD, inventory.MUTED, inventory.PAPER, inventory.MINT]:
		check.call(_contrast(color, inventory.HEADER) >= 4.5, "Kontrast zum hellsten Dialoggrund")
	var tooltip := button.get_theme_stylebox("panel", "TooltipPanel") as StyleBoxFlat
	var ink := button.get_theme_color("font_color", "TooltipLabel")
	check.call(tooltip and tooltip.border_width_left > 0 and tooltip.bg_color.a >= 0.9
		and _contrast(ink, tooltip.bg_color) >= 4.5, "Tooltips sind gerahmt und auf hellem Boden lesbar")
	for state in ["normal", "hover", "pressed", "disabled"]:
		var panel := button.get_theme_stylebox(state) as StyleBoxFlat
		var color := "font_color" if state == "normal" else "font_%s_color" % state
		check.call(_contrast(button.get_theme_color(color), panel.bg_color) >= 4.5,
			"Die Tastenbeschriftung bleibt lesbar bei " + state)


func _contrast(ink: Color, fill: Color) -> float:
	return (ink.srgb_to_linear().get_luminance() + 0.05) / (fill.srgb_to_linear().get_luminance() + 0.05)


func _same_style(check: Callable, reference: Button, button: Button) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var panel := button.get_theme_stylebox(state) as StyleBoxFlat
		var sample := reference.get_theme_stylebox(state) as StyleBoxFlat
		check.call(panel != null and sample != null and panel.bg_color == sample.bg_color
			and panel.border_color == sample.border_color and panel.border_width_left == sample.border_width_left,
			"%s hat den gleichen Rahmen wie die Pause bei %s" % [button.name, state])
	var focus := button.get_theme_stylebox("focus") as StyleBoxFlat
	check.call(focus and focus.border_width_bottom >= 2 and focus.bg_color.a == 0
		and focus.border_color.a == 1 and _contrast(focus.border_color, Color("253844")) >= 4.5,
		"Tastaturfokus bleibt deutlich sichtbar und lässt die Beschriftung frei")
