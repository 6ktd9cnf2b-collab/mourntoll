extends RefCounted

const Preview = preload("res://tools/hit_reaction.gd")


func run(check: Callable) -> void:
	for kind: String in ["hero", "skeleton_sword", "hound", "troll"]:
		var scene := Preview.new(kind)
		var f := scene.actor
		var light := 0.0
		var heavy := 0.0
		var lowest := INF
		var rear := 0.0
		var head := f._head if f._head else f._wardrobe.neck
		var start := _point(f, head)
		var counter := 0.0
		var turn := 0.0
		for frame in Preview.FRAMES:
			scene.pose_frame(frame)
			turn = maxf(turn, absf(head.rotation.y))
			var shift := _point(f, head).z - start.z
			if frame < Preview.HEAVY:
				light = maxf(light, shift)
			elif frame < Preview.COUNTER:
				heavy = maxf(heavy, shift)
				for foot in f._feet:
					lowest = minf(lowest, _point(f, foot).y)
					rear = maxf(rear, _point(f, foot).z)
			else:
				counter = maxf(counter, -shift)
			if frame in [Preview.LIGHT + 6, Preview.HEAVY + 6]:
				check.call(scene.spray.visible and scene.spray.get_child_count() > 0,
					"%s zeigt bei beiden Treffern Splitter oder Tropfen" % kind)
				var bone := kind == "skeleton_sword"
				var correct := true
				for part in scene.spray.get_children():
					var color: Color = part.material_override.albedo_color
					correct = correct and ((part.mesh is ArrayMesh) == bone) and ((color.g > 0.4) == bone)
				check.call(correct, "Nur die Knochenwache wirft helle Splitter statt Blut ab")
		check.call(turn < 1.0, "%s verdreht den Kopf beim Wanken nicht" % kind)
		check.call(light > 0.045 and heavy > light + 0.08,
			"%s weicht beim schweren Treffer weiter zurück" % kind)
		check.call(lowest >= 0.06 and rear > (0.50 if kind == "hound" else 0.21),
			"%s fängt sich mit einem Schritt über dem Boden ab" % kind)
		check.call(counter > 0.09, "%s stößt nach der Erholung vor" % kind)
		check.call(not scene.spray.visible and start.distance_to(_point(f, head)) < 0.07,
			"%s ist am Ende wieder in Ausgangsstellung" % kind)
		scene.free()


func _point(actor: Node3D, part: Node3D) -> Vector3:
	var at := Vector3.ZERO
	while part != actor:
		at = part.transform * at
		part = part.get_parent()
	return at
