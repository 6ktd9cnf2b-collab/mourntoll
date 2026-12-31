extends "res://art/sculpture.gd"

enum Role { SMITH, MERCHANT, ELDER, MILLER, SEXTON }
const CLOTHES := [Color("8c4533"), Color("a93649"), Color("495873"), Color("537c69"), Color("705057")]
const FACES := ["SmithFace", "MerchantFace", "ElderFace", "MillerFace", "SextonFace"]
const Wardrobe = preload("res://art/wardrobe.gd")
const SKIN_TONE := Color("cb8862")
const LINEN := Color("e1ceaa")
const LEATHER := Color("553323")
const DARK := Color("2c201c")
const BRASS := Color("bc935d")
const SHAWL := Color("204941")
const STAFF := Vector3(0.39, 0, 0.439)
const GRIP := Vector3(-0.385, 1.21, 0.295)

static var _models := {}
static var _fabric: ShaderMaterial


class Neck extends Node3D:
	var time := 0.0
	var face: MeshInstance3D

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		time += delta
		face.set_blend_shape_value(0, Wardrobe.blink(time))
		rotation.y = PI + 0.106 * sin(1.13 * time) + 0.054 * sin(0.7 * time)
		rotation.x = 0.026 * sin(time * 2.23)
		position.y = 1.48 + 0.004 * sin(time * 2.23 - 0.4)


func model(role: Role, cloth := Color.TRANSPARENT) -> MeshInstance3D:
	if cloth == Color.TRANSPARENT:
		cloth = CLOTHES[role]
	# Die Dorfbewohner stehen still. Körper, Kleidung und Werkzeug teilen
	# je Rolle ein Netz, das beim nächsten Aufbau des Dorfs erhalten bleibt.
	if not _fabric:
		_fabric = raiment()
	var key := [role, cloth]
	if not _models.has(key):
		begin()
		_body(role, cloth)
		lathe(Vector3(0, 0, 0.013), Vector3.UP, [
			Vector3(1.395, 0.088, 0.08), Vector3(1.471, 0.062, 0.064),
			Vector3(1.512, 0.048, 0.056), Vector3(1.568, 0.054, 0.057)],
			SKIN_TONE.darkened(0.26 if role != Role.MERCHANT else 0.1), SKIN, 24)
		_tools(role)
		_models[key] = finish()
	var figure := MeshInstance3D.new()
	figure.name = Role.keys()[role]
	figure.mesh = _models[key]
	figure.material_override = _fabric
	var neck := Neck.new()
	neck.time = role * 1.87
	neck.name = "Neck"
	neck.position = Vector3(0, 1.48, 0.027)
	neck.rotation.y = PI
	figure.add_child(neck)
	neck.face = Wardrobe.attach(neck, FACES[role], _fabric)
	if role == Role.ELDER:
		var hat := MeshInstance3D.new()
		hat.mesh = _hat()
		hat.material_override = _fabric
		neck.add_child(hat)
	return figure


func _bar(a: Vector3, b: Vector3, base: float, rim: float, tint: Color, kind: Vector2) -> void:
	lathe(a, b - a, [Vector3(0, base, base), Vector3(a.distance_to(b), rim, rim)], tint, kind, 10)


