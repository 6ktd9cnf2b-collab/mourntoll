extends "res://art/sculpture.gd"

enum Role { SMITH, MERCHANT, ELDER }
const SKIN_TONE := Color("cb8862")
const LINEN := Color("e1ceaa")
const LEATHER := Color("553323")
const DARK := Color("2c201c")
const BRASS := Color("bc935d")
const SHAWL := Color("28685d")
const STAFF := Vector3(0.39, 0, 0.439)
const GRIP := Vector3(-0.385, 1.21, 0.295)

static var _models := {}
static var _fabric: ShaderMaterial


func model(role: Role, cloth: Color) -> MeshInstance3D:
	# Die Dorfbewohner stehen still. Körper, Kleidung und Werkzeug teilen
	# je Rolle ein Netz, das beim nächsten Aufbau des Dorfs erhalten bleibt.
	if not _fabric:
		_fabric = raiment()
	var key := [role, cloth]
	if not _models.has(key):
		begin()
		_body(role, cloth)
		_face(role)
		_tools(role)
		_models[key] = finish()
	var figure := MeshInstance3D.new()
	figure.name = Role.keys()[role]
	figure.mesh = _models[key]
	figure.material_override = _fabric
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
	if role != Role.ELDER:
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
	if side == 1 and role == Role.ELDER:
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


func _face(role: Role) -> void:
	var hair := Color("793823") if role == Role.SMITH else DARK if role == Role.MERCHANT else LINEN
	_bar(Vector3.UP * 1.396, Vector3.UP * 1.568, 0.082, 0.075, SKIN_TONE, SKIN)
	lathe(Vector3(0, 0, 0.031), Vector3.UP, [
		Vector3(1.481, 0.049, 0.082), Vector3(1.523, 0.079, 0.102), Vector3(1.584, 0.103, 0.111),
		Vector3(1.625, 0.104, 0.097), Vector3(1.682, 0.109, 0.106),
		Vector3(1.742, 0.087, 0.083)], SKIN_TONE, SKIN)
	oval(Vector3(0, 1.673, -0.017), Vector3(0.123, 0.117, 0.133), hair, CLOTH)
	_bar(Vector3(0, 1.579, 0.158), Vector3(0, 1.638, 0.122), 0.021, 0.011, SKIN_TONE, SKIN)
	oval(Vector3(0, 1.538, 0.138), Vector3(0.037, 0.009, 0.009), Color("8c4533"), SKIN)
	for side: int in [-1, 1]:
		oval(Vector3(0.102 * side, 1.586, 0.015), Vector3(0.018, 0.036, 0.023), SKIN_TONE, SKIN, 8)
		oval(Vector3(0.043 * side, 1.609, 0.126), Vector3(0.021, 0.009, 0.01), DARK, SKIN, 8)
		_bar(Vector3(side * 0.021, 1.635, 0.133), Vector3(side * 0.084, 1.638, 0.108),
			0.009, 0.005, hair, CLOTH)
		if role != Role.MERCHANT:
			_bar(Vector3(0.093 * side, 1.615, 0.058), Vector3(0.036 * side, 1.503, 0.123),
				0.024, 0.058, hair, CLOTH)
			for i in 4:
				var strand := Vector3(0.019 * i * side, 1.542, 0.146 - i * 0.01)
				var length := 0.199 if role == Role.SMITH else 0.313
				_bar(strand, strand + Vector3(0, i * 0.03 - length, 0.069), 0.029, 0.006, hair, CLOTH)
		else:
			oval(Vector3(0.106 * side, 1.55, 0.036), Vector3(0.016, 0.022, 0.016), BRASS, TRIM, 8)
			for i in 6:
				var braid := Vector3(side * (0.117 + 0.008 * (i % 2)), 1.592 - 0.045 * i, -0.02 + i * 0.03)
				oval(braid, Vector3(0.026, 0.04, 0.028), LEATHER, CLOTH, 8)
	if role == Role.MERCHANT:
		oval(Vector3(0, 1.719, -0.033), Vector3(0.143, 0.103, 0.158), LINEN, CLOTH)
		oval(Vector3(0, 1.664, -0.18), Vector3(0.105, 0.106, 0.092), LINEN, CLOTH)
		_bar(Vector3.UP * 1.672, Vector3.UP * 1.704, 0.141, 0.146, SHAWL, CLOTH)
	elif role == Role.ELDER:
		lathe(Vector3.ZERO, Vector3.UP, [Vector3(1.671, 0.269, 0.254), Vector3(1.69, 0.271, 0.257),
			Vector3(1.712, 0.152, 0.155), Vector3(1.818, 0.13, 0.143),
			Vector3(1.86, 0.097, 0.103)], LEATHER, HIDE, 24)
		_bar(Vector3.UP * 1.71, Vector3.UP * 1.745, 0.159, 0.154, DARK, HIDE)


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
