extends RefCounted

const Effects = preload("res://audio/effects.gd")


func run(check: Callable) -> void:
	var sounds := []
	var brightness := {}
	for place in range(-1, 4):
		var clip := Effects.ambience(place)
		var data := clip.data
		check.call(clip == Effects.ambience(place), "Ort %d verwendet denselben Audiostream erneut" % place)
		check.call(clip.format == AudioStreamWAV.FORMAT_16_BITS and not clip.stereo
			and clip.mix_rate == Effects.RATE and clip.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and clip.loop_begin == 0 and clip.loop_end * 2 == data.size(),
			"Ort %d wiederholt den vollständigen Mono-Clip" % place)
		check.call(data not in sounds, "Ort %d besitzt eine eigene Geräuschkulisse" % place)
		sounds.append(data)
		brightness[place] = _measure(data, place, check)
	check.call(Effects.clip(&"room") == Effects.ambience(0), "Die Krypta bleibt der Standardraum")
	check.call(Effects.ambience(99) == Effects.ambience(0), "Unbekannte Orte verwenden die Krypta")
	check.call(brightness[3] < brightness[0] and brightness[2] > brightness[0],
		"Die Glockenkammer klingt dunkler, die Gießerei heller als die Krypta")


func _measure(data: PackedByteArray, place: int, check: Callable) -> float:
	var peak := 0
	var energy := 0.0
	var changes := 0.0
	var edge := 0.0
	var previous := data.decode_s16(data.size() - 2)
	var jump := absi(data.decode_s16(0) - previous)
	for offset in range(0, data.size(), 2):
		var value := data.decode_s16(offset)
		peak = maxi(peak, absi(value))
		energy += value * value
		changes += (value - previous) * (value - previous)
		previous = value
		if offset < 256 or offset >= data.size() - 256:
			edge += value * value
	var frames := data.size() / 2.0
	var level := linear_to_db(sqrt(energy / frames) / 32768)
	check.call(peak == roundi(Effects.PROFILE[&"room"][1] * 32767) and level > -50 and level < -40,
		"Ort %d hält Spitzenpegel und mittlere Lautstärke der Raumkulisse ein" % place)
	check.call(edge / 256 > 0.1 * energy / frames and jump <= 4 * sqrt(changes / frames),
		"Ort %d hat weder eine Lücke noch einen Pegelsprung am Übergang" % place)
	# Größere Unterschiede benachbarter Abtastwerte weisen auf mehr Höhen hin.
	return changes / energy
