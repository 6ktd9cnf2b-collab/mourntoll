extends RefCounted

const MODEL = preload("res://art/blackthorn.glb")
const Sculpture = preload("res://art/sculpture.gd")

static var _wood: ShaderMaterial
static var _branches: Mesh


static func plant(parent: Node3D, at: Vector3, height: float, angle: float) -> MeshInstance3D:
	if not _branches:
		var source := MODEL.instantiate()
		_branches = source.get_node("Blackthorn").mesh
		source.free()
		_wood = Sculpture.raiment(preload("res://art/thorn.gdshader"))
	var tree := MeshInstance3D.new()
	tree.name = "Blackthorn"
	tree.mesh = _branches
	tree.material_override = _wood
	tree.scale = Vector3.ONE * (height / _branches.get_aabb().size.y)
	tree.position = at
	tree.rotation.y = angle
	parent.add_child(tree)
	return tree
