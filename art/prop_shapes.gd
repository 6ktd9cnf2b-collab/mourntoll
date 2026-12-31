extends RefCounted

const Architecture = preload("res://art/architecture.gd")
const Models = preload("res://art/models.gd")
const CRATES = preload("res://art/crates.glb")
const KINDS := ["barrel", "crate", "grave", "bones"]
const OAK := Color("ac7343")
const IRON := Color("504949")
const STONE := Color("a19687")
const BONE := Color("d9c39d")
var parts := Architecture.Parts.new()


static func create(parent: Node3D, kind: String, variant: int, ashlar: Mesh, masonry: Material) -> Node3D:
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
		"barrel": _barrel()
		"grave": _grave()
		"bones": _bones()
		"ice": _ice()
		"stump": _stump()


func _piece(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	parts.add(Transform3D(turn * Basis.from_scale(size), at), color)


func _barrel() -> void:
	for i in 10:
		var frame := Basis(Vector3.UP, i * TAU / 10)
		var wood := OAK.darkened(0.08 * (i % 3))
		_piece(frame.z * 0.279 + Vector3.UP * 0.4, Vector3(0.18, 0.8, 0.055), wood, frame)
		for height: float in [0.15, 0.66]:
			_piece(frame.z * 0.313 + Vector3.UP * height, Vector3(0.207, 0.076, 0.024), IRON, frame)
	for i in range(-2, 3):
		_piece(Vector3(i * 0.108, 0.76, 0), Vector3(0.104, 0.041, 0.53 - i * i * 0.049), OAK)


func _grave() -> void:
	_piece(Vector3.UP * 0.085, Vector3(0.8, 0.17, 0.38), STONE.darkened(0.26))
	for i in 3:
		_piece(Vector3.UP * (0.28 + i * 0.218), Vector3(0.58, 0.218, 0.19), STONE)
	_piece(Vector3.UP * 0.86, Vector3(0.64, 0.09, 0.24), STONE.darkened(0.15))
	_piece(Vector3.UP * 0.945, Vector3(0.44, 0.096, 0.205), STONE)
	_piece(Vector3(0, 0.56, 0.102), Vector3(0.067, 0.42, 0.03), IRON)
	_piece(Vector3(0, 0.64, 0.103), Vector3(0.29, 0.066, 0.03), IRON)


func _bones() -> void:
	for i in 7:
		var frame := Basis(Vector3.UP, 2.4 * i)
		var at := frame.z * (0.24 - i * 0.035) + Vector3.UP * (0.05 + 0.028 * i)
		_piece(at, Vector3(0.57, 0.055, 0.055), BONE, frame)
		for side: int in [-1, 1]:
			_piece(at + frame.x * side * 0.27, Vector3(0.09, 0.095, 0.11), BONE, frame)
	_piece(Vector3(0, 0.37, 0), Vector3(0.26, 0.23, 0.29), BONE)
	_piece(Vector3(0, 0.27, 0.11), Vector3(0.17, 0.081, 0.098), BONE)
	for side: int in [-1, 1]:
		_piece(Vector3(0.063 * side, 0.36, 0.148), Vector3(0.071, 0.073, 0.023), IRON)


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
