extends Node3D

const Models = preload("res://art/models.gd")
const Foundry = preload("res://art/foundry.gd")


func _init(at: Vector2) -> void:
	name = "CastingMold"
	position = Vector3(at.x, 0, at.y)
	Models.place(self, Foundry.CASTING, "Order", Vector3.ZERO)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3.UP * 1.15
	lamp.light_color = Color("ffbe68")
	lamp.light_energy = 2.2
	lamp.omni_range = 3.2
	add_child(lamp)
