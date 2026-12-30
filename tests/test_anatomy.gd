extends RefCounted

const Figure = preload("res://art/figure.gd")


func run(check: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var other := Figure.new(true, "skeleton_sword")
	tree.root.add_child(other)
	for kind in ["skeleton_sword", "skeleton_axe", "skeleton_pike"]:
		var foe := Figure.new(true, kind)
		tree.root.add_child(foe)
		var anatomy := foe.anatomy
		check.call(anatomy != null and anatomy.bones.size() == 206, kind + " hat 206 Einzelknochen")
		if anatomy != null and anatomy.bones.size() == 206:
			_parts(anatomy.bones, check)
			_detach(foe, other, check)
		foe.free()
	other.free()


func _parts(bones: Dictionary, check: Callable) -> void:
	var meshes := {}
	var centered := true
	for name: StringName in bones:
		var part: MeshInstance3D = bones[name]
		centered = centered and part.name == name and part.get_child_count() == 0 \
			and part.mesh.get_aabb().get_center().length() < 0.0001
		meshes[part.mesh] = true
	check.call(centered and meshes.size() == 206, "Eigenes Netz und eigener Drehpunkt für jeden Knochen")
	for name in ["Mandible", "Hyoid", "Sternum", "Sacrum", "Coccyx"]:
		check.call(bones.has(name), name + " einzeln vorhanden")
	var counts := {"C": 7, "T": 12, "L": 5}
	for section in counts:
		for i in range(1, counts[section] + 1):
			check.call(bones.has(section + str(i)), "Wirbel " + section + str(i))
	for side in ["_L", "_R"]:
		for i in range(1, 13):
			check.call(bones.has("Rib%d%s" % [i, side]), "Zwölf einzelne Rippen pro Seite")
		for name in ["Malleus", "Incus", "Stapes", "Clavicle", "Scapula", "Humerus", "Radius",
				"Ulna", "Hip", "Femur", "Patella", "Tibia", "Fibula"]:
			check.call(bones.has(name + side), name + side + " einzeln vorhanden")
		check.call(bones["Scaphoid" + side].get_parent().get_child_count() == 27, "27 Handknochen")
		check.call(bones["Talus" + side].get_parent().get_child_count() == 26, "26 Fußknochen")


func _detach(foe: Figure, other: Figure, check: Callable) -> void:
	foe.position = Vector3(3, 0, -4)
	foe.rotation.y = 0.9
	foe.pose(0.1, false, 0.4, -1.0, false)
	var attachments := foe._head.get_child_count() - 28
	var before := {}
	for bone in foe.anatomy.bones.values():
		before[bone] = bone.global_transform
	var loose := Node3D.new()
	foe.get_parent().add_child(loose)
	loose.position.y = -0.5
	foe.anatomy.detach(loose)
	foe.anatomy.detach(loose)
	var stable: bool = loose.get_child_count() == 206 and foe.anatomy.bones.is_empty()
	for bone in before:
		stable = stable and bone.get_parent() == loose and bone.global_transform.is_equal_approx(before[bone])
	check.call(stable and foe._head.get_child_count() == attachments, "Nur die Knochen lösen sich in der aktuellen Pose")
	check.call(foe._weapon != null and foe.is_ancestor_of(foe._weapon),
		"Die Waffe bleibt unabhängig von den 206 Knochen")
	var jaw := loose.get_node("Mandible")
	var skull := loose.get_node("Frontal")
	var second: MeshInstance3D = other.anatomy.bones.Mandible
	var original := second.global_transform
	jaw.translate(Vector3.DOWN)
	check.call(skull.global_transform.is_equal_approx(before[skull]),
		"Unterkiefer löst sich unabhängig vom Stirnbein")
	check.call(second.mesh == jaw.mesh and second.global_transform == original,
		"Andere Skelette teilen nur das Netz und bleiben vollständig")
	loose.free()
