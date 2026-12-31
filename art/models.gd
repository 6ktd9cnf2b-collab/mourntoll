extends RefCounted

const Sculpture = preload("res://art/sculpture.gd")
static var _sets := {}
static var _finish: ShaderMaterial


static func mesh(library: PackedScene, part: StringName) -> Mesh:
	if not _sets.has(library):
		var source := library.instantiate()
		var parts := {}
		for child in source.get_children():
			if child is MeshInstance3D:
				parts[child.name] = child.mesh
		source.free()
		_sets[library] = parts
	return _sets[library][part]


static func place(parent: Node3D, library: PackedScene, part: StringName, at: Vector3,
		frame := Basis.IDENTITY, material: Material = null) -> MeshInstance3D:
	if not _finish:
		_finish = Sculpture.raiment()
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh(library, part)
	node.material_override = material if material else _finish
	node.transform = Transform3D(frame, at)
	parent.add_child(node)
	return node