func _body(role: Role, cloth: Color) -> void:
	var smith := role == Role.SMITH
	var waist := 0.19 if smith else 0.153
	var shoulders := 0.235 if smith else 0.196
	var edge := 0.64 if smith else 0.105
	var width := 0.237 if smith else 0.325
	for side: int in [-1, 1]:
		var foot := Vector3((0.166 if smith else 0.12) * side, 0.0, 0.052 * side)
		oval(foot + Vector3(0, 0.064, 0.044), Vector3(0.084, 0.067, 0.16), DARK, HIDE)
		if smith:
			lathe(foot, Vector3.UP, [Vector3(0.035, 0.072, 0.095), Vector3(0.19, 0.067, 0.07),
				Vector3(0.33, 0.094, 0.101), Vector3(0.417, 0.087, 0.089)], LEATHER, HIDE)
			_bar(foot + Vector3.UP * 0.393, foot + Vector3.UP * 0.43, 0.104, 0.101, DARK, HIDE)
			_bar(foot + Vector3.UP * 0.415, Vector3(side * 0.104, 0.874, 0), 0.084, 0.124, DARK, CLOTH)
		_arm(role, side, shoulders, cloth)
	lathe(Vector3.ZERO, Vector3.UP, [
		Vector3(edge, width, width * 0.78), Vector3(0.76, 0.215, 0.166), Vector3(0.96, waist, 0.13),
		Vector3(1.11, waist + 0.01, 0.138), Vector3(1.28, shoulders, 0.166),
		Vector3(1.386, shoulders, 0.128), Vector3(1.465, 0.099, 0.094)], cloth, CLOTH, 32, 0.084)
	lathe(Vector3.ZERO, Vector3.UP, [Vector3(0.894, waist + 0.036, 0.161),
		Vector3(0.988, waist + 0.024, 0.152)], LEATHER, HIDE)
	oval(Vector3(0, 0.936, 0.161), Vector3(0.059, 0.044, 0.018), BRASS, TRIM)
	if role not in [Role.ELDER, Role.SEXTON]:
		# Die Schürze folgt dem Saum und lässt seitlich das Gewand sichtbar.
		var apron := LEATHER if smith else LINEN
		lathe(Vector3(0, 0, 0.14), Vector3.UP, [
			Vector3(0.535 if smith else 0.304, 0.184, 0.081 if smith else 0.118),
			Vector3(0.745, 0.166, 0.065), Vector3(0.914, 0.136, 0.012)], apron, CLOTH, 28, 0.07)
	if smith:
		for side: int in [-1, 1]:
			var rivet := Vector3(0.092 * side, 1.267, 0.178)
			var bend := Vector3(0.128 * side, 1.395, 0.129)
			_bar(Vector3(0.134 * side, 1.46, 0.014), bend, 0.021, 0.019, LEATHER, HIDE)
			_bar(bend, rivet, 0.019, 0.018, LEATHER, HIDE)
			oval(rivet, Vector3.ONE * 0.021, BRASS, TRIM, 8)
		lathe(Vector3(0, 0, 0.146), Vector3.UP, [Vector3(0.969, 0.161, 0.017),
			Vector3(1.093, 0.152, 0.031), Vector3(1.283, 0.123, 0.046)], LEATHER, HIDE)
	else:
		var scarf := SHAWL if role == Role.MERCHANT else cloth.darkened(0.28)
		lathe(Vector3.ZERO, Vector3.UP, [Vector3(1.292, 0.311, 0.19), Vector3(1.368, 0.307, 0.182),
			Vector3(1.451, 0.19, 0.15), Vector3(1.485, 0.119, 0.107)], scarf, CLOTH, 32, 0.08)
		oval(Vector3(-0.109, 1.351, 0.166), Vector3(0.04, 0.04, 0.017), BRASS, TRIM)


func _arm(role: Role, side: int, width: float, cloth: Color) -> void:
	var shoulder := Vector3(side * width, 1.343, 0)
	var elbow := Vector3(side * (width + 0.072), 1.053, 0.045)
	var hand := Vector3(side * 0.16, 0.931, 0.258)
	var smith := role == Role.SMITH
	if side == 1 and role in [Role.ELDER, Role.SEXTON]:
		elbow.z = 0.126
		hand = STAFF + Vector3.UP * 1.08
	elif smith:
		hand = GRIP if side < 0 else Vector3(0.246, 0.794, 0.124)
	var radius := 0.093 if smith else 0.075
	if smith:
		oval(shoulder, Vector3(radius, 0.094, radius), cloth, CLOTH)
	_bar(shoulder, elbow, radius, 0.071, cloth, CLOTH)
	oval(elbow, Vector3(0.079, 0.075, 0.08), cloth, CLOTH)
	_bar(elbow, hand, 0.082, 0.044, SKIN_TONE if smith else cloth, SKIN if smith else CLOTH)
	_bar(elbow.lerp(hand, 0.62), elbow.lerp(hand, 0.83), 0.066, 0.056, LEATHER, HIDE)
	oval(hand, Vector3(0.058, 0.072, 0.058), SKIN_TONE, SKIN)
	oval(hand + Vector3(-0.033 * side, 0.024, 0.026), Vector3(0.024, 0.04, 0.031), SKIN_TONE, SKIN, 8)


