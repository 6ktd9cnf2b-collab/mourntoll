extends RefCounted

const Models = preload("res://art/models.gd")
const TOMB = preload("res://art/ossuary.glb")
const WILD = preload("res://art/remnants.glb")
const BARRELS = preload("res://art/barrels.glb")
const CRATES = preload("res://art/crates.glb")
const KINDS := ["barrel", "crate", "grave", "bones"]


# Im Dorf und an den Stollenwänden bestimmt die Umgebung den Standort.
# Die sichtbaren Modelle und Trümmer gehören allein zu Breakables.
class Cask:
	var frame: Transform3D
	var variant: int

	func _init(at: Transform3D, form: int) -> void:
		frame = at
		variant = form


static func create(parent: Node3D, kind: String, variant: int) -> MeshInstance3D:
	match kind:
		"grave": return _model(parent, TOMB, "Headstone")
		"bones": return _model(parent, TOMB, "Ossuary")
		"barrel": return _model(parent, BARRELS, "Barrel%d" % variant)
		"crate": return _model(parent, CRATES, "Crate%d" % variant)
		"ice": return _model(parent, WILD, "IceFloes")
		"stump": return _model(parent, WILD, "Splinter")
	assert(false, "Unbekannte Requisite " + kind)
	return null


static var _patina: ShaderMaterial


static func _model(parent: Node3D, library: PackedScene, id: String) -> MeshInstance3D:
	if not _patina:
		_patina = Models.Sculpture.raiment()
		_patina.set_shader_parameter("fill", 0.16)
	var group := Models.place(parent, library, id, Vector3.ZERO, Basis.IDENTITY, _patina)
	group.set_meta("library", library)
	group.set_meta("model", id)
	return group
