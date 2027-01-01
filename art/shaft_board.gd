extends "res://art/village_parts.gd"

const Parts = preload("res://art/village_parts.gd")
const OAK := Color("75452b")
const BRASS := Color("c48f4e")
const BONE := Color("ffdea3")

var _hub: Parts
var _wheel: Node3D


func build(cleared: int, wheel: Node3D = null) -> void:
	set_process(false)
	# Neben dem Brunnen hängt ein eigenes Brett. Die Namenstafel bleibt frei.
	for side in [-1, 1]:
		_box(Vector3(0.94 * side, 0.96, 0), Vector3(0.1, 1.94, 0.14), OAK)
	for i in 4:
		_box(Vector3(0, 1.17 + i * 0.21, 0), Vector3(2.16, 0.2, 0.12), OAK.lightened(i * 0.04))
	for i in 12:
		var x := (i - 5.5) * 0.15
		_box(Vector3(x, 1.61, 0.08), Vector3(0.065, 0.26, 0.055), BRASS if i < 11 else OAK)
		if cleared > 0:
			_box(Vector3(x, 1.31, 0.08), Vector3(0.036, 0.19, 0.045), BONE, Basis.IDENTITY, true)
	if cleared > 0:
		_box(Vector3(0.83, 1.62, 0.12), Vector3(0.23, 0.075, 0.065), BONE)
	if cleared > 0 and cleared < 6:
		# Der Heimkehrbericht hängt unter der Auswahl für die nächste Schicht.
		_box(Vector3(0, 0.63, 0.08), Vector3(1.26, 0.61, 0.06), Color("bfab86"))
		for i in 4:
			_box(Vector3(-0.09, 0.45 + i * 0.12, 0.12), Vector3(0.9, 0.03, 0.02), OAK)
	_finish(1.35)
	if cleared >= 2:
		_winter_grain()
	if cleared >= 3:
		_tooth()
	if cleared >= 4:
		_bowl()
	if cleared >= 5:
		_nested_bowls()
	if cleared >= 6:
		_quay_tablet()
	if cleared >= 7:
		_ledger()
	if cleared >= 8:
		_oars()
	if cleared >= 9:
		_orchard()
	if cleared >= 10:
		_wheel = wheel
		_shift()


# Die Erinnerungen stehen an den Wegrändern im gemeinsamen Ortsplan. Sie
# gehören zum Brett und verschwinden gemeinsam beim Laden eines alten Stands.
func _prop(label: String, at: Vector3) -> Parts:
	var group := Parts.new()
	group.name = label
	var facing := Basis(Vector3.UP, PI / 4)
	group.transform = transform.affine_inverse() * Transform3D(facing, facing * at)
	add_child(group)
	return group


func _winter_grain() -> void:
	var grain := _prop("SeedGrain", Vector3(-5.14, 0, -2.93))
	grain._box(Vector3(0, 0.06, 0), Vector3(1.17, 0.12, 0.87), OAK)
	for side: int in [-1, 1]:
		var at := Vector3(side * 0.26, 0.12, -0.07 * side)
		var linen := Color("bd9560") if side > 0 else Color("daa65e")
		grain._post(at, 0.21, 0.28, 0.16, linen, 12)
		grain._post(at + Vector3.UP * 0.16, 0.28, 0.24, 0.42, linen, 12)
		grain._post(at + Vector3.UP * 0.58, 0.24, 0.07, 0.19, linen, 12)
		grain._post(at + Vector3.UP * 0.77, 0.07, 0.15, 0.11, linen)
		grain._post(at + Vector3.UP * 0.74, 0.1, 0.09, 0.06, OAK)
		var sign := at + Vector3(0, 0.35, 0.27)
		grain._box(sign, Vector3(0.026, 0.28, 0.035), BONE, Basis.IDENTITY, true)
		for i in 3:
			for tip: int in [-1, 1]:
				grain._box(sign + Vector3(0.049 * tip, i * 0.078 - 0.064, 0.005),
					Vector3(0.1, 0.033, 0.025), BONE, Basis(Vector3.BACK, tip * 0.68), true)
	grain._contact(Vector3.ZERO, 1.65, 1.16)
	grain._finish(1.18)