func _hat() -> Mesh:
	if not _models.has("hat"):
		begin()
		lathe(Vector3.ZERO, Vector3.UP, [Vector3(0.207, 0.193, 0.208), Vector3(0.218, 0.213, 0.211),
			Vector3(0.233, 0.117, 0.12), Vector3(0.317, 0.099, 0.113),
			Vector3(0.332, 0.073, 0.092)], LEATHER, HIDE, 40, 0.02)
		lathe(Vector3.ZERO, Vector3.UP, [Vector3(0.23, 0.126, 0.129),
			Vector3(0.262, 0.119, 0.124)], DARK, HIDE, 40)
		lathe(Vector3.ZERO, Vector3.UP, [Vector3(0.235, 0.126, 0.13),
			Vector3(0.239, 0.126, 0.13)], BRASS, TRIM, 40)
		_models["hat"] = finish()
	return _models["hat"]


func _tools(role: Role) -> void:
	if role == Role.SMITH:
		var shaft := Vector3(-0.27, 1, -0.24).normalized()
		var head := GRIP + shaft * 0.338
		_bar(GRIP - shaft * 0.183, head + shaft * 0.073, 0.027, 0.033, LEATHER, HIDE)
		_bar(GRIP + shaft * 0.211, GRIP + shaft * 0.273, 0.043, 0.043, BRASS, TRIM)
		lathe(head, Vector3(0, 0.24, 1), [
			Vector3(-0.154, 0.078, 0.082), Vector3(-0.124, 0.085, 0.087),
			Vector3(0.075, 0.071, 0.068), Vector3(0.166, 0.07, 0.027)], Color("74727a"), METAL, 4)
	elif role == Role.ELDER:
		_bar(STAFF, STAFF + Vector3.UP * 1.33, 0.039, 0.029, LEATHER, HIDE)
		_bar(STAFF + Vector3.UP * 1.236, STAFF + Vector3.UP * 1.296, 0.041, 0.041, BRASS, TRIM)
	elif role == Role.SEXTON:
		_spade()
	elif role == Role.MILLER:
		_sheaf()


func _spade() -> void:
	var steel := Color("778192")
	var shaft := STAFF + Vector3.UP * 0.21
	_bar(shaft, STAFF + Vector3.UP * 1.53, 0.031, 0.026, LEATHER, HIDE)
	_bar(shaft, shaft + Vector3.UP * 0.19, 0.042, 0.035, steel, METAL)
	_bar(STAFF + Vector3(-0.109, 1.53, 0), STAFF + Vector3(0.109, 1.53, 0), 0.032, 0.032, DARK, HIDE)
	lathe(STAFF, Vector3.UP, [Vector3(0.0, 0.028, 0.009), Vector3(0.086, 0.113, 0.023),
		Vector3(0.244, 0.126, 0.032), Vector3(0.258, 0.12, 0.034)], steel, METAL, 12)
	for i in 3:
		var head := Vector3(-0.181 + i * 0.056, 0.955, 0.136 + i * 0.028)
		oval(head, Vector3(0.025, 0.034, 0.011), BRASS, TRIM)
		_bar(head, head + Vector3.DOWN * 0.126, 0.011, 0.008, BRASS, TRIM)
		_bar(head + Vector3.DOWN * 0.106, head + Vector3(0.03, -0.106, 0), 0.013, 0.013, BRASS, TRIM)


func _sheaf() -> void:
	# Die Ähren stehen fächerförmig zwischen den Händen.
	var tie := Vector3(0, 0.976, 0.259)
	for i in 11:
		var spread := Vector3((i - 5) * 0.057, 0.34 + 0.039 * sin(i * 3.63), 0.062 * cos(i * 2.4))
		_bar(tie - 0.51 * spread, tie + spread, 0.012, 0.006, Color("bd8141"), CLOTH)
		for j in 6:
			var side := 1 if j % 2 else -1
			var grain := tie + spread * (0.78 + j * 0.058)
			_bar(grain, grain + Vector3(0.021 * side, 0.036, 0), 0.013, 0.005, Color("ebc36c"), CLOTH)
	_bar(tie - Vector3.UP * 0.039, tie + Vector3.UP * 0.012, 0.072, 0.066, LEATHER, HIDE)
