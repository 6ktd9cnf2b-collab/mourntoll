extends RefCounted

const HELMETS := {"cap": "PilgrimCap", "helm": "PilgrimHelm", "mask": "PilgrimMask"}
const SHIELDS := ["buckler", "kite", "tower"]
const CLOAKS := ["shawl", "cape", "shroud"]
const Models = preload("res://art/models.gd")
const VESTURE = preload("res://art/vesture.glb")


static func attach(f, joint: Node3D, id: String) -> MeshInstance3D:
	var piece := Models.place(joint, VESTURE, id.capitalize(), Vector3.ZERO, Basis.IDENTITY, f._material)
	piece.layers = f.SHADOW_LAYER
	return piece