func _tooth() -> void:
	# Die zweite Schale von Ilses Vogelwaage vor Rabans Schmiede.
	var tooth := _prop("BirdTooth", Vector3(-21.12, 1.03, -0.75))
	tooth._box(Vector3(0, 0.06, 0), Vector3(0.34, 0.12, 0.19), BRASS)
	for side: int in [-1, 1]:
		var edge := Vector3(side * 0.115, 0.22, 0)
		tooth._box(edge, Vector3(0.105, 0.23, 0.17), BRASS)
		tooth._box(edge + Vector3.UP * 0.115, Vector3(0.107, 0.025, 0.17), BONE, Basis.IDENTITY, true)
	tooth._finish(1.4)


func _bowl() -> void:
	var bowl := _prop("ListeningBowl", Vector3(1.28, 0, -2.26))
	bowl._post(Vector3.ZERO, 0.27, 0.22, 0.51, OAK)
	bowl._post(Vector3.UP * 0.51, 0.17, 0.32, 0.23, BRASS, 24)
	bowl._post(Vector3.UP * 0.74, 0.29, 0.29, 0.007, Color("98b9be"), 24, true)
	bowl._box(Vector3(0, 0.61, 0.26), Vector3(0.022, 0.27, 0.06), Color("452e28"), Basis(Vector3.BACK, -0.39))
	bowl._finish(1.0)


func _nested_bowls() -> void:
	var bowls := _prop("NestedBowls", Vector3(-4.58, 0, -2.56))
	bowls._post(Vector3.ZERO, 0.18, 0.39, 0.24, OAK, 16)
	bowls._post(Vector3.UP * 0.23, 0.39, 0.4, 0.035, BONE, 16)
	bowls._post(Vector3.UP * 0.26, 0.32, 0.37, 0.14, BRASS, 16)
	bowls._post(Vector3.UP * 0.4, 0.37, 0.37, 0.026, BONE, 16)
	bowls._post(Vector3.UP * 0.425, 0.34, 0.34, 0.01, OAK.darkened(0.35), 16)
	bowls._contact(Vector3.ZERO, 1.24, 0.83)
	bowls._finish()


func _quay_tablet() -> void:
	# Unter den Hauszeichen hängt die kleine Tafel vom Kai.
	var tablet := _prop("QuayTablet", Vector3(0.02, 0.79, -2.87))
	tablet._box(Vector3.ZERO, Vector3(1.47, 0.55, 0.086), OAK)
	tablet._box(Vector3.BACK * 0.052, Vector3(1.4, 0.49, 0.034), Color("432e38"))
	for row in 4:
		for i in 10:
			var at := Vector3((i - 4.5) * 0.126, (row - 1.5) * 0.115, 0.09)
			tablet._box(at, Vector3(0.033, 0.081, 0.022), BONE, Basis.IDENTITY, true)
	tablet._finish(1.05)


func _ledger() -> void:
	var ledger := _prop("CustomsLedger", Vector3(8.42, 0, -1.32))
	for side: int in [-1, 1]:
		ledger._box(Vector3(side * 0.39, 0.37, 0), Vector3(0.08, 0.74, 0.23), OAK)
	var turn := Basis(Vector3.RIGHT, -0.75)
	var center := Vector3.UP * 0.78
	ledger._box(center, Vector3(1.16, 0.53, 0.08), OAK, turn)
	for i in 4:
		var paper := center + turn * Vector3((i - 1.5) * 0.26, 0, 0.054)
		ledger._box(paper, Vector3(0.245, 0.43, 0.017), BONE, turn)
		for j in 10:
			var line := paper + turn * Vector3(0, (j - 4.5) * 0.036, 0.013)
			ledger._box(line, Vector3(0.14 + 0.02 * (j % 3), 0.013, 0.008), OAK, turn)
	ledger._finish()


func _oars() -> void:
	var oars := _prop("RestingOars", Vector3(6.4, 0, 5.2))
	for side: int in [-1, 1]:
		oars._box(Vector3(side * 0.62, 0.21, 0), Vector3(0.13, 0.42, 0.56), OAK)
		oars._box(Vector3(0, 0.47, 0.12 * side), Vector3(1.95, 0.083, 0.09), BRASS)
		oars._box(Vector3(0.8 * side, 0.49, 0.12 * side), Vector3(0.54, 0.075, 0.19), BONE)
	oars._finish()


