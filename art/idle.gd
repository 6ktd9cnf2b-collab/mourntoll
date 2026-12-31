extends RefCounted

var torso := Vector3.ZERO
var gaze := Vector3.ZERO
var hand := Vector3.ZERO
var _weight := 0.0
var _offset := 0.0
var _tempo := 1.0


func set_slot(index: int) -> void:
	# Auch gleichartige Wachen beginnen versetzt. Der Raum bleibt bei
	# jedem Besuch reproduzierbar, ohne den Zufall der Spielregeln zu nutzen.
	_offset = index * 2.37
	_tempo = 1.0 + 0.07 * sin(_offset)


func reset() -> void:
	_weight = 0.0
	torso = Vector3.ZERO
	gaze = Vector3.ZERO
	hand = Vector3.ZERO


func pose(f, delta: float, windup: float, recovery: float) -> void:
	# Nach dem Bremsen erst zur Ruhe kommen. Beim nächsten Befehl
	# den Blick rasch lösen und spätestens zum Treffer wieder zielen.
	var active: bool = f._gait.drive > 0.0 or windup >= 0.0 or recovery >= 0.0 \
		or f.guard > 0.0 or f._recoil > 0.0 or f._fall > 0.0
	_weight = maxf(0.0, _weight - delta * 4.0) if active else minf(1.0, _weight + delta)
	var blend := smoothstep(0.32, 1.0, _weight) * (1.0 - maxf(f.guard, smoothstep(0.0, 0.72, windup)))
	var base := Vector3(0.024 * sin(f._time * 2.5), 0.0, 0.0)
	if recovery >= 0.0 or f._fall > 0.0 or blend == 0.0:
		torso = base
		gaze = Vector3.ZERO
		hand = Vector3.ZERO
		return

	var t: float = f._time * _tempo + _offset
	var rate := 1.8
	var depth := 0.038
	var angle := 0.23
	if f.anatomy:
		# Knochenwachen lauschen kurz, ihr Brustkorb atmet nicht.
		rate = 2.6
		depth = 0.0
		angle = 0.39
	elif f.kind in ["warden", "boss", "troll"]:
		rate = 1.34
		depth = 0.067
		angle = 0.16
	elif f.kind in ["gnome", "stalker"]:
		rate = 3.2
		depth = 0.047
		angle = 0.32
	elif f.kind == "vampire":
		rate = 1.54
		depth = 0.017
		angle = 0.32
	elif f._peaceful:
		angle = 0.34

	# Kürzer einatmen als ausatmen. Zwischen den Seitenblicken bleibt
	# der Kopf vorn, die Schultern folgen etwas später.
	var phase := t * rate
	var breath := depth * sin(phase + 0.24 * sin(phase))
	var shift := sin(phase * 0.41)
	var glance := _look(phase)
	var follow := _look(phase - 0.36)
	torso = base.lerp(Vector3(breath, 0.086 * follow, 0.043 * shift), blend)
	gaze = Vector3(-0.062 * absf(glance), angle * glance, -0.02 * shift + 0.058 * glance) * blend
	hand = Vector3(-0.024 * shift, 0.34 * breath, -0.022 * follow) * blend


func _look(phase: float) -> float:
	var t := fmod(phase, 15.0)
	if t < 7.0:
		return smoothstep(2.4, 3.32, t) * (1.0 - smoothstep(4.0, 5.38, t))
	return -0.7 * smoothstep(9.3, 10.1, t) * (1.0 - smoothstep(10.32, 11.6, t))
