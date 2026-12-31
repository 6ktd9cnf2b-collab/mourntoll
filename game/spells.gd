extends RefCounted

# Die Bücher haben feste Stammplätze. H und P bleiben immer belegt.
const SLOTS := [7, 8, 9, 0]
const KEYS := {7: "fireball", 8: "ring", 9: "wall", 0: "frost", KEY_H: "heal", KEY_P: "portal"}
const BOOKS := ["fireball", "ring", "wall", "frost"]
const LESSONS := {
	"lure": {"region": "fen", "teacher": "Jara", "guardian": "Moorhirsch"},
	"anchor": {"region": "frost", "teacher": "Ivo", "guardian": "Eisuhu"},
}
const INITIAL: Array[String] = ["heal", "portal"]
const NAMES := {
	"anchor": "Reifanker",
	"fireball": "Feuerball", "ring": "Flammenring", "wall": "Flammenwand",
	"frost": "Frostschuss", "heal": "Heilung", "portal": "Tor ins Dorf",
	"lure": "Lockgeläut",
}
const COST := {"fireball": 12, "ring": 20, "wall": 30, "frost": 24, "heal": 18, "portal": 15, "lure": 16, "anchor": 20}
const HINTS := {
	"anchor": "Im Kampf Ort merken. In 3 s bis zu 7 m auf freier Bahn zurück.",
	"fireball": "Explodiert am Ziel und trifft Gegner in der Nähe.",
	"ring": "Brennt drei Sekunden lang um dich herum und zieht mit dir.",
	"wall": "Brennt vier Sekunden. Mit Umschalt + Zaubertaste auf den Boden zielen.",
	"frost": "Schickt gewundene Eisblitze über den Boden in alle Richtungen.",
	"lure": "Lenkt bis zu drei Nahkämpfer im Umkreis von 6 m bis zu 2 s ab.",
	"heal": "Heilt bis zu %d Leben.",
	"portal": "Außerhalb des Kampfes ins Dorf reisen. Die Rückkehr ist kostenlos.",
}
const FROST_FORMS := {"base": "Grundform", "steel": "Kalter Stahl", "steam": "Dampfschlag"}
const HEAL := 40
const ROOM_MANA := 15


static func key_name(key: int) -> String:
	return String.chr(key) if key in [KEY_H, KEY_P] else str(key)
