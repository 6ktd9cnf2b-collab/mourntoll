extends Node3D

const Room = preload("res://game/room.gd")
const Models = preload("res://art/models.gd")
const GATES = preload("res://art/gates.glb")

var markers := PackedVector2Array()


func tracks(door: Vector2, room: Room) -> void:
	# Glühende Sohlenabdrücke führen zur Wache, die Spitzen zeigen zur Tür.
	name = "BootPrints"
	var axis := door.normalized()
	for i in range(1, floori(door.length() / 0.72) - 1):
		var foot := 1 if i % 2 else -1
		var at := axis * (0.72 * i) + axis.orthogonal() * (foot * 0.17)
		if not room.walkable(at):
			continue
		markers.append(at)
		_sign("Boot", at, -axis.angle() - PI * 0.5 + foot * 0.10)
	_sign("Crossed", door - axis * 0.98, -axis.angle() - PI * 0.5)


func fissure(at: Vector2) -> void:
	name = "LightSeam"
	markers.append(at)
	_sign("Seam", at, -at.angle() - PI * 0.5, 2.0)


func shrine(at: Vector2) -> void:
	name = "StarInlay"
	markers.append(at)
	_sign("Star", at, 0.0)


func _sign(part: String, at: Vector2, angle: float, gain := 1.6) -> void:
	var light := StandardMaterial3D.new()
	light.vertex_color_use_as_albedo = true
	light.vertex_color_is_srgb = true
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(gain, gain, gain)
	var mark := Models.place(self, GATES, part, Vector3(at.x, 0, at.y), Basis(Vector3.UP, angle), light)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
