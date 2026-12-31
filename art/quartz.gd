extends RefCounted

const Ashlar = preload("res://art/ashlar.gd")
const Models = preload("res://art/models.gd")
const COAST = preload("res://art/coast.glb")

static var _ice: ShaderMaterial


# Eigene Instanz pro Gruppe, damit nur die tatsächlich verdeckende Deckung ausblendet.
static func cluster(parent: Node3D, at: Vector3, height: float, angle: float) -> void:
	if not _ice:
		_ice = ShaderMaterial.new()
		_ice.shader = preload("res://art/quartz.gdshader")
		_ice.set_shader_parameter("grain", Ashlar.grain())
	var frame := Basis(Vector3.UP, angle).scaled(Vector3.ONE * height)
	Models.place(parent, COAST, "Quartz", at, frame, _ice)
