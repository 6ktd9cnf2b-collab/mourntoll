extends RefCounted

const Fighter = preload("res://game/fighter.gd")
const PILGRIM := "pilgrim"
const SENTINEL := "sentinel"
const RANGER := "ranger"
# Die Grundwaffe ist Teil der Klasse. Sie belegt keinen Platz und lässt sich nicht verkaufen.
const PROFILES := {
	PILGRIM: {"life": Fighter.HERO.max_hp, "damage": Fighter.HERO.damage, "pace": 1.0,
		"weapon": "", "skill": "smash"},
	SENTINEL: {"life": 130, "damage": 18, "pace": 0.9, "weapon": "maul", "skill": "bastion"},
	RANGER: {"life": 84, "damage": 15, "pace": 1.2, "weapon": "pike", "skill": "briar"},
}
const NAMES := {PILGRIM: "Pilger", SENTINEL: "Eisenwacht", RANGER: "Dornläufer"}