func _orchard() -> void:
	var bank := _prop("Orchard", Vector3(-4.94, 0.02, 5.56))
	bank.scale = Vector3.ONE * 0.53
	var varieties := ["Weißer Klarapfel", "Roter Herbstkalvill", "Graue Renette"]
	for i in 3:
		var tree := Parts.new()
		tree.name = varieties[i]
		tree.position = Vector3(-1.25 * i, 0.24 * i, -0.26 * i)
		bank.add_child(tree)
		# Der kleine Hang steigt über das steinige Ufer an.
		var rise := 0.38 + i * 0.24
		tree._post(Vector3.DOWN * rise, 1.0, 0.76, 0.61 + rise, Color("574c40"), 13)
		tree._post(Vector3.UP * 0.58, 0.08, 0.033, 1.46, OAK)
		for j in 7:
			var turn := Basis(Vector3.UP, j * 2.4 + i)
			var start := Vector3.UP * (0.96 + 0.13 * j)
			var tip := start + turn.x * (0.54 - j * 0.04) + Vector3.UP * 0.34
			tree._beam(start, tip, 0.045, OAK)
			for k in 6:
				var leaf := Basis(Vector3.UP, k * 2.4)
				var at := tip + leaf.x * 0.11 + Vector3.UP * (0.053 * k - 0.12)
				tree._scatter(FLORA, "FallenLeaf", at, leaf.scaled(Vector3.ONE * 2.6), Color("a18d6a"))
			if j % 2:
				tree._scatter(FLORA, "Bloom", tip + Vector3.UP * 0.19, turn.scaled(Vector3.ONE * 2.3))
		var sign := Vector3(0, 0.84, 0.11)
		tree._box(sign, Vector3(0.35, 0.19, 0.037), OAK)
		for notch in i + 1:
			tree._box(sign + Vector3(0.085 * (notch - i * 0.5), 0, 0.024),
				Vector3(0.029, 0.13, 0.015), BONE, Basis.IDENTITY, true)
		tree._finish(1.08)
	bank._light(Vector3(-1.14, 2.89, 0.65), BONE, 0.84, 2.4)


func _shift() -> void:
	const Resident = preload("res://art/resident.gd")
	var roster := _prop("Shift", Vector3(-5.38, 0, -5.39))
	for side: int in [-1, 1]:
		roster._box(Vector3(side * 0.94, 0.57, 0), Vector3(0.1, 1.14, 0.14), OAK)
	roster._box(Vector3(0, 1.06, 0), Vector3(2.48, 0.71, 0.11), Color("432e38"))
	var sign := Label3D.new()
	sign.font = preload("res://art/fonts/Mourntoll-Glockenguss.ttf")
	sign.name = "Roster"
	sign.text = "Früh · Jara, Odo\nSonntag frei"
	sign.pixel_size = 0.007
	sign.font_size = 34
	sign.modulate = BONE
	sign.position = Vector3(0, 1.06, 0.07)
	roster.add_child(sign)
	var relief := Resident.new().model(Resident.Role.MILLER)
	relief.name = "Relief"
	relief.position = Vector3(1.62, 0, 0.19)
	relief.rotation.y = -0.53
	roster.add_child(relief)
	roster._contact(relief.position, 1.26, 1.25)
	roster._finish()

	# Der kleine Abtrieb sitzt auf der Achse des bestehenden Wasserrads.
	const District = preload("res://art/district.gd")
	_hub = _prop("Drive", District.WHEEL + Vector3.BACK * District.WHEEL_SCALE)
	_hub.scale = Vector3.ONE * District.WHEEL_SCALE
	for i in 12:
		var turn := Basis(Vector3.BACK, i * TAU / 12)
		_hub._box(turn.y * 0.45, Vector3(0.25, 0.09, 0.08), OAK, turn)
		_hub._box(turn.y * 0.53, Vector3(0.1, 0.12, 0.09), BRASS, turn)
		if i % 3 == 0:
			_hub._box(turn.y * 0.21, Vector3(0.08, 0.42, 0.07), BRASS, turn)
	_hub._box(Vector3.BACK * 0.08, Vector3(0.18, 0.18, 0.16), BONE)
	_hub._finish()
	set_process(_wheel != null)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_hub.rotation.z = _wheel.rotation.z
