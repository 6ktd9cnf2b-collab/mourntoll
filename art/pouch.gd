extends Node3D

const Loot = preload("res://game/loot.gd")
const Models = preload("res://art/models.gd")
const DROPS = preload("res://art/drops.glb")
const WEAPONS := ["Blade", "Axe", "Hammer", "Spear"]
static var _light: ShaderMaterial


func _init(item: Loot = null) -> void:
	if not _light:
		_light = ShaderMaterial.new()
		_light.shader = preload("res://art/drop.gdshader")
	rotation.y = PI / 4
	var form := "Purse"
	if item:
		match item.slot:
			Loot.WEAPON: form = WEAPONS[item.symbol / 3]
			Loot.ARMOR: form = "Harness"
			Loot.CONSUMABLE: form = "Mana" if item.mana > 0 else "Healing"
			Loot.BOOK: form = "Tome"
	var body := Models.place(self, DROPS, form, Vector3.ZERO, Basis.IDENTITY, _light)
	if item:
		body.name = item.slot
		if item.slot == Loot.BOOK:
			Models.place(self, DROPS, "Glint", Vector3.ZERO, Basis.IDENTITY, _light)
		elif item.rare:
			Models.place(self, DROPS, "Crown", Vector3.UP * 1.12, Basis.IDENTITY, _light)
