extends RefCounted

const Grip = preload("res://art/grip.gd")
const MODEL = preload("res://art/skeleton.glb")

var hands: Array[Node3D] = []
var helmet: MeshInstance3D
var bones: Dictionary[StringName, MeshInstance3D] = {}
var grouped: bool
static var _horde: PackedScene


func _init(f, in_horde := false) -> void:
	grouped = in_horde
	if grouped and not _horde:
		var source := MODEL.instantiate()
		_horde = source.get_meta("horde")
		source.free()
	var model := _horde.instantiate() if grouped else MODEL.instantiate()
	for joint in model.get_children():
		joint.owner = null
		for part: MeshInstance3D in joint.get_children():
			part.owner = null
			bones[part.name] = part
			part.material_override = f._material
			part.layers = f.SHADOW_LAYER

	if not grouped:
		Grip.grasp(bones)
	var pelvis: Node3D = model.get_node("Pelvis")
	f._chest = model.get_node("Thorax")
	f._head = model.get_node("Skull")
	for suffix: String in ["_L", "_R"]:
		var thigh: Node3D = model.get_node("Thigh" + suffix)
		var shin: Node3D = model.get_node("Shin" + suffix)
		var foot: Node3D = model.get_node("Foot" + suffix)
		_attach(foot, shin)
		_attach(shin, thigh)
		_attach(thigh, pelvis)
		f._legs.append(thigh)
		f._boots.append(shin)
		f._feet.append(foot)

		var arm: Node3D = model.get_node("Arm" + suffix)
		var elbow: Node3D = model.get_node("Forearm" + suffix)
		var hand: Node3D = model.get_node("Hand" + suffix)
		hands.append(hand)
		_attach(hand, elbow)
		_attach(elbow, arm)
		_attach(arm, f._chest)
		f._forearms.append(elbow)
		if suffix == "_L":
			f._weapon_arm = arm
		else:
			f._off_arm = arm

	_attach(f._head, f._chest)
	_attach(f._chest, pelvis)
	pelvis.position = Vector3.ZERO
	pelvis.reparent(f._hips, false)
	model.free()
	# Etwas kräftigere Silhouette aus der isometrischen Spielkamera.
	f._chest.scale = Vector3.ONE * 1.11
	f._head.scale = Vector3.ONE * 1.1


# Die Gelenkzentren im GLB liegen im selben Raum. Von außen nach innen
# einhängen, solange das jeweilige Elterngelenk noch in Ruheposition steht.
static func _attach(joint: Node3D, parent: Node3D) -> void:
	joint.position -= parent.position
	joint.reparent(parent, false)


# Ausrüstung, Gelenke und Augen bleiben zurück.
func detach(parent: Node3D) -> void:
	for part in bones.values():
		part.reparent(parent, true)
	bones.clear()
