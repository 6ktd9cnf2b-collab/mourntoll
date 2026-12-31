extends MeshInstance3D

const Ashlar = preload("res://art/ashlar.gd")
const Channel = preload("res://game/channel.gd")
const Foundry = preload("res://art/foundry.gd")

var surface := ShaderMaterial.new()
var arm: MultiMeshInstance3D


func _init(f) -> void:
	var area := Channel.AREA
	var plate := PlaneMesh.new()
	plate.size = area.size
	mesh = plate
	position = Vector3(area.get_center().x, 0.016, area.get_center().y)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.shader = preload("res://art/sluice.gdshader")
	surface.set_shader_parameter("grain", Ashlar.grain())
	plate.material = surface
	# Rost und Kupferfassung bleiben unter der Bodenmarkierung.
	for edge: float in [area.position.x, area.end.x]:
		f._box(Vector3(edge, 0.0, position.z), Vector3(0.13, 0.018, area.size.y), Foundry.BRONZE)
		for i in 11:
			var z := lerpf(area.position.y, area.end.y, i / 10.0)
			f._box(Vector3(edge, 0.01, z), Vector3(0.09, 0.01, 0.09), Foundry.WORN, PI / 4)
	for i in 40:
		var z := lerpf(area.position.y, area.end.y, (i + 0.5) / 40.0)
		f._box(Vector3(position.x, 0.0, z), Vector3(area.size.x - 0.1, 0.014, 0.14), Foundry.CAST_IRON)
	var base := Vector3(Channel.LEVER.x, 0.0, Channel.LEVER.y)
	f._box(base + Vector3.UP * 0.07, Vector3(0.76, 0.14, 0.72), Foundry.CAST_IRON)
	for side: int in [-1, 1]:
		f._box(base + Vector3(0.22 * side, 0.22, 0), Vector3(0.1, 0.3, 0.44), Foundry.BRONZE)
	f._box(base + Vector3.UP * 0.32, Vector3(0.62, 0.16, 0.16), Foundry.WORN)
	f._batch()
	f._box(Vector3.UP * 0.41, Vector3(0.11, 0.86, 0.11), Foundry.BRONZE)
	f._box(Vector3.UP * 0.82, Vector3(0.68, 0.16, 0.16), Foundry.WHITE_HEAT)
	for side: int in [-1, 1]:
		f._box(Vector3(side * 0.34, 0.82, 0), Vector3(0.08, 0.21, 0.21), Foundry.WORN)
	arm = f._batch()
	arm.position = base + Vector3.UP * 0.32


func sync(channel: Channel) -> void:
	arm.rotation.x = -0.5 if channel.ready else 1.17
	surface.set_shader_parameter("ready", channel.ready)
	var progress := 1.0 - channel.remaining / Channel.Hazard.WARNING if channel.warning else -1.0
	surface.set_shader_parameter("charge", progress)
	surface.set_shader_parameter("heat", channel.heat)
