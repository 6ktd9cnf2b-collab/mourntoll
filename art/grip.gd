@tool
extends RefCounted


# Die Finger um die Knöchelreihen drehen. Die Phalangen bleiben unabhängige
# Geschwister unter dem Handgelenk und lassen sich später einzeln lösen.
static func grasp(bones: Dictionary[StringName, MeshInstance3D]) -> void:
	for suffix: String in ["_L", "_R"]:
		var side := -1.0 if suffix == "_L" else 1.0
		var thumb := _bend(Vector3(0.048 * side, -0.042, -0.032), Vector3.UP, side * 1.46)
		bones["FingerProximal1" + suffix].transform = thumb * bones["FingerProximal1" + suffix].transform
		var tip := bones["FingerDistal1" + suffix]
		tip.transform = thumb * _bend(Vector3(0.061 * side, -0.07, -0.044), Vector3.UP, side * 0.48) * tip.transform
		for digit in range(2, 6):
			var key := str(digit) + suffix
			var base := bones["FingerProximal" + key]
			var middle := bones["FingerMiddle" + key]
			var end := bones["FingerDistal" + key]
			var curl := _bend(base.position + Vector3(0, 0.019, 0.011), Vector3.RIGHT, 0.91)
			var knuckle := base.position.lerp(middle.position, 0.63)
			var joint := middle.position.lerp(end.position, 0.57)
			base.transform = curl * base.transform
			curl *= _bend(knuckle, Vector3.RIGHT, 0.88)
			middle.transform = curl * middle.transform
			end.transform = curl * _bend(joint, Vector3.RIGHT, 0.52) * end.transform


static func _bend(at: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var turn := Basis(axis, angle)
	return Transform3D(turn, at - turn * at)
