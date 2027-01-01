extends RefCounted

const Models = preload("res://art/models.gd")
const WEAPONS = preload("res://art/pilgrim_weapons.glb")
const Loot := preload("res://game/loot.gd")
const POLES := ["pike", "fork", "halberd", "ruyi", "gaebolg", "trident", "pelias", "trishula", "gungnir"]
const SIDE := ["hatchet", "greataxe", "cleaver", "maul", "mallet", "halberd",
	"diamondaxe", "greenaxe", "mjolnir", "parashu", "rostam"]


static var _serpent_bounds := AABB()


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


static func part_name(id: String, grip: String) -> String:
	var part := id.capitalize() if id else "PilgrimBlade"
	if id in Loot.ONE_HANDED and id not in Loot.HEIRLOOMS and grip != "base":
		part += grip.capitalize()
	return part


# Der Ursprung liegt in der hinteren Hand. Die Spitze zeigt nach -Z.
static func attach(f, id: String, grip := "base") -> MeshInstance3D:
	var weapon := Models.place(f._chest, WEAPONS, part_name(id, grip), Vector3.ZERO, Basis.IDENTITY, f._material)
	weapon.layers = f.SHADOW_LAYER
	return weapon


# Standbilder zeigen die locker gewellte Schnur. Die acht anderen Formen
# rollen sie von der Hand bis zur Spitze ab, ohne den Griff zu verschieben.
static func display(model: MeshInstance3D, id: String) -> Basis:
	if id == "firewhip":
		var pose := model.find_blend_shape_by_name("Serpent")
		for i in model.get_blend_shape_count():
			model.set_blend_shape_value(i, float(i == pose))
	return Basis(Vector3.UP, -1.26 if id in SIDE else 0.26) * Basis(Vector3.RIGHT, PI / 2)


static func display_bounds(model: MeshInstance3D) -> AABB:
	if model.name != &"Firewhip":
		return model.get_aabb()
	# Der gemeinsame Rahmen aller Schlaufen ließe das Standbild weit nach rechts rücken.
	if not _serpent_bounds.has_volume():
		var pose := model.find_blend_shape_by_name("Serpent")
		var frames := model.mesh.surface_get_blend_shape_arrays(0)
		for point: Vector3 in frames[pose][Mesh.ARRAY_VERTEX]:
			_serpent_bounds = _serpent_bounds.expand(point)
	return _serpent_bounds


static func lash(model: MeshInstance3D, windup: float, recovery: float, relax: float) -> void:
	var unfurl := smoothstep(0.35, 1.0, windup)
	if recovery >= 0.0:
		unfurl = 1.0 - smoothstep(0.02, 0.67, recovery)
	var coil := 8.0 * (1.0 - unfurl * (1.0 - relax))
	for i in range(1, 9):
		var weight := maxf(0.0, 1.0 - absf(coil - i))
		model.set_blend_shape_value(i, weight)
