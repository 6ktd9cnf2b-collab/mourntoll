extends RefCounted

const Architecture = preload("res://art/architecture.gd")
const Models = preload("res://art/models.gd")
const TOMB = preload("res://art/ossuary.glb")
const BARRELS = preload("res://art/barrels.glb")
const CRATES = preload("res://art/crates.glb")
const KINDS := ["barrel", "crate", "grave", "bones"]
const OAK := Color("ac7343")
var parts := Architecture.Parts.new()


static func create(parent: Node3D, kind: String, variant: int, ashlar: Mesh, masonry: Material) -> Node3D:
	if kind in ["grave", "bones"]:
		return _model(parent, TOMB, "Headstone" if kind == "grave" else "Ossuary")
	if kind == "barrel":
		return _model(parent, BARRELS, "Barrel%d" % variant)
	if kind == "crate":
		return _model(parent, CRATES, "Crate%d" % variant)
	var group := new(kind).parts.build(parent, ashlar, masonry)
	group.set_instance_shader_parameter("ashlar", true)
	return group


static func _model(parent: Node3D, library: PackedScene, id: String) -> MeshInstance3D:
	var group := Models.place(parent, library, id, Vector3.ZERO)
	group.set_meta("library", library)
	group.set_meta("model", id)
	return group


func _init(kind: String) -> void:
	match kind:
		"ice": _ice()
		"stump": _stump()


func _piece(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	parts.add(Transform3D(turn * Basis.from_scale(size), at), color)


func _ice() -> void:
	for i in 7:
		var frame := Basis(Vector3.UP, i * 2.4)
		var lean := frame * Basis(Vector3.RIGHT, 0.072 * i)
		var stem := 0.84 - 0.085 * i
		var point := frame.z * (0.066 * i) + lean.y * 0.5 * stem
		var width := 0.24 - 0.016 * i
		_piece(point, Vector3(width, stem, width), Color("6385b6"), lean)
		_piece(point + lean.y * 0.51 * stem, Vector3.ONE * width * 0.76,
			Color("b8eeff"), lean * Basis(Vector3.BACK, PI / 4))


func _stump() -> void:
	for i in 9:
		var frame := Basis(Vector3.UP, TAU * i / 9)
		var height := 0.46 + 0.22 * sin(1.7 * i)
		var p := frame.z * 0.23 + Vector3.UP * 0.5 * height
		_piece(p, Vector3(0.165, height, 0.086), OAK.darkened(0.44), frame)
		_piece(p + Vector3.UP * (height * 0.5), Vector3(0.165, 0.033, 0.086), OAK, frame)
		if i % 2:
			_piece(frame.z * 0.35 + Vector3.UP * 0.09, Vector3(0.146, 0.167, 0.44),
				OAK.darkened(0.51), frame * Basis(Vector3.RIGHT, 0.33))
