extends Node3D

const Loot = preload("res://game/loot.gd")
const Models = preload("res://art/models.gd")
const DROPS = preload("res://art/drops.glb")
const Weapon = preload("res://art/weapon.gd")
const Armor = preload("res://art/armor.gd")
const FLASKS := {
	"tonic": "HealingSmall", "tonic_large": "Healing",
	"mana": "ManaSmall", "mana_large": "Mana",
}
static var _light: ShaderMaterial


func _init(item: Loot = null) -> void:
	if not _light:
		_light = Models.Sculpture.raiment(preload("res://art/drop.gdshader"))
	rotation.y = PI / 4
	var body: MeshInstance3D
	if item and item.slot == Loot.WEAPON:
		# Fundzeichen auf einheitliche Höhe bringen, im Kampf gilt der echte Maßstab.
		var part := Weapon.part_name(item.id, item.grip)
		body = Models.place(self, Weapon.WEAPONS, part, Vector3.ZERO, Basis.IDENTITY, _light)
		body.basis = Weapon.display(body, item.id)
		_stand(body, 0.97)
	elif item and item.slot == Loot.ARMOR:
		body = Armor.attach(self, item.id, _light)
		body.layers = 1
		body.rotation.y = 0.0 if item.id in Armor.CLOAKS else PI
		_stand(body, 0.79)
	else:
		var form := "Purse"
		if item:
			form = "Tome" if item.slot == Loot.BOOK else FLASKS[item.id]
		body = Models.place(self, DROPS, form, Vector3.ZERO, Basis.IDENTITY, _light)
	if item:
		body.name = item.slot
		if item.slot == Loot.BOOK:
			Models.place(self, DROPS, "Glint", Vector3.ZERO, Basis.IDENTITY, _light)
		elif item.rare:
			Models.place(self, DROPS, "Crown", Vector3.UP * 1.12, Basis.IDENTITY, _light)


func _stand(body: MeshInstance3D, height: float) -> void:
	var bounds := body.transform * Weapon.display_bounds(body)
	var factor := minf(height / bounds.size.y, 1.0 / bounds.size.x)
	body.scale = Vector3.ONE * factor
	body.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
