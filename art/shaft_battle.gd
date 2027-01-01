extends Node3D

const Combat = preload("res://game/shaft_combat.gd")
const Trial = Combat.Trial
const Figure = preload("res://art/figure.gd")
const WarningArea = preload("res://art/warning.gd")
const WOOD := Color("75452b")
const IRON := Color("364552")
const CHALK := Color("ffe6af")
const LIGHT := Color("b4efff")
const ROPE := Color("997e57")
const NUMBERS := ["I", "II", "III", "IV"]

var _workers: Array[Figure] = []
var _bearer: Figure
var _marks: Array[MeshInstance3D] = []
var _texts: Array[Label3D] = []
var _areas: Array[WarningArea] = []
var _ink: Dictionary[Color, StandardMaterial3D] = {}
var _room: Combat.Encounter.Room
var _count := 0
var _text := 0
var _shown := 0
var _box := BoxMesh.new()
var _ring := TorusMesh.new()
var _round := CylinderMesh.new()


func _init() -> void:
	_ring.inner_radius = 0.9
	_ring.outer_radius = 1.0
	_ring.rings = 8
	_round.radial_segments = 12


func display(combat: Combat, figures: Array) -> void:
	visible = combat != null and not combat.game.finished()
	if not visible:
		return
	for worker in _workers:
		worker.hide()
	if _bearer:
		_bearer.hide()
	if _room != combat.game.room:
		_room = combat.game.room
		for area in _areas:
			area.fit_floor(_room)
	_count = 0
	_text = 0
	_shown = 0
	if not combat.trial:
		_opening(combat)
	for i in mini(figures.size(), combat.game.enemies.size()):
		if not figures[i].has_meta(&"shaft_dressed"):
			_dress(figures[i], combat, i)
	if combat.trial:
		if not figures.is_empty() and combat.trial.level in [8, 9]:
			_gesture(combat.trial, figures[0])
		_boss(combat.trial)
	else:
		if combat.stone.is_finite():
			_high_stone(combat.stone)
		for source in combat.threads:
			var post := combat.pin(source)
			_piece(_round, _point(post, 0.67), Vector3(0.36, 0.67, 0.36), WOOD)
			_circle(post, Trial.REACH, LIGHT)
			_thread(_point(source.pos, 1.18), _point(post, 1.02))
			_thread(_point(post, 1.02), _point(combat.threads[source].pos, 1.13))
		for foe in combat.roles:
			if combat.roles[foe] == 9 and foe.fighter.phase == Combat.Encounter.Fighter.Phase.WINDUP:
				var p := foe.end
				var side := combat.current_side(foe)
				for k in 3:
					_beam(_point(p + side * 0.18, 0.35 + k * 0.16),
						_point(p + side * (0.53 + 0.13 * k), 0.44 + k * 0.16), 0.08, LIGHT)
			if combat.roles[foe] == 7 and foe.fighter.phase == Combat.Encounter.Fighter.Phase.WINDUP:
				var corner := foe.end + combat.fold(foe) * 0.64
				_beam(_point(foe.center, 0.08), _point(foe.end, 0.08), 0.056, CHALK)
				_beam(_point(foe.end, 0.08), _point(corner, 0.26), 0.16, CHALK)
		if combat.cover.is_finite():
			if combat.floor_no in [2, 7, 30]:
				_tub(combat.cover)
			elif combat.floor_no in [4, 13, 14, 15, 16, 34]:
				_piece(_round, _point(combat.cover, 0.62), Vector3(1.37, 0.62, 1.37), IRON)
				_piece(_round, _point(combat.cover, 1.24), Vector3(1.58, 0.11, 1.58), CHALK)
			elif combat.floor_no == 9:
				for i in 3:
					_piece(_box, _point(combat.cover, 0.13 + i * 0.26), Vector3(1.88, 0.24, 0.56), WOOD)
			elif combat.floor_no == 11:
				_piece(_box, _point(combat.cover, 0.34), Vector3(1.86, 0.68, 0.65), IRON)
			elif combat.floor_no == 23:
				_piece(_box, _point(combat.cover, 0.42), Vector3(1.89, 0.43, 0.43), WOOD)
				_label(combat.cover, "Querbalken", 0.91)
			elif combat.floor_no in [25, 26, 28]:
				_piece(_box, _point(combat.cover, 0.39), Vector3(1.43, 0.78, 0.59), IRON)
				var ledge := _piece(_box, _point(combat.cover, 0.84), Vector3(1.92, 0.13, 0.77), WOOD)
				if combat.floor_no == 25:
					ledge.rotation.x = 0.26
				elif combat.floor_no == 26:
					for side: int in [-1, 1]:
						var hinge := combat.cover + Vector2.RIGHT * side * 0.56
						_piece(_box, _point(hinge, 1.03), Vector3(0.35, 0.32, 0.74), CHALK)
			elif 5 in combat.roles.values():
				var wedge := _piece(_box, _point(combat.cover, 0.22), Vector3(1.7, 0.47, 0.64), WOOD)
				wedge.rotation.x = 0.36
				_label(combat.cover, "Keil", 0.7)
			elif combat.floor_no == 10:
				for side: int in [-1, 1]:
					var post := combat.cover + Vector2.RIGHT * side * 0.96
					_piece(_round, _point(post, 0.84), Vector3(0.13, 0.84, 0.13), IRON)
				_piece(_box, _point(combat.cover, 0.86), Vector3(1.91, 1.24, 0.09), WOOD)
			else:
				_chute(combat.cover)
		if combat.echo:
			_double(combat.echo, 1.0 - combat.remaining)
			var copyist := combat._copyist
			for i in 2:
				var outline := _piece(_ring, _point(copyist.pos, 2.22 + i * 0.21),
					Vector3(0.29, 0.62, 0.29), LIGHT)
				outline.rotation.x = PI * 0.5
		if not combat.reprisals.is_empty():
			var lane := combat.reprisals[0]
			var progress := 1.0 - combat.remaining / lane.duration
			_warn(lane, progress, true)
			if combat.attacker_role() in [3, 4]:
				_ribs(lane, progress)
			if combat.attacker_role() == 5:
				var side := lane.start.direction_to(lane.end).orthogonal()
				for t: float in [0.41, 0.59]:
					var stripe := lane.start.lerp(lane.end, t)
					_beam(_point(stripe, 0.11), _point(stripe + side * 0.95, 0.11), 0.11, LIGHT)
			if combat.attacker_role() == 6:
				_piece(_round, _point(lane.origin, 0.29), Vector3(0.31, 0.29, 0.31), CHALK)
				_beam(_point(lane.origin, 0.48), _point(lane.start.lerp(lane.end, progress), 0.26), 0.14, WOOD)
			if combat.attacker_role() != 3:
				_tip(lane, progress)
	for i in range(_count, _marks.size()):
		_marks[i].hide()
	for i in range(_text, _texts.size()):
		_texts[i].hide()
	for i in range(_shown, _areas.size()):
		_areas[i].hide()


