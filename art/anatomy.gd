extends RefCounted

const MODEL = preload("res://art/skeleton.glb")

var hands: Array[Node3D] = []
var helmet: MeshInstance3D
var bones: Dictionary[StringName, MeshInstance3D] = {}
static var _clusters: Dictionary[StringName, ArrayMesh] = {}


func _init(f) -> void:
	var model := MODEL.instantiate()
	for joint in model.get_children():
		joint.owner = null
		for part: MeshInstance3D in joint.get_children():
			part.owner = null
			bones[part.name] = part
			part.material_override = f._material
			part.layers = f.SHADOW_LAYER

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


# Nach dem Greifen bleiben alle Teile eines Gelenks relativ zueinander starr.
# Das gemeinsam genutzte Netz erhält Farben und Materialkoordinaten.
func compact() -> void:
	var groups := {}
	for bone in bones.values():
		var joint: Node3D = bone.get_parent()
		if not groups.has(joint):
			groups[joint] = []
		groups[joint].append(bone)
	bones.clear()
	for joint: Node3D in groups:
		if not _clusters.has(joint.name):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			for bone: MeshInstance3D in groups[joint]:
				surface.append_from(bone.mesh, 0, bone.transform)
			_clusters[joint.name] = surface.commit()
		var part: MeshInstance3D = groups[joint].pop_back()
		part.mesh = _clusters[joint.name]
		part.transform = Transform3D.IDENTITY
		part.name = joint.name
		bones[joint.name] = part
		for bone: MeshInstance3D in groups[joint]:
			bone.free()


# Ausrüstung, Gelenke und Augen bleiben zurück.
func detach(parent: Node3D) -> void:
	for part in bones.values():
		part.reparent(parent, true)
	bones.clear()


# Die Finger um die Knöchelreihen drehen. Die Phalangen bleiben unabhängige
# Geschwister unter dem Handgelenk und lassen sich später einzeln lösen.
func grasp() -> void:
	for suffix: String in ["_L", "_R"]:
		var side := -1.0 if suffix == "_L" else 1.0
		var thumb := _bend(Vector3(0.048 * side, -0.042, -0.032), Vector3.UP, side * 1.46)
		bones["FingerProximal1" + suffix].transform = thumb * bones["FingerProximal1" + suffix].transform
		var tip := bones["FingerDistal1" + suffix]
		tip.transform = thumb * _bend(Vector3(0.061 * side, -0.07, -0.044), Vector3.UP, side * 0.48) * tip.transform
		for digit in range(2, 6):
			var key := str(digit) + suffix
			var base := bones["FingerProximal" + key]
			var middle := bones["FingerMiddle" + key]
			var end := bones["FingerDistal" + key]
			var curl := _bend(base.position + Vector3(0, 0.019, 0.011), Vector3.RIGHT, 0.91)
			var knuckle := base.position.lerp(middle.position, 0.63)
			var joint := middle.position.lerp(end.position, 0.57)
			base.transform = curl * base.transform
			curl *= _bend(knuckle, Vector3.RIGHT, 0.88)
			middle.transform = curl * middle.transform
			end.transform = curl * _bend(joint, Vector3.RIGHT, 0.52) * end.transform


static func _bend(at: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var turn := Basis(axis, angle)
	return Transform3D(turn, at - turn * at)
