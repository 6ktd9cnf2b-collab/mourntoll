extends RefCounted

const RATE := 22050
# Jeweils Länge in Sekunden und maximaler linearer Pegel.
const PROFILE := {
	&"room": [5.4, 0.035],
	&"bell": [4.6, 0.115],
	&"step": [0.16, 0.075],
	&"attack": [0.22, 0.11],
	&"warn": [0.59, 0.22],
	&"hit": [0.33, 0.19],
	&"loot": [0.42, 0.13],
}

static var _cache: Dictionary[StringName, AudioStreamWAV] = {}


static func clip(cue: StringName) -> AudioStreamWAV:
	if not _cache.has(cue):
		_cache[cue] = _render(cue, PROFILE[cue][0], PROFILE[cue][1])
	return _cache[cue]


static func _render(cue: StringName, duration: float, gain: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873
	var samples := PackedFloat32Array()
	samples.resize(roundi(duration * RATE))
	var peak := 0.0
	var air := 0.0
	var rumble := 0.0
	for i in samples.size():
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		air = lerpf(air, noise, 0.24)
		rumble = lerpf(rumble, air, 0.035)
		var edge := smoothstep(0.0, 0.002, t) * smoothstep(0.0, 0.025, duration - t)
		samples[i] = edge * _sample(cue, t, noise, air, rumble)
		peak = maxf(peak, absf(samples[i]))

	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, roundi(samples[i] * gain * 32767 / peak))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if cue == &"room":
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples.size()
	return stream


static func _sample(cue: StringName, t: float, noise: float, air: float, rumble: float) -> float:
	var phase := TAU * t
	match cue:
		&"room":
			return rumble * (1.0 + 0.3 * sin(phase * 0.37)) + air * 0.05
		&"bell":
			# Leicht versetzte Schwingungen der Bronze schweben gegeneinander.
			var body := sin(phase * 109) + 0.44 * sin(phase * 109.74)
			var rim := 0.7 * sin(phase * 228) + 0.5 * sin(phase * 293)
			var clapper := 0.4 * sin(phase * 634) + 0.3 * sin(phase * 1041)
			var strike := air * exp(-32 * t) + clapper * exp(-3.2 * t)
			return body * exp(-0.9 * t) + rim * exp(-1.4 * t) + strike
		&"step":
			return (air + 0.4 * sin(phase * (93 - 190 * t))) * exp(-31 * t)
		&"attack":
			return (air - rumble) * exp(-340 * (t - 0.1) ** 2)
		&"warn":
			# Beim Anheben schabt der Hammer über unebenen Stein.
			var scrape := sin(phase * 636 + 2 * sin(phase * 5)) + 0.55 * sin(phase * 1103)
			var grit := air * (1.0 + 0.5 * sin(phase * (24 + 26 * t)))
			return (scrape * (0.21 + rumble) + grit) * sin(t * PI / PROFILE[cue][0])
		&"hit":
			var impact := noise * exp(-63 * t) + sin(phase * (152 - 350 * t)) * exp(-23 * t)
			return impact + 0.22 * sin(phase * 1067) * exp(-13 * t)
		&"loot":
			return (sin(phase * 1613) + 0.55 * sin(phase * 2526)) * exp(-10 * t)
	return 0.0
