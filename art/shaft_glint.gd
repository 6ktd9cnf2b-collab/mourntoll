extends RefCounted

const Room = preload("res://game/room.gd")
const Ashlar = preload("res://art/ashlar.gd")
const GLINT = preload("res://art/shaft_glint.gdshader")


# Die Lichtreste liegen unter Standring und Angriffsschraffur. Sie erzeugen
# keine zusätzlichen Punktlichter und teilen das Korn der Steinplatten.
static func build(crypt, number: int, room: Room) -> void:
	if number == 32:
		# An der Tür zur See bleiben nur die Konturen der Fäden.
		return
	var surface := ShaderMaterial.new()
	surface.shader = GLINT
	surface.set_shader_parameter("grain", Ashlar.grain())
	surface.set_shader_parameter("floor_no", number)
	surface.set_shader_parameter("tint", crypt.lighting.curve[2])
	surface.set_shader_parameter("energy", crypt.lighting.scale)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(3.35, 3.8)
	var marks := [Vector2(-3.25, -1.65), Vector2(7.5, 5.2), Vector2(-4.2, 10.0)]
	if number == 39:
		# Nur die vom Pilgerlicht erfasste Fläche bewegt sich mit. Die
		# Ritzlinien im Stein zeigen auch bei gedrehtem Plan zu den Türen.
		var exits := Vector4.ZERO
		for i in 4:
			if [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP][i] in room.doors:
				exits[i] = 1.0
		surface.set_shader_parameter("exits", exits)
		marks = [Vector2.ZERO]
		sheet.size = Vector2(9, 9)
	for at in marks:
		var mark := MeshInstance3D.new()
		mark.name = "Glint"
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.mesh = sheet
		mark.material_override = surface
		mark.position = Vector3(at.x, 0.012, at.y)
		crypt.add_child(mark)
		match number:
			2:
				for i in 6:
					var z := mark.position.z + (i - 2.5) * 0.49
					crypt._box(Vector3(at.x, 0.011, z), Vector3(2.35, 0.014, 0.36),
						Color("665446").darkened((i % 3) * 0.09), 0.012 * i)
			3:
				# Der Blick fällt unter das Deckengebälk am hinteren Rand.
				mark.position += Vector3(-3.2, 3.65, -3.2)
			4:
				crypt._box(mark.position - Vector3.UP * 0.009, Vector3(2.4, 0.014, 0.4), Color("755340"))
			7:
				for side: int in [-1, 1]:
					var anchor := mark.position + Vector3.RIGHT * side * 0.485
					crypt._box(anchor, Vector3(0.09, 0.012, 2.8), Color("322a25"))
			12, 37:
				crypt._box(mark.position - Vector3.UP * 0.008, Vector3(2.84, 0.012, 0.28), Color("596169"))
				for side: int in [-1, 1]:
					crypt._box(mark.position + Vector3.RIGHT * side * 1.25, Vector3(0.08, 0.02, 0.46), Color("b2a079"))
			14:
				for side: int in [-1, 1]:
					var anchor := mark.position + Vector3.RIGHT * side * 0.57
					crypt._box(anchor - Vector3.UP * 0.007, Vector3(0.42, 0.01, 1.24), Color("464952"))
					crypt._box(anchor, Vector3(0.92, 0.012, 0.078), Color("725438"))
			17:
				for i in range(-2, 2):
					var center := mark.position + Vector3.BACK * (i + 0.5) * 0.633
					crypt._box(center - Vector3.UP * 0.007, Vector3(1.69, 0.01, 0.58), Color("56526d"))
			19:
				for side: int in [-1, 1]:
					var anchor := mark.position + Vector3.RIGHT * side * 0.6
					crypt._box(anchor - Vector3.UP * 0.006, Vector3(0.32, 0.01, 3.25), Color("1e2128"))
			21, 23:
				for i in range(-2, 3):
					var at_rib := mark.position + Vector3.BACK * i * 0.633
					var tint := Color("534639") if number == 21 else Color("1d1b1a")
					crypt._box(at_rib - Vector3.UP * 0.008, Vector3(2.42, 0.012, 0.19), tint)
			22:
				crypt._box(mark.position - Vector3.UP * 0.008, Vector3(2.8, 0.012, 0.06), Color("8c7d5f"))
			24:
				for i in range(-2, 2):
					var bar := mark.position + Vector3.RIGHT * (i + 0.5) * 0.419
					crypt._box(bar - Vector3.UP * 0.008, Vector3(0.093, 0.012, 1.81), Color("716446"))
				for side: int in [-1, 1]:
					var anchor := mark.position + Vector3.BACK * side * 0.9
					crypt._box(anchor, Vector3(1.63, 0.018, 0.072), Color("4a655b"))
			25, 26, 28:
				var tint := Color("403631") if number == 25 else Color("695d53")
				var block := Vector3(2.03, 0.012, 0.79 if number == 28 else 1.92)
				crypt._box(mark.position - Vector3.UP * 0.008, block, tint)
			29:
				crypt._box(mark.position - Vector3.UP * 0.008, Vector3(1.99, 0.012, 1.56), Color("797287"))
			33:
				crypt._box(mark.position - Vector3.UP * 0.008, Vector3(1.81, 0.012, 0.44), Color("832d25"))
			36:
				crypt._box(mark.position - Vector3.UP * 0.008, Vector3(1.49, 0.012, 1.27), Color("817767"))
			40:
				for side: int in [-1, 1]:
					var anchor := mark.position + Vector3.RIGHT * side * 0.72
					crypt._box(anchor - Vector3.UP * 0.008, Vector3(0.13, 0.012, 2.67), Color("17181f"))