func _dress(figure, combat: Combat, i: int) -> void:
	figure.set_meta(&"shaft_dressed", true)
	var foe := combat.game.enemies[i]
	if combat.trial and combat.trial.level in [5, 10]:
		figure._hips.hide()
	if combat.roles.get(foe, 0) == 1 and figure._head:
		for j in 3:
			var fiber := MeshInstance3D.new()
			fiber.mesh = _ring
			fiber.material_override = _paint(CHALK if j == 1 else ROPE)
			fiber.position = Vector3(0, -0.044 + j * 0.027, -0.024)
			fiber.scale = Vector3(0.152, 0.31, 0.153)
			fiber.rotation.z = 0.15 - j * 0.05
			figure._head.add_child(fiber)
	elif combat.roles.get(foe, 0) == 2:
		# Sack und Salzflicken folgen dem Rücken auch beim Ausholen.
		_badge(figure._chest, _round, Vector3(0, 0.25, 0.26), Vector3(0.55, 0.39, 0.5), ROPE)
		_badge(figure._chest, _box, Vector3(0, 0.28, 0.5), Vector3(0.24, 0.23, 0.03), IRON)
	elif combat.roles.get(foe, 0) == 3:
		_badge(figure._chest, _box, Vector3(0, 0.03, -0.26), Vector3(0.64, 0.89, 0.09), WOOD)
		for side: int in [-1, 1]:
			var sleeve := _badge(figure._chest, _round, Vector3(side * 0.34, 0.21, 0.18),
				Vector3(0.17, 0.34, 0.18), IRON)
			sleeve.rotation.z = side * 0.24
	elif combat.roles.get(foe, 0) == 4:
		_badge(figure._chest, _box, Vector3(0, 0.7, -0.164), Vector3(0.26, 0.08, 0.08), CHALK)
	elif combat.roles.get(foe, 0) == 5:
		_badge(figure._chest, _box, Vector3(0, 0.32, 0.3), Vector3(0.64, 0.54, 0.32), IRON)
		for j in 5:
			var fringe := Vector3((j - 2) * 0.12, -0.02, 0.36)
			_badge(figure._chest, _box, fringe, Vector3(0.07, 0.24 + 0.16 * (j % 2), 0.04), ROPE)
	elif combat.roles.get(foe, 0) == 6:
		for wrist in figure.anatomy.hands:
			var band := _badge(wrist, _ring, Vector3.ZERO, Vector3(0.09, 0.37, 0.09), IRON)
			band.rotation.x = PI * 0.5
	elif combat.roles.get(foe, 0) == 7:
		_badge(figure._head, _round, Vector3(0, 0.026, -0.086), Vector3(0.18, 0.094, 0.11), ROPE)
	elif combat.roles.get(foe, 0) == 8:
		_badge(figure._chest, _ring, Vector3(0, 0.41, -0.22), Vector3(0.12, 0.31, 0.12), CHALK).rotation.x = PI * 0.5
	elif combat.roles.get(foe, 0) == 9:
		for side: int in [-1, 1]:
			var shell := _badge(figure._chest, _round, Vector3(side * 0.057, 0.806, -0.164),
				Vector3(0.096, 0.026, 0.117), CHALK)
			shell.rotation.x = PI * 0.46
	elif combat.roles.get(foe, 0) == 10:
		figure.scale *= Figure.HEIGHTS.hero / figure.height
		for hand in figure.anatomy.hands:
			var hollow := _badge(hand, _ring, Vector3(0, 0.09, -0.07), Vector3(0.19, 0.52, 0.19), LIGHT)
			hollow.rotation.x = PI * 0.5


