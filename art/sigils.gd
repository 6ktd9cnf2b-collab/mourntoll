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
		"mend":
			fx.ring(at, 1.05 - 0.54 * t, 0.04, Color(GOLD, fade))
			for i in 12:
				var base := at + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12 + t) * 0.66
				var top := base + Vector3.UP * (1.6 + 0.76 * sin(i * 3.7) + t)
				fx.stroke(base, top, 0.025 * fade, Color(GOLD, fade))
				fx._soft(top, fx.SIDE, fx.HIGH, 0.28, Color(GOLD, fade))
		"throw":
			var start := at + Vector3.UP * 0.95
			for i in 3:
				var pos: Vector3 = start + axis * event.reach * clampf(t * 1.55 - i * 0.24, 0.0, 1.0)
				var blade := Vector3.RIGHT.rotated(Vector3.UP, t * 21.0 + i) * 0.52
				fx.stroke(pos - blade, pos + blade, 0.061, Color(ICE, fade))
				fx.stroke(pos, pos.lerp(start, 0.48), 0.029, Color(ICE, 0.65 * fade))
		"drain":
			for point: Vector3 in event.points:
				var prev := point + Vector3.UP
				for i in range(1, 13):
					var u := i / 12.0
					var p := point.lerp(at, u) + Vector3.UP * (1.0 + 0.55 * sin(PI * u))
					p += Vector3.RIGHT * sin(PI * u) * sin(11 * u - 8 * t) * 0.25
					fx.stroke(prev, p, 0.04, Color(RED, fade))
					if absf(u - t) < 0.05:
						fx._soft(p, fx.SIDE, fx.HIGH, 0.39, Color(RED, fade))
					prev = p
		"judgment":
			var head: Vector3 = event.target + Vector3.UP * (0.46 + 2.85 * (1.0 - smoothstep(0.0, 0.23, t)))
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
		fx.stroke(point, tip + spike * sin(PI * u), 0.023, Color(GOLD, 1.0 - t))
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
