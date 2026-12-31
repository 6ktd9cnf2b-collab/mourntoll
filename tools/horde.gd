@tool
extends EditorScenePostImport

const Grip = preload("res://art/grip.gd")


# Die Finger bleiben während des ganzen Kampfes geschlossen. Für die Horde
# genügt deshalb ein gemeinsames Netz pro Gelenk, inklusive Fernstufen.
func _post_import(scene: Node) -> Object:
	var rig := scene.duplicate()
	var bones: Dictionary[StringName, MeshInstance3D] = {}
	for joint in rig.get_children():
		for bone in joint.get_children():
			bones[bone.name] = bone
	Grip.grasp(bones)
	for joint in rig.get_children():
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for bone in joint.get_children():
			surface.append_from(bone.mesh, 0, bone.transform)
			bone.free()
		var mesh := ImporterMesh.new()
		mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, surface.commit_to_arrays())
		mesh.generate_lods(60.0, 25.0, [])
		var part := MeshInstance3D.new()
		part.mesh = mesh.get_mesh()
		part.name = joint.name
		joint.add_child(part)
		joint.owner = rig
		part.owner = rig
	var horde := PackedScene.new()
	var result := horde.pack(rig)
	rig.free()
	if result != OK:
		push_error("Die Gelenke der Skeletthorde konnten nicht zusammengefügt werden.")
		return null
	scene.set_meta("horde", horde)
	return scene
