extends RefCounted

const HELMETS := {"cap": "PilgrimCap", "helm": "PilgrimHelm", "mask": "PilgrimMask"}
const SHIELDS := ["buckler", "kite", "tower"]
const CLOAKS := ["shawl", "cape", "shroud"]
const Models = preload("res://art/models.gd")
const Wardrobe = preload("res://art/wardrobe.gd")
const VESTURE = preload("res://art/vesture.glb")


static func attach(joint: Node3D, id: String, material: ShaderMaterial) -> MeshInstance3D:
	if id in HELMETS:
		return Wardrobe.attach(joint, HELMETS[id], material)
	if id in Wardrobe.SUITS:
		return Wardrobe.attach(joint, Wardrobe.SUITS[id], material)
	var piece := Models.place(joint, VESTURE, id.capitalize(), Vector3.ZERO, Basis.IDENTITY, material)
	piece.layers = Wardrobe.SHADOW_LAYER
	return piece
