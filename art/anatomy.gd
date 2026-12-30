extends RefCounted

const MODEL = preload("res://art/skeleton.glb")

var bones: Dictionary[StringName, MeshInstance3D] = {}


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
	for suffix in ["_L", "_R"]:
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
		_attach(model.get_node("Hand" + suffix), elbow)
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


# Nur die 206 Netze verlassen die Figur. Gelenke, Augen und Helme bleiben zurück.
func detach(parent: Node3D) -> void:
	for part in bones.values():
		part.reparent(parent, true)
	bones.clear()


static func strike(f, stride: float, lift: float, contact: float) -> void:
	for i in 2:
		var arm: Node3D = f._weapon_arm if i == 0 else f._off_arm
		var side := -1.0 if i == 0 else 1.0
		var rest := Vector3(0.08 + side * stride * 0.41, side * 0.13, side * 0.19)
		var raised := Vector3(-0.74, side * 0.24, side * 1.05)
		var hit := Vector3(1.47, side * 0.26, side * 0.08)
		if f.kind == "skeleton_axe":
			raised = Vector3(2.42, side * 0.12, side * 0.44)
		elif f.kind == "skeleton_pike":
			rest.x += 0.65
			raised = Vector3(0.26, side * 0.05, side * 0.62)
		elif i == 1:
			hit = Vector3(-0.44, 0.0, 0.65)
		var pose := rest.lerp(raised, lift).lerp(hit, contact)
		arm.rotation = pose.lerp(Vector3(0, 0, side * 0.67), f._fall)
		f._forearms[i].rotation.x = (0.34 + 0.65 * lift - 0.13 * contact) * (1.0 - f._fall)
