extends RefCounted

const GOLD := Color(1.65, 1.02, 0.33)
const MINT := Color(0.42, 1.45, 1.18)
const ICE := Color(0.62, 1.28, 1.64)
const RED := Color(1.48, 0.08, 0.12)


static func draw(fx, event: Dictionary, t: float) -> void:
	var at: Vector3 = event.origin + Vector3.UP * 0.12
	var axis: Vector3 = event.dir if not event.dir.is_zero_approx() else Vector3.RIGHT
	var fade := 1.0 - t * t
	match event.kind:
		"smash":
			for i in 3:
				var radius: float = event.reach * (1.0 - (1.0 - t) ** 4) * (1.0 - i * 0.14)
				fx.ring(at + Vector3.UP * (0.25 * i), radius, 0.072 * fade, Color(GOLD, fade), axis, TAU / 3)
		"bastion":
			var radius: float = event.reach * (1.0 - (1.0 - t) ** 4)
			fx.ring(at, radius, 0.06 * fade, Color(GOLD, fade))
			for i in 16:
				var ray := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16)
				var foot := at + ray * radius
				var crown := foot + Vector3.UP * sin(PI * t) * (1.28 if i % 2 else 0.76)
				fx.stroke(foot, crown, 0.032 * fade, Color(GOLD, fade))
				fx._soft(crown, fx.SIDE, fx.HIGH, 0.18, Color(MINT, fade))
		"briar":
			for point: Vector3 in event.points:
				_thorns(fx, at + Vector3.UP * 0.86, point + Vector3.UP, t)
		"banish":
			for point: Vector3 in event.points:
				_seal(fx, point + Vector3.UP * (0.15 + t * 1.5), 0.9 - t * 0.47, t)
				var center := point + Vector3.UP * 1.18
				for signum in [-1, 1]:
					var slash: Vector3 = (fx.SIDE + signum * fx.HIGH) * (0.69 - t * 0.25)
					fx.stroke(center - slash, center + slash, 0.093 * fade, Color(MINT, fade))
		"mend":
			fx.ring(at, 1.05 - 0.54 * t, 0.04, Color(GOLD, fade))
			for i in 5:
				var base := at + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5 + t) * 0.84
				var top := base + Vector3.UP * (0.67 + 0.57 * sin(i * 3.7) + 1.9 * t)
				fx.stroke(top - fx.SIDE * 0.21, top + fx.SIDE * 0.21, 0.06, Color(MINT, fade))
				fx.stroke(top - fx.HIGH * 0.21, top + fx.HIGH * 0.21, 0.06, Color(MINT, fade))
				fx._soft(top, fx.SIDE, fx.HIGH, 0.42, Color(MINT, 0.35 * fade))
		"throw":
			var start := at + Vector3.UP * 0.95
			for i in 3:
				var pos: Vector3 = start + axis * event.reach * clampf(t * 1.55 - i * 0.24, 0.0, 1.0)
				var blade := axis.rotated(Vector3.UP, t * 21.0 + i)
				var frame := Basis(blade.cross(Vector3.UP) * 1.25, blade, Vector3.UP)
				var tip := pos + axis * 0.22
				fx.stroke(pos - axis * minf(pos.distance_to(start), 1.1), tip, 0.024, Color(ICE, 0.48 * fade))
				fx._soft(tip, fx.SIDE, fx.HIGH, 0.17, Color(ICE, 0.71 * fade))
				fx.stamp(&"Dirk", pos, frame, Color(ICE, fade), Color(GOLD, fade))
		"drain":
			for point: Vector3 in event.points:
				var drop := point.lerp(at, t) + Vector3.UP * (1.25 + 1.24 * sin(PI * t))
				var tail := drop + at.direction_to(point) * 0.32 + Vector3.UP * 0.12
				fx._soft(drop, fx.SIDE, fx.HIGH, 0.39, Color(RED, fade))
				fx.stroke(drop, tail, 0.078, Color(RED, fade))
				fx._soft(drop, fx.SIDE, fx.HIGH, 0.13, Color(GOLD, fade))
		"judgment":
			var head: Vector3 = event.target + Vector3.UP * (0.83 + 2.85 * (1.0 - smoothstep(0.0, 0.23, t)))
			head += fx.SIDE.cross(fx.HIGH) * 0.64
			fx.stroke(head, head + Vector3.UP * 2.1, 0.085, Color(GOLD, fade))
			fx.stroke(head - fx.SIDE, head + fx.SIDE, 0.37, Color(GOLD, 0.75 * fade))
			for side: int in [-1, 1]:
				var cap: Vector3 = head + fx.SIDE * side
				fx.stroke(cap - fx.HIGH * 0.47, cap + fx.HIGH * 0.47, 0.16, Color(GOLD, fade))
			fx.ring(at, event.reach * smoothstep(0.1, 0.72, t), 0.09, Color(GOLD, fade))


static func _thorns(fx, start: Vector3, end: Vector3, t: float) -> void:
	# Jede Ranke folgt genau einer freien Sichtlinie, auch im Säulengang.
	var tip := start
	var fade := Color(MINT, 1.0 - t)
	var side := (end - start).cross(Vector3.UP).normalized()
	for i in range(1, 13):
		var u := minf(1.0, t * 3.5) * i / 12
		var point := start.lerp(end, u) + side * sin(PI * u) * sin(16 * u + 4 * t) * 0.14
		fx.stroke(tip, point, 0.033 * (1.0 - t), fade)
		var spike := side * (0.25 if i % 2 == 0 else -0.25)
		fx.spike(&"Thorn", point, tip + spike * sin(PI * u), Vector3.UP * 0.042, Color(GOLD, 1.0 - t), fade)
		tip = point
	fx._soft(tip, fx.SIDE, fx.HIGH, 0.34, fade)


static func _seal(fx, at: Vector3, radius: float, t: float) -> void:
	var color := Color(MINT, 1.0 - t)
	fx.ring(at, radius, 0.033, color)
	for i in 6:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, t + TAU * i / 6) * radius
		var point := at + ray
		fx.stroke(point, point + Vector3.UP * 0.45, 0.032, color)
		fx.stroke(point + Vector3.UP * 0.18, point + ray * 0.26 + Vector3.UP * 0.38, 0.032, color)
