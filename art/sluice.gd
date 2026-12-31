extends MeshInstance3D

const Ashlar = preload("res://art/ashlar.gd")
const Channel = preload("res://game/channel.gd")
const Foundry = preload("res://art/foundry.gd")

var surface := ShaderMaterial.new()
var arm: MeshInstance3D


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
	var base := Vector3(Channel.LEVER.x, 0, Channel.LEVER.y)
	var scale := Basis.from_scale(Vector3(area.size.x / 2.5, 1, area.size.y / 10.0))
	f._model(Foundry.CASTING, "Grate", Vector3(position.x, 0, position.z), scale)
	f._model(Foundry.CASTING, "Bearing", base)
	f._mount(f, f._masonry)
	arm = f.Models.place(f, Foundry.CASTING, "Lever", base + Vector3.UP * 0.32,
		Basis.IDENTITY, f._masonry)
	arm.set_instance_shader_parameter("carved", true)


func sync(channel: Channel) -> void:
	arm.rotation.x = -0.5 if channel.ready else 1.17
	surface.set_shader_parameter("ready", channel.ready)
	var progress := 1.0 - channel.remaining / Channel.Hazard.WARNING if channel.warning else -1.0
	surface.set_shader_parameter("charge", progress)
	surface.set_shader_parameter("heat", channel.heat)
