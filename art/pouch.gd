extends Node3D

const LEATHER := Color("bd6534")
const CORD := Color("ffe28a")


func _init(book := false) -> void:
	if book:
		_book()
	else:
		_section(0.0, 0.18, 0.19, 0.29, LEATHER.darkened(0.16))
		_section(0.18, 0.4, 0.29, 0.11, LEATHER)
		_section(0.39, 0.46, 0.14, 0.14, CORD)
		_section(0.46, 0.55, 0.11, 0.155, LEATHER)
	var sparkle := BoxMesh.new()
	sparkle.size = Vector3(0.085, 0.085, 0.015)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = CORD
	gold.emission_enabled = true
	gold.emission = Color("b595ff") if book else CORD
	gold.emission_energy_multiplier = 2.0
	sparkle.material = gold
	for offset in [Vector3(0.16, 0.31, 0.16), Vector3(-0.13, 0.8, 0), Vector3(0.04, 0.68, -0.12)]:
		var glint := MeshInstance3D.new()
		glint.mesh = sparkle
		glint.position = offset
		glint.rotation_degrees = Vector3(-35, 45, 45)
		add_child(glint)


func _book() -> void:
	rotation.y = PI / 4
	for side in [-1, 1]:
		var leaf := Node3D.new()
		leaf.position = Vector3(0, 0.19, 0)
		leaf.rotation = Vector3(0.42, 0, side * 0.24)
		add_child(leaf)
		_page(leaf, Vector3(0.22 * side, 0, 0), Vector3(0.45, 0.055, 0.61), Color("732d81"))
		_page(leaf, Vector3(0.21 * side, 0.075, 0), Vector3(0.40, 0.10, 0.55), CORD)
		for i in 4:
			_page(leaf, Vector3(0.21 * side, 0.13, i * 0.093 - 0.13),
				Vector3(0.24, 0.012, 0.024), Color("602e56"))


func _page(leaf: Node3D, at: Vector3, extent: Vector3, tint: Color) -> void:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = extent
	var ink := StandardMaterial3D.new()
	ink.albedo_color = tint
	ink.emission_enabled = true
	ink.emission = tint
	shape.material = ink
	part.mesh = shape
	part.position = at
	leaf.add_child(part)


func _section(bottom: float, top: float, base: float, rim: float, color: Color) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 8
	cylinder.rings = 0
	cylinder.height = top - bottom
	cylinder.bottom_radius = base
	cylinder.top_radius = rim
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.36
	cylinder.material = material
	var section := MeshInstance3D.new()
	section.mesh = cylinder
	section.position.y = (top + bottom) * 0.5
	add_child(section)
