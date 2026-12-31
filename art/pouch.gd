extends Node3D

const Loot = preload("res://game/loot.gd")
const STEEL := Color("a9c5d6")
const LEATHER := Color("bd6534")
const CORD := Color("ffe28a")


func _init(item: Loot = null) -> void:
	if not item:
		_section(self, 0.0, 0.18, 0.19, 0.29, LEATHER.darkened(0.16))
		_section(self, 0.18, 0.4, 0.29, 0.11, LEATHER)
		_section(self, 0.39, 0.46, 0.14, 0.14, CORD)
		_section(self, 0.46, 0.55, 0.11, 0.155, LEATHER)
		return
	if item.slot == Loot.BOOK:
		_book()
		return
	rotation.y = PI / 4
	var form := Node3D.new()
	form.name = item.slot
	add_child(form)
	match item.slot:
		Loot.WEAPON: _weapon(form, item.symbol)
		Loot.ARMOR: _armor(form)
		Loot.CONSUMABLE: _flask(form, item.mana > 0)
	if item.rare:
		_crown()


func _weapon(form: Node3D, symbol: int) -> void:
	form.position.y = 0.48
	form.rotation.z = -0.55
	_block(form, Vector3(0, -0.3, 0), Vector3(0.10, 0.34, 0.10), LEATHER)
	_block(form, Vector3(0, -0.45, 0), Vector3(0.16, 0.1, 0.14), CORD)
	if symbol >= 3:
		_block(form, Vector3(0, 0.11, 0), Vector3(0.09, 0.59, 0.09), LEATHER)
		if symbol < 6:
			_block(form, Vector3(0.08, 0.32, 0), Vector3(0.40, 0.23, 0.10), STEEL)
			_block(form, Vector3(0.3, 0.31, 0), Vector3(0.08, 0.36, 0.08), CORD)
		elif symbol < 9:
			_block(form, Vector3(0, 0.32, 0), Vector3(0.62, 0.29, 0.25), STEEL)
			_block(form, Vector3(0, 0.32, 0), Vector3(0.14, 0.33, 0.29), CORD)
		else:
			_section(form, 0.29, 0.66, 0.13, 0.0, STEEL)
			_section(form, 0.24, 0.30, 0.08, 0.11, CORD)
		return
	_block(form, Vector3(0, -0.16, 0), Vector3(0.52, 0.09, 0.12), CORD)
	_block(form, Vector3(0, 0.08, 0), Vector3(0.19, 0.43, 0.09), STEEL)
	_block(form, Vector3(-0.06, 0.08, 0.05), Vector3(0.04, 0.43, 0.02), Color.WHITE)
	_section(form, 0.29, 0.56, 0.12, 0.0, STEEL)


func _armor(form: Node3D) -> void:
	_section(form, 0, 0.56, 0.22, 0.34, STEEL.darkened(0.32))
	_section(form, 0.06, 0.14, 0.24, 0.26, CORD)
	_section(form, 0.56, 0.65, 0.17, 0.18, LEATHER)
	for side in [-1, 1]:
		_block(form, Vector3(side * 0.32, 0.53, 0), Vector3(0.24, 0.2, 0.4), STEEL)
		var trim := _block(form, Vector3(side * 0.105, 0.41, 0.31), Vector3(0.06, 0.33, 0.055), CORD)
		trim.rotation.z = -side * 0.7


func _flask(form: Node3D, mana: bool) -> void:
	var glass := Color("588df7") if mana else Color("da4945")
	_section(form, 0.0, 0.21, 0.17, 0.27, glass)
	_section(form, 0.21, 0.44, 0.27, 0.1, glass)
	_section(form, 0.44, 0.57, 0.1, 0.1, CORD)
	_section(form, 0.57, 0.65, 0.08, 0.08, LEATHER)
	if mana:
		_block(form, Vector3(0, 0.24, 0.26), Vector3(0.15, 0.15, 0.03), CORD).rotation.z = PI / 4
	else:
		_block(form, Vector3(0, 0.24, 0.26), Vector3(0.25, 0.07, 0.03), CORD)
		_block(form, Vector3(0, 0.24, 0.26), Vector3(0.07, 0.25, 0.03), CORD)


func _crown() -> void:
	var crown := Node3D.new()
	crown.name = "Crown"
	crown.position.y = 1.12
	add_child(crown)
	_block(crown, Vector3.ZERO, Vector3(0.44, 0.07, 0.08), CORD)
	for i in [-1, 0, 1]:
		var tip := _block(crown, Vector3(i * 0.19, 0.1, 0), Vector3(0.08, 0.22 if i else 0.34, 0.08), CORD)
		tip.rotation.z = -i * 0.34


func _book() -> void:
	rotation.y = PI / 4
	for offset in [Vector3(0.16, 0.51, 0.16), Vector3(-0.13, 0.8, 0), Vector3(0.04, 0.68, -0.12)]:
		var glint := _block(self, offset, Vector3(0.085, 0.085, 0.015), Color("b595ff"))
		glint.rotation_degrees = Vector3(-35, 0, 45)
	for side in [-1, 1]:
		var leaf := Node3D.new()
		leaf.position = Vector3(0, 0.19, 0)
		leaf.rotation = Vector3(0.42, 0, side * 0.24)
		add_child(leaf)
		_block(leaf, Vector3(0.22 * side, 0, 0), Vector3(0.45, 0.055, 0.61), Color("732d81"))
		_block(leaf, Vector3(0.21 * side, 0.075, 0), Vector3(0.40, 0.10, 0.55), CORD)
		for i in 4:
			_block(leaf, Vector3(0.21 * side, 0.13, i * 0.093 - 0.13),
				Vector3(0.24, 0.012, 0.024), Color("602e56"))


func _block(leaf: Node3D, at: Vector3, extent: Vector3, tint: Color) -> MeshInstance3D:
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
	return part


func _section(parent: Node3D, bottom: float, top: float, base: float, rim: float, color: Color) -> void:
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
	parent.add_child(section)