func _ribs(lane: Combat.Lane, progress: float) -> void:
	var axis := lane.start.direction_to(lane.end).orthogonal()
	for i in 5:
		var center := lane.start.lerp(lane.end, 0.1 + i * 0.2)
		for side: int in [-1, 1]:
			var edge := axis * side * lane.radius
			_beam(_point(center + edge, 0.08), _point(center + edge * (0.9 - progress * 0.9), 0.08), 0.07, LIGHT)


func _opening(combat: Combat) -> void:
	# Der geschlossene Rand des ersten Hiebs und die Schraffur des Rücklaufs
	# bleiben auch bei stummer Wiedergabe unterscheidbar.
	for foe in combat.game.enemies:
		if not foe.line or foe.fighter.phase != Combat.Encounter.Fighter.Phase.WINDUP:
			continue
		var lane := Combat.Lane.new(foe.center, foe.end, foe.radius, foe.pos)
		var progress := foe.fighter.progress()
		_warn(lane, progress)
		if combat.roles.get(foe) == 4:
			_ribs(lane, progress)
			_tip(lane, progress)


func _badge(parent: Node3D, shape: Mesh, point: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var badge := MeshInstance3D.new()
	badge.mesh = shape
	badge.material_override = _paint(color)
	badge.position = point
	badge.scale = size
	parent.add_child(badge)
	return badge


func _warn(lane: Combat.Lane, progress: float, delayed := false, height := 0.0) -> void:
	if _shown == _areas.size():
		var area := WarningArea.new()
		area.fit_floor(_room)
		_areas.append(area)
		add_child(area)
	var mark := _areas[_shown]
	_shown += 1
	mark.show()
	mark.update_area(lane.start, lane.radius, lane.inner, lane.start != lane.end, lane.end,
		progress, height, lane.origin, delayed)


func _tip(lane: Combat.Lane, progress: float) -> void:
	var guide := lane.start.direction_to(lane.end)
	var tip := lane.start.lerp(lane.end, smoothstep(0.52, 1.0, progress))
	for side: int in [-1, 1]:
		var back := tip - guide * 0.34 + guide.orthogonal() * side * 0.17
		_beam(_point(tip, 0.19), _point(back, 0.19), 0.075, LIGHT)


func _boss(trial: Trial) -> void:
	for lane in trial.lanes:
		var progress := (trial.duration - trial.remaining) / (lane.duration if trial.level == 8 else trial.duration)
		if trial.level == 10 and trial.beat > 1:
			_double(lane, progress)
		else:
			_warn(lane, progress, trial.level == 6 and trial.beat == 3, 0.04 if trial.level >= 9 else 0.0)
	match trial.level:
		1: _posts(trial)
		2: _scales(trial)
		3: _molds(trial)
		4: _hammers(trial)
		5: _arch(trial)
		6: _tiller(trial)
		7: _coin(trial)
		8: _bench(trial)
		9: _tide(trial)
		10: _shift(trial)
	if trial.goal.is_finite():
		# Eine vollständige Doppellinie markiert den Tritt, Kerben die Gefahr.
		var height := 0.17 if trial.level >= 9 else 0.063
		_circle(trial.goal, Trial.REACH, LIGHT, height)
		_circle(trial.goal, Trial.REACH - 0.16, LIGHT, height)
		_label(trial.goal, "Hier", 0.42)


func _posts(trial: Trial) -> void:
	var up := trial.stage != Trial.Stage.OPEN
	var shield := trial.center + trial.center.direction_to(trial.game.hero_pos) * 0.73
	var plate := _piece(_round, _point(shield, 1.2 if up else 0.24), Vector3(1.48, 0.09, 1.48), IRON)
	if up:
		var axis := trial.center.direction_to(shield)
		plate.rotation = Vector3(PI / 2.0, atan2(axis.x, axis.y), 0)
	var rim := _piece(_ring, plate.position, Vector3(0.77, 2.1, 0.77), ROPE)
	rim.rotation = plate.rotation
	for i in trial.anchors.size():
		var pole := trial.anchors[i]
		var rank := trial.order.find(i)
		var taut := rank == trial.beat
		_piece(_round, _point(pole, 0.82), Vector3(0.36, 0.82, 0.36), WOOD)
		for y in [0.2, 1.26, 1.56]:
			_piece(_round, _point(pole, y), Vector3(0.41, 0.08, 0.41), CHALK if taut else IRON)
		if rank >= trial.beat:
			_label(pole, NUMBERS[rank], 2.03)
		var start := _point(trial.center, 1.15)
		var finish := _point(pole, 1.2)
		if taut:
			_beam(start, finish, 0.08, CHALK)
		else:
			var previous := start
			for k in range(1, 7):
				var t := k / 6.0
				var next := start.lerp(finish, t) - Vector3.UP * 3.2 * t * (1.0 - t)
				_beam(previous, next, 0.055, ROPE)
				previous = next


func _tub(point: Vector2) -> void:
	_piece(_round, _point(point, 0.47), Vector3(1.86, 0.47, 1.86), WOOD)
	_piece(_round, _point(point, 0.95), Vector3(1.7, 0.012, 1.7), IRON)
	for h in [0.18, 0.76, 0.94]:
		_piece(_ring, _point(point, h), Vector3(0.99, 1.2, 0.99), CHALK if h > 0.9 else IRON)


func _point(p: Vector2, height: float) -> Vector3:
	var floor_y := _room.hall.floor_height(p) if _room.hall else 0.0
	return Vector3(p.x, floor_y + height, p.y)


func _beam(a: Vector3, b: Vector3, thickness: float, tint: Color) -> void:
	var direction := b - a
	if direction.is_zero_approx():
		return
	var bar := _piece(_box, a.lerp(b, 0.5), Vector3(thickness, thickness, direction.length()), tint)
	var up := Vector3.RIGHT if absf(direction.normalized().y) > 0.99 else Vector3.UP
	bar.rotation = Basis.looking_at(direction, up).get_euler()


func _circle(p: Vector2, radius: float, tint: Color, height := 0.063) -> void:
	_piece(_ring, _point(p, height), Vector3(radius, 0.6, radius), tint)


func _paint(tint: Color) -> StandardMaterial3D:
	if not _ink.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		if tint.a < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if tint in [LIGHT, CHALK]:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			material.emission_enabled = true
			material.emission = tint
			material.emission_energy_multiplier = 0.42
		_ink[tint] = material
	return _ink[tint]


func _piece(shape: Mesh, point: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	if _count == _marks.size():
		var part := MeshInstance3D.new()
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		_marks.append(part)
	var mark := _marks[_count]
	_count += 1
	mark.show()
	mark.mesh = shape
	mark.position = point
	mark.rotation = Vector3.ZERO
	mark.scale = size
	mark.material_override = _paint(tint)
	return mark


func _label(point: Vector2, title: String, height: float) -> void:
	if _text == _texts.size():
		var label := Label3D.new()
		label.font_size = 34
		label.pixel_size = 0.012
		label.outline_size = 10
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		add_child(label)
		_texts.append(label)
	var mark := _texts[_text]
	_text += 1
	mark.show()
	mark.text = title
	mark.position = _point(point, height)


func _chute(point: Vector2) -> void:
	for i in 4:
		_piece(_box, _point(point, i * 0.27 + 0.14), Vector3(1.86, 0.25, 0.78), WOOD)
	for side: int in [-1, 1]:
		_piece(_box, _point(point + Vector2(0.72 * side, 0), 0.54), Vector3(0.1, 1.18, 0.86), IRON)


func _scales(trial: Trial) -> void:
	for i in trial.anchors.size():
		var p := trial.anchors[i]
		_piece(_round, _point(p, 0.007), Vector3(2.1, 0.007, 2.1), IRON)
		_circle(p, 1.1, CHALK)
		if i in trial.order:
			for grain in 11:
				var seed_pos := p + Vector2.from_angle(grain * 2.4) * sqrt(grain) * 0.21
				_piece(_round, _point(seed_pos, 0.092), Vector3(0.24, 0.064, 0.14), ROPE)
	if trial.stage == Trial.Stage.WINDUP:
		var seal := trial.anchors[trial.order[0]]
		for j in 2:
			var stamp := _piece(_box, _point(seal, 0.15), Vector3(1.1, 0.04, 0.15), CHALK)
			stamp.rotation.y = PI / 4.0 + j * PI / 2.0
		var fake := trial.feint and trial.remaining > trial.duration * 0.6
		var aim := trial.goal if fake else seal
		var head := _point(trial.center.lerp(aim, 0.52), 0.72 + trial.remaining * 0.38)
		_beam(_point(trial.center, 1.58), head, 0.14, WOOD)
		_piece(_round, head, Vector3(0.68, 0.21, 0.68), IRON)


func _molds(trial: Trial) -> void:
	for side: int in [-1, 1]:
		_piece(_box, _point(trial.center + Vector2(side * 0.52, 0), 0.05), Vector3(0.09, 0.09, 5.2), ROPE)
	for i in trial.anchors.size():
		var p := trial.anchors[i]
		var rank := trial.order.find(i)
		for j in 8:
			_piece(_box, _point(p + Vector2(0, -2.22 + j * 0.63), 0.014), Vector3(1.48, 0.014, 0.1), ROPE)
		if rank >= 0:
			_label(p, str(rank + 1), 0.37 if rank != trial.beat else 0.7)
	if trial.stage == Trial.Stage.WINDUP:
		var at := trial.tap
		_piece(_round, _point(at, 0.5), Vector3(0.2, 0.5, 0.2), IRON)
		_beam(_point(at, 1.0), _point(at + Vector2.RIGHT * 0.46, 1.0), 0.15, CHALK)
		_piece(_round, _point(at + Vector2.RIGHT * 0.46, 0.51), Vector3(0.08, 0.47, 0.08), LIGHT)
		_label(at, "Hahn", 0.6)


# Eine gesetzte Stütze darf weder den nächsten Tritt noch die Figur
# verdecken. Der Schattenriss folgt der Blickachse beider Zoomstufen.
func _opacity(trial: Trial, point: Vector2, height: float) -> float:
	var top := point - Vector2.ONE * (height * 12.0 / 9.8)
	for at: Vector2 in [trial.game.hero_pos, trial.goal]:
		if at.is_finite() and Geometry2D.get_closest_point_to_segment(at, point, top).distance_to(at) < 1.1:
			return 0.19
	return 1.0


func _hammers(trial: Trial) -> void:
	for i in trial.anchors.size():
		var p := trial.anchors[i]
		var active := trial.stage == Trial.Stage.WINDUP and i == trial.order[0]
		var height := 1.14 + 0.09 * sin(trial.remaining * 27.0) if active else 0.24
		_piece(_box, _point(p, height), Vector3(1.48, 0.42, 0.61), IRON)
		if active:
			_label(p, "Keil " + NUMBERS[i], 1.08)
			var pulse := fmod(trial.remaining * 1.35, 1.0)
			for ring in 3:
				_circle(p, 0.17 + 0.18 * (ring + pulse), CHALK)
		elif i in trial.silent:
			_piece(_box, _point(p, 0.37), Vector3(0.28, 0.32, 1.0), WOOD)
	if trial.stage == Trial.Stage.WINDUP:
		var tint := Color(IRON, _opacity(trial, trial.post, 2.0))
		_piece(_round, _point(trial.post, 1.0), Vector3(1.26, 1.0, 1.26), tint)
		_circle(trial.post, 0.69, ROPE)


func _arch(trial: Trial) -> void:
	# Die Figur am Bogen gehört nur zur Kulisse. Die Gegnerliste enthält den Abdruck.
	if not _bearer:
		_bearer = Figure.new(true, "troll")
		_bearer._weapon.hide()
		_bearer.rotation.y = PI
		_bearer._material.set_shader_parameter("fill", 0.8)
		for i in 2:
			var arm := _bearer._weapon_arm if i == 0 else _bearer._off_arm
			var hand := Vector3(-0.49 if i == 0 else 0.49, 1.1, -0.05)
			Figure.Stance.reach(arm, _bearer._forearms[i], hand)
			_badge(_bearer._chest, _box, hand, Vector3(0.27, 0.08, 0.22), CHALK)
		add_child(_bearer)
	_bearer.show()
	var bridge := trial.center + Vector2.UP * 3.18
	_bearer.position = _point(bridge, 0.0)
	_piece(_box, _point(bridge, 3.28), Vector3(4.8, 0.38, 0.7), WOOD)
	for i in trial.anchors.size():
		var p := trial.anchors[i]
		_piece(_round, _point(p, 0.11), Vector3(1.11, 0.11, 1.11), IRON)
		if i < trial.secured:
			var opacity := _opacity(trial, p, 2.98)
			_piece(_box, _point(p, 1.45), Vector3(0.51, 2.9, 0.51), Color(WOOD, opacity))
			_piece(_box, _point(p, 2.88), Vector3(1.04, 0.21, 0.77), Color(ROPE, opacity))
	if not trial.lanes.is_empty():
		var lane := trial.lanes[0]
		var point := lane.start.lerp(lane.end, 1.0 - trial.remaining / trial.duration)
		_palm(point, trial.axis)
		_label(bridge, "Stoß " + NUMBERS[trial.beat], 3.7)
	_circle(trial.center, 0.73, IRON)


func _palm(point: Vector2, axis: Vector2) -> void:
	var side := axis.orthogonal()
	var black := Color("111117")
	_piece(_round, _point(point, 0.084), Vector3(1.05, 0.055, 1.05), black)
	for j in 5:
		var root := point + side * ((j - 2) * 0.19)
		_beam(_point(root, 0.114), _point(root + axis * (0.86 - 0.09 * absi(j - 2)), 0.114), 0.14, black)


func _tiller(trial: Trial) -> void:
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var p := trial.center + Vector2(side * 2.0, end * 1.8)
			_piece(_box, _point(p, 0.41), Vector3(1.48, 0.21, 0.51), WOOD)
			_piece(_box, _point(p, 0.18), Vector3(0.78, 0.36, 0.32), IRON)
	for j in 3:
		var link := trial.center + Vector2((j - 1) * 0.86, -2.58)
		var loop := _piece(_ring, _point(link, 0.17), Vector3(0.61, 1.7, 0.32), CHALK if j < trial.secured else ROPE)
		loop.rotation.x = PI * 0.32 if j % 2 else 0.0
	if not trial.lanes.is_empty():
		var lane := trial.lanes[0]
		var swept := lane.start.lerp(lane.end, 1.0 - trial.remaining / trial.duration)
		_beam(_point(trial.center, 1.19), _point(swept, 0.2), 0.17, WOOD)
		_beam(_point(trial.center, 1.25), _point(trial.center + trial.axis * 1.68, 1.25), 0.14, CHALK)
		_piece(_box, _point(swept, 0.19), Vector3(0.64, 0.15, 0.39), ROPE)


func _coin(trial: Trial) -> void:
	for i in 4:
		var paper := trial.center + Vector2.UP.rotated(i * PI / 2.0).orthogonal() * 2.87
		_piece(_box, _point(paper, 0.047), Vector3(1.09, 0.06, 0.8), CHALK if i < trial.secured else WOOD)
		if i < trial.secured and paper.distance_to(trial.goal) > 1.35:
			_label(paper, "%d–%d" % [10 * i + 1, 10 * i + 10], 0.35)
	if trial.stage != Trial.Stage.WINDUP:
		return
	for p: Vector2 in [trial.post, 2.0 * trial.center - trial.post]:
		_piece(_box, _point(p, 0.51), Vector3(0.97, 1.02, 0.97), IRON)
		_piece(_box, _point(p, 1.04), Vector3(1.03, 0.12, 1.03), ROPE)
	var direction := trial.axis
	var progress := 1.0 - trial.remaining / trial.duration
	var hole := trial.center + direction * 2.4
	if trial.beat == 1:
		hole = hole.lerp(trial.center - direction * 2.4, progress)
	_circle(hole, 1.14, CHALK)
	_circle(hole, 1.48, ROPE)
	var bow := hole - direction * 1.32
	for side: int in [-1, 1]:
		var stern := bow + direction * 0.42 + direction.orthogonal() * side * 0.21
		_beam(_point(bow, 0.14), _point(stern, 0.14), 0.1, CHALK)
	_label(bow, "Boot", 0.55)


func _thread(a: Vector3, b: Vector3) -> void:
	# Die Schachtkamera blickt in beiden Zoomstufen entlang derselben Achse.
	# Ein Versatz zur Kamera hält den schwarzen Kern mittig im hellen Saum.
	var front := Vector3(12, 9.8, 12).normalized() * 0.123
	_beam(a, b, 0.124, LIGHT)
	_beam(a + front, b + front, 0.071, Color("111117"))


func _gesture(trial: Trial, actor: Figure) -> void:
	if trial.stage != Trial.Stage.WINDUP:
		if trial.level == 9:
			actor._weapon.rotation.y = 0.0
			actor._weapon.rotation.z = 0.0
		return
	var progress := 1.0 - trial.remaining / trial.duration
	var bend := smoothstep(0.0, 0.32, progress) * (1.0 - smoothstep(0.8, 1.0, progress))
	actor.rotation.y = PI if trial.level == 8 else 0.0
	var hips := Transform3D(actor.basis, Vector3.ZERO) * actor._hips.transform
	if trial.level == 8:
		actor._chest.rotation = Vector3(lerpf(-0.08, -1.65, bend), 0, 0)
		actor._head.rotation = Vector3.ZERO
		actor._cloak.rotation.x = 1.22 * bend
		var torso := hips * actor._chest.transform
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var edge := torso.affine_inverse() * Vector3(-side * 0.49, 0.69, 0.71)
			var hand := Vector3(side * 0.48, 0.21, -0.39).lerp(edge, bend)
			Figure.Stance.reach(actor._weapon_arm if i == 0 else actor._off_arm, actor._forearms[i], hand)
	else:
		actor._weapon_arm.rotation.x = lerpf(0.59, -0.37, bend)
		var arm := hips * actor._chest.transform * actor._weapon_arm.transform
		var gauge := Vector3(0, 1.43 if trial.flood else 0.37, -1.27)
		var strike := arm.affine_inverse() * gauge
		var aim := Basis.looking_at(actor._weapon.position.direction_to(strike))
		actor._weapon.basis = Basis.IDENTITY.slerp(aim, bend)


func _bench(trial: Trial) -> void:
	var trough := trial.center + Vector2.DOWN * 0.91
	_piece(_box, _point(trough, 0.32), Vector3(1.48, 0.64, 0.77), WOOD)
	_piece(_box, _point(trough, 0.67), Vector3(1.34, 0.05, 0.64), IRON)
	for i in trial.anchors.size():
		var p := trial.anchors[i]
		var print_pos := p + Vector2.UP * 1.64
		_piece(_box, _point(print_pos, 0.89), Vector3(1.28, 1.78, 0.34), IRON)
		_piece(_box, _point(p, 0.87), Vector3(0.23, 1.74, 0.56), WOOD)
		if i in trial.silent:
			_piece(_box, _point(p, 0.93), Vector3(1.32, 0.22, 0.68), ROPE)
		else:
			_circle(p, Trial.REACH, LIGHT)
			_thread(_point(trough, 0.77), _point(p, 1.11))
			_thread(_point(p, 1.11), _point(print_pos, 1.17))
			_piece(_round, _point(print_pos + Vector2.DOWN * 0.19, 1.22), Vector3(0.37, 0.19, 0.26), CHALK)
			_piece(_box, _point(print_pos + Vector2.DOWN * 0.19, 0.7), Vector3(0.59, 0.62, 0.13), ROPE)


func _high_stone(point: Vector2) -> void:
	_piece(_round, _point(point, 0.06), Vector3(1.96, 0.06, 1.96), IRON)
	_piece(_ring, _point(point, 0.14), Vector3(1.01, 0.84, 1.01), LIGHT)
	for j in 5:
		var step := point + Vector2(0, (j - 2) * 0.29)
		_piece(_box, _point(step, 0.13), Vector3(1.48 - absf(j - 2) * 0.19, 0.04, 0.068), ROPE)


func _tide(trial: Trial) -> void:
	for i in 2:
		_high_stone(trial.anchors[i])
		var latch := trial.anchors[3 - i]
		var free := not trial.flood and trial.secured == i
		_piece(_box, _point(latch, 0.39), Vector3(0.33, 0.78, 0.36), WOOD)
		var bar := _piece(_box, _point(latch, 0.76), Vector3(1.16, 0.16, 0.22), CHALK if free else IRON)
		bar.rotation.z = 0.0 if i < trial.secured else PI / 3.0
		if free:
			_label(latch, "Riegel", 1.37)
	if trial.stage != Trial.Stage.WINDUP:
		return
	if trial.beat == 1:
		for i in 9:
			var plank := trial.anchors[0].lerp(trial.anchors[1], 0.2 + i * 0.075)
			_piece(_box, _point(plank, 0.105), Vector3(0.34, 0.067, 0.86), WOOD)
	var gauge := trial.center + Vector2.UP * 1.27
	_piece(_round, _point(gauge, 0.83), Vector3(0.23, 0.83, 0.23), IRON)
	_piece(_ring, _point(gauge, 1.43 if trial.flood else 0.37), Vector3(0.34, 1.34, 0.34), LIGHT)
	_label(gauge, "Flut" if trial.flood else "Ebbe", 2.07)


func _double(lane: Combat.Lane, progress: float) -> void:
	_warn(lane, progress, true)
	var inset := Combat.Lane.new(lane.start, lane.end, lane.radius - 0.16, lane.origin, 1.0, lane.inner)
	_warn(inset, progress)


func _shift(trial: Trial) -> void:
	_circle(trial.center, 2.72, ROPE)
	for i in trial.anchors.size():
		var grip := trial.anchors[i]
		var open := i == trial.secured and trial.beat == 1
		var point := _point(grip, 0.14 if i < trial.secured else 0.88)
		_beam(_point(trial.center, 0.86), point, 0.095, WOOD)
		_piece(_round, point, Vector3(0.26, 0.31, 0.26), LIGHT if open else CHALK)
		if i >= trial.secured:
			_worker(i, trial.center, grip)
			_label(grip, NUMBERS[i], 1.67)
	if trial.stage != Trial.Stage.WINDUP or trial.beat == 1:
		return
	match trial.pattern():
		0:
			_piece(_round, _point(trial.post, 0.66), Vector3(0.33, 0.66, 0.33), WOOD)
			_beam(_point(trial.center, 0.97), _point(trial.post, 1.16), 0.08, CHALK)
		1:
			_piece(_box, _point(trial.post, 0.53), Vector3(1.09, 1.06, 1.09), IRON)
		2:
			_piece(_round, _point(trial.post, 0.64), Vector3(0.26, 0.64, 0.26), WOOD)
			_thread(_point(trial.center, 0.9), _point(trial.post, 1.11))
		3:
			_high_stone(trial.goal)


func _worker(index: int, center: Vector2, grip: Vector2) -> void:
	while index >= _workers.size():
		var shadow := Figure.new(false)
		shadow.hide()
		shadow._weapon.hide()
		# Beide Hände um die senkrechte Hülse der Speiche legen.
		shadow._weapon.rotation = Vector3(PI * 0.5, 0, 0)
		var torso := shadow._hips.transform * shadow._chest.transform
		for i in 2:
			var arm := shadow._weapon_arm if i == 0 else shadow._off_arm
			var hand := Vector3(-0.2 if i == 0 else 0.2, 0.94, -0.53)
			Figure.Stance.reach(arm, shadow._forearms[i], torso.affine_inverse() * hand)
		shadow._grasp(true)
		for part in shadow.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _paint(Color("171421"))
		_workers.append(shadow)
		add_child(shadow)
	var worker := _workers[index]
	worker.show()
	worker.position = _point(grip.move_toward(center, 0.56), 0.0)
	var direction := center.direction_to(grip)
	worker.rotation.y = atan2(-direction.x, -direction.y)
