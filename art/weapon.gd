extends RefCounted

const Models = preload("res://art/models.gd")
const WEAPONS = preload("res://art/pilgrim_weapons.glb")
const Loot := preload("res://game/loot.gd")
const POLES := ["pike", "fork", "halberd"]
const EDGE := Color("dceffd")


static func two_handed(id: String) -> bool:
	return id in Loot.STRIKES and id not in Loot.ONE_HANDED


# Beim Treffer teilen sich Arm und Waffe die Reichweite des normalen Angriffs.
static func grip_distance(id: String, grip := "base") -> float:
	if id in POLES:
		return 0.48
	if two_handed(id):
		return 0.55
	# Beim kurzen Griff bleibt die Hand näher am Körper. Auch mit langem
	# Griff bleibt der Arm gebeugt, die übrige Reichweite trägt die Waffe.
	return 0.70 + clampf(Loot.GRIPS[grip].reach, -0.13, 0.03)


# Der Ursprung liegt in der hinteren Hand. Die Spitze zeigt nach -Z.
static func attach(f, id: String, grip := "base") -> MeshInstance3D:
	var part := id.capitalize() if id else "PilgrimBlade"
	if id in Loot.ONE_HANDED and grip != "base":
		part += grip.capitalize()
	var weapon := Models.place(f._chest, WEAPONS, part, Vector3.ZERO, Basis.IDENTITY, f._material)
	weapon.layers = f.SHADOW_LAYER
	return weapon
