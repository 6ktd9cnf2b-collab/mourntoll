extends RefCounted

const Crypt = preload("res://art/crypt.gd")
const Room = preload("res://game/room.gd")


func run(check: Callable) -> void:
	var crypt := Crypt.new()
	for chamber: bool in [false, true]:
		var stairs := Vector2(-5.8, 3.8) if chamber else Vector2(4.8, -3.8)
		crypt.build(Room.new(1), 42, stairs, not chamber, 2, chamber)
		var bell := crypt.get_node("Bell") as MeshInstance3D
		check.call(bell and bell.has_node("Clapper"), "Schale und Klöppel hängen am selben Joch")
		if not bell:
			continue
		var clapper := bell.get_node("Clapper") as MeshInstance3D
		var bottom := bell.mesh.get_aabb().position.y
		var tip := clapper.position.y + clapper.mesh.get_aabb().position.y
		check.call(tip < bottom and (bell.transform * (Vector3.UP * tip)).y > 0.0,
			"Der Klöppel ragt aus der Glocke und bleibt über dem Boden")
		var bronze := bell.material_override as StandardMaterial3D
		var idle := bronze.emission_energy_multiplier
		check.call(bronze.metallic > 0.0 and idle < 0.1, "Das Metall reagiert im Ruhezustand auf das Raumlicht")
		crypt.ring()
		check.call((bronze.emission_energy_multiplier > idle) == chamber,
			"Nur die Glockenkammer leuchtet beim Angriff auf")
		crypt._process(Crypt.RING_TIME)
		check.call(is_equal_approx(bronze.emission_energy_multiplier, idle),
			"Nach dem Ausschwingen kehrt das warme Schimmern zurück")
	crypt.free()
